import 'package:aitutor/core/providers/app_providers.dart';
import 'package:aitutor/core/services/gemini_service.dart';
import 'package:aitutor/features/quiz/presentation/quiz_screen.dart';
import 'package:aitutor/shared/models/course_model.dart';
import 'package:aitutor/shared/models/document_model.dart';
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

class _TestDocumentsNotifier extends DocumentsNotifier {
  _TestDocumentsNotifier(super.ref, List<DocumentModel> initial) : super() {
    state = initial;
  }
}

class _CapturingGeminiService extends GeminiService {
  String? capturedTopic;
  String? capturedContext;
  int? capturedCount;

  @override
  Future<List<Map<String, dynamic>>> generateQuiz({
    required String topic,
    required String contextText,
    int count = 5,
  }) async {
    capturedTopic = topic;
    capturedContext = contextText;
    capturedCount = count;
    return [
      {
        'question': 'Which condition breaks circular wait?',
        'options': ['Ordering resources', 'Infinite loop', 'Starvation', 'Polling'],
        'correctIndex': 0,
        'explanation': 'Total ordering prevents cycles.',
        'topic': topic,
      }
    ];
  }
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(envString: '', isOptional: true);
  });

  final courses = [
    CourseModel(
      id: 'c-os',
      title: 'Operating Systems',
      code: 'CSE321',
      semester: 'Fall 2026',
    ),
    CourseModel(
      id: 'c-algo',
      title: 'Algorithms',
      code: 'CSE221',
      semester: 'Fall 2026',
    ),
  ];

  final docs = [
    DocumentModel(
      id: 'd-deadlock',
      courseId: 'c-os',
      title: 'Deadlocks.pdf',
      fileType: 'pdf',
      pageCount: 10,
      chunkCount: 2,
      createdAt: DateTime(2026, 11, 25),
      fullContent: 'Coffman deadlock conditions and resource allocation graphs.',
    ),
    DocumentModel(
      id: 'd-paging',
      courseId: 'c-os',
      title: 'Paging_Notes.md',
      fileType: 'md',
      pageCount: 3,
      chunkCount: 1,
      createdAt: DateTime(2026, 11, 25),
      fullContent: 'TLB hit ratios and multi-level page tables.',
    ),
    DocumentModel(
      id: 'd-dp',
      courseId: 'c-algo',
      title: 'Dynamic_Programming.md',
      fileType: 'md',
      pageCount: 5,
      chunkCount: 1,
      createdAt: DateTime(2026, 11, 25),
      fullContent: 'Optimal substructure and overlapping subproblems.',
    ),
  ];

  testWidgets('QuizScreen filters notes by course and generates quiz from selected notes', (
    tester,
  ) async {
    final capturingGemini = _CapturingGeminiService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geminiServiceProvider.overrideWithValue(capturingGemini),
          coursesProvider.overrideWith((_) => _TestCoursesNotifier(courses)),
          documentsProvider.overrideWith(
            (ref) => _TestDocumentsNotifier(ref, docs),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: QuizScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Initially All Courses: all 3 notes appear
    expect(find.text('Deadlocks.pdf'), findsOneWidget);
    expect(find.text('Paging_Notes.md'), findsOneWidget);
    expect(find.text('Dynamic_Programming.md'), findsOneWidget);

    // Pick specific course: CSE321 — Operating Systems
    await tester.tap(find.text('All Courses').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSE321 — Operating Systems').last);
    await tester.pumpAndSettle();

    expect(find.text('Deadlocks.pdf'), findsOneWidget);
    expect(find.text('Paging_Notes.md'), findsOneWidget);
    expect(find.text('Dynamic_Programming.md'), findsNothing);

    // Pick only Deadlocks.pdf and 10 Questions + custom focus
    await tester.tap(find.text('Deadlocks.pdf'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5 Questions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 Questions').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Resource Allocation');
    await tester.pump();

    expect(find.text('CSE321 · 1 selected note'), findsOneWidget);

    await tester.tap(find.text('Generate Quiz'));
    await tester.pumpAndSettle();

    expect(capturingGemini.capturedTopic, 'Resource Allocation');
    expect(capturingGemini.capturedCount, 10);
    expect(capturingGemini.capturedContext, contains('Coffman deadlock conditions'));
    expect(capturingGemini.capturedContext, isNot(contains('TLB hit ratios')));
    expect(capturingGemini.capturedContext, isNot(contains('Optimal substructure')));

    // Resulting quiz question renders cleanly
    expect(find.text('Which condition breaks circular wait?'), findsOneWidget);
  });
}
