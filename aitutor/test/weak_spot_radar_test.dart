import 'dart:typed_data';

import 'package:aitutor/core/providers/app_providers.dart';
import 'package:aitutor/core/services/gemini_service.dart';
import 'package:aitutor/shared/models/chat_message_model.dart';
import 'package:aitutor/shared/models/course_model.dart';
import 'package:aitutor/shared/models/quiz_model.dart';
import 'package:aitutor/shared/models/rag_chunk_model.dart';
import 'package:aitutor/shared/models/weak_spot_model.dart';
import 'package:aitutor/shared/widgets/weak_spot_radar_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestCoursesNotifier extends CoursesNotifier {
  _TestCoursesNotifier(List<CourseModel> initial) : super() {
    state = initial;
  }
}

class _StubGeminiService extends GeminiService {
  String? lastQuestion;

  @override
  Future<RAGResponse> generateRAGAnswer({
    required String question,
    required List<RAGChunk> chunks,
    String tutorMode = 'direct',
    List<ChatMessage> chatHistory = const [],
    String userMemoriesPrompt = '',
    Uint8List? imageBytes,
    String? imageMimeType,
  }) async {
    lastQuestion = question;
    return RAGResponse(
      answer: 'Let us examine deadlock conditions step by step.',
      citations: const [],
    );
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: '', isOptional: true);
  });

  final course = CourseModel(
    id: 'c-os',
    title: 'Operating Systems',
    code: 'CSE321',
    semester: 'Fall 2026',
  );

  test('WeakSpotsNotifier records weak topics, schedules Study Plan tasks without duplicates, and completes on recovery', () {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(weakSpotsProvider.notifier);

    final deadlockQ1 = QuizQuestion(
      id: 'q1',
      question: 'Which condition cannot be prevented easily?',
      options: ['Mutual exclusion', 'Hold & wait', 'No preemption', 'Circular wait'],
      correctIndex: 0,
      explanation: 'Some resources are inherently non-shareable.',
      topic: 'Deadlocks',
    );
    final pagingQ = QuizQuestion(
      id: 'q2',
      question: 'What caches page table translations?',
      options: ['TLB', 'ALU', 'DMA', 'ROM'],
      correctIndex: 0,
      explanation: 'Translation Lookaside Buffer speeds up address lookup.',
      topic: 'Virtual Memory',
    );

    // Miss Deadlocks (0%), ace Virtual Memory (100%)
    notifier.recordQuizAttempt(
      courseId: course.id,
      courseCode: course.code,
      documentIds: ['doc-1'],
      documentTitles: ['Deadlocks.pdf'],
      results: [
        (question: deadlockQ1, isCorrect: false),
        (question: pagingQ, isCorrect: true),
      ],
    );

    final spotsAfterFirst = container.read(weakSpotsProvider);
    final deadlockSpot =
        spotsAfterFirst.firstWhere((s) => s.topic == 'Deadlocks');
    final vmSpot =
        spotsAfterFirst.firstWhere((s) => s.topic == 'Virtual Memory');

    expect(deadlockSpot.masteryPercent, 0);
    expect(deadlockSpot.needsReview, isTrue);
    expect(deadlockSpot.lastMissedQuestion, deadlockQ1.question);
    expect(vmSpot.masteryPercent, 100);
    expect(vmSpot.needsReview, isFalse);

    // Study Plan task automatically scheduled for weak Deadlocks topic (Today since < 50%)
    final tasksAfterMiss = container.read(studyTasksProvider);
    expect(tasksAfterMiss.length, 1);
    expect(tasksAfterMiss.first.dayGroup, 'Today');
    expect(tasksAfterMiss.first.topicSubtitle, contains('Deadlocks'));
    expect(tasksAfterMiss.first.isCompleted, isFalse);

    // Now pass 4 recovery questions -> 4/5 = 80% -> should mark Study Plan task complete without duplicating!
    notifier.recordQuizAttempt(
      courseId: course.id,
      courseCode: course.code,
      documentIds: ['doc-1'],
      documentTitles: ['Deadlocks.pdf'],
      results: List.generate(4, (_) => (question: deadlockQ1, isCorrect: true)),
    );

    final recoveredSpot =
        container.read(weakSpotsProvider).firstWhere((s) => s.topic == 'Deadlocks');
    expect(recoveredSpot.masteryPercent, 80);
    expect(recoveredSpot.isMastered, isTrue);

    final tasksAfterRecovery = container.read(studyTasksProvider);
    expect(tasksAfterRecovery.length, 1);
    expect(tasksAfterRecovery.first.isCompleted, isTrue);
  });

  test('WeakSpotsNotifier.drillWeakSpotInTutor locks course, switches to Socratic mode & Tutor tab', () async {
    SharedPreferences.setMockInitialValues({});
    final stubGemini = _StubGeminiService();
    final container = ProviderContainer(
      overrides: [
        geminiServiceProvider.overrideWithValue(stubGemini),
        coursesProvider.overrideWith((_) => _TestCoursesNotifier([course])),
      ],
    );
    addTearDown(container.dispose);

    final spot = WeakSpotModel(
      id: WeakSpotModel.buildId(course.id, 'Deadlocks'),
      courseId: course.id,
      courseCode: course.code,
      topic: 'Deadlocks',
      documentIds: ['doc-1'],
      documentTitles: ['Deadlocks.pdf'],
      attempts: 2,
      correctCount: 0,
      lastMissedQuestion: 'How do you break circular wait?',
      lastTestedAt: DateTime(2026, 11, 25),
    );

    await container.read(weakSpotsProvider.notifier).drillWeakSpotInTutor(spot);

    expect(container.read(selectedCourseProvider)?.id, course.id);
    expect(container.read(tutorModeProvider), 'socratic');
    expect(container.read(activeMainTabProvider), 2);
    expect(stubGemini.lastQuestion, contains('Deadlocks'));
    expect(stubGemini.lastQuestion, contains('How do you break circular wait?'));
    expect(stubGemini.lastQuestion, contains('Deadlocks.pdf'));
  });

  testWidgets('WeakSpotRadarCard sorts weakest topics first and triggers remediation buttons', (
    tester,
  ) async {
    WeakSpotModel? drilled;
    WeakSpotModel? retried;
    var scheduleOpened = false;

    final spots = [
      WeakSpotModel(
        id: 'c-os::paging',
        courseId: 'c-os',
        courseCode: 'CSE321',
        topic: 'Paging',
        attempts: 5,
        correctCount: 4,
        lastTestedAt: DateTime(2026, 11, 25),
      ),
      WeakSpotModel(
        id: 'c-os::deadlocks',
        courseId: 'c-os',
        courseCode: 'CSE321',
        topic: 'Deadlocks',
        documentTitles: ['Ch6_Deadlocks.pdf'],
        attempts: 4,
        correctCount: 1,
        lastTestedAt: DateTime(2026, 11, 25),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WeakSpotRadarCard(
              spots: spots,
              onDrillInTutor: (s) => drilled = s,
              onRecoveryQuiz: (s) => retried = s,
              onOpenSchedule: () => scheduleOpened = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Weak-Spot Radar'), findsOneWidget);
    expect(find.text('25% · Needs review'), findsOneWidget);
    expect(find.text('80% · On track'), findsOneWidget);

    await tester.tap(find.text('Drill in Tutor').first);
    expect(drilled?.topic, 'Deadlocks');

    await tester.tap(find.text('Recovery Quiz').first);
    expect(retried?.topic, 'Deadlocks');

    await tester.tap(find.text('Schedule'));
    expect(scheduleOpened, isTrue);
  });
}
