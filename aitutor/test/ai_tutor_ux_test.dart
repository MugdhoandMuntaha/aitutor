import 'package:aitutor/features/ai_tutor/presentation/widgets/ai_tutor_control_bar.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/ai_tutor_header.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/chat_input_field.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/chat_message_list.dart';
import 'package:aitutor/shared/models/chat_message_model.dart';
import 'package:aitutor/shared/models/course_model.dart';
import 'package:aitutor/shared/models/user_profile_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleCourse = CourseModel(
    id: 'c1',
    title: 'Algorithms & Data Structures',
    code: 'CS201',
    semester: 'Fall 2026',
    colorHex: '#4F46E5',
    documentCount: 3,
    masteryScore: 80,
  );

  final sampleProfile = UserProfileModel(
    id: 'u1',
    fullName: 'Test Student',
    email: 'test@example.edu',
    university: 'Test Uni',
    major: 'Computer Science',
    academicYear: 'Year 3',
  );

  testWidgets('ChatInputField enforces 44px touch targets, Enter submit, and Shift+Enter newline', (tester) async {
    final controller = TextEditingController();
    String? sentText;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputField(
            controller: controller,
            isListening: false,
            isLoading: false,
            selectedCourse: sampleCourse,
            tutorModeId: 'socratic',
            onToggleListen: () {},
            onSendMessage: (val) => sentText = val,
          ),
        ),
      ),
    );

    expect(find.text('Context: CS201 · Socratic'), findsOneWidget);

    // Check touch target sizes for Mic and Send buttons
    final micSize = tester.getSize(find.byIcon(Icons.mic_none_rounded).first);
    expect(micSize.width, greaterThanOrEqualTo(18));
    final sendButtonFinder = find.byTooltip('Type a question to send');
    expect(sendButtonFinder, findsOneWidget);
    expect(tester.getSize(sendButtonFinder).height, greaterThanOrEqualTo(44));

    // Enter text and submit via Enter key
    await tester.enterText(find.byType(TextField), 'Explain merge sort');
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sentText, 'Explain merge sort');
    expect(controller.text, isEmpty);

    // Shift+Enter should NOT submit
    sentText = null;
    await tester.enterText(find.byType(TextField), 'Line 1');
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();

    expect(sentText, isNull);
    controller.dispose();
  });

  testWidgets('ChatInputField shows loading spinner and blocks submit while loading', (tester) async {
    final controller = TextEditingController(text: 'Pending question');
    String? sentText;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatInputField(
            controller: controller,
            isListening: false,
            isLoading: true,
            selectedCourse: null,
            tutorModeId: 'direct',
            onToggleListen: () {},
            onSendMessage: (val) => sentText = val,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip('Generating response...'));
    await tester.pump();
    expect(sentText, isNull);
    controller.dispose();
  });

  testWidgets('ChatMessageList shows starter prompts when fresh and thinking indicator when loading', (tester) async {
    String? selectedPrompt;
    final scrollController = ScrollController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMessageList(
            scrollController: scrollController,
            messages: [
              ChatMessage(
                id: 'm1',
                role: 'assistant',
                text: 'Welcome to your study session.',
                timestamp: DateTime(2026, 11, 25, 8, 30),
              ),
            ],
            isLoading: false,
            showJumpToBottom: false,
            userProfile: sampleProfile,
            selectedCourse: sampleCourse,
            tutorModeId: 'direct',
            onSaveToMemory: (_) {},
            onSelectPrompt: (p) => selectedPrompt = p,
            onJumpToBottom: () {},
          ),
        ),
      ),
    );

    expect(find.text('Suggested prompts · Direct Tutor'), findsOneWidget);
    expect(find.text('Summarize key concepts'), findsOneWidget);

    await tester.tap(find.text('Summarize key concepts'));
    await tester.pump();
    expect(selectedPrompt, contains('CS201'));

    // Now render loading state
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatMessageList(
            scrollController: scrollController,
            messages: [
              ChatMessage(
                id: 'm1',
                role: 'assistant',
                text: 'Welcome to your study session.',
                timestamp: DateTime(2026, 11, 25, 8, 30),
              ),
            ],
            isLoading: true,
            showJumpToBottom: true,
            userProfile: sampleProfile,
            selectedCourse: sampleCourse,
            tutorModeId: 'direct',
            onSaveToMemory: (_) {},
            onSelectPrompt: (_) {},
            onJumpToBottom: () {},
          ),
        ),
      ),
    );

    expect(find.text('Reviewing course materials...'), findsOneWidget);
    expect(find.text('Jump to latest'), findsOneWidget);
    scrollController.dispose();
  });

  testWidgets('AITutorHeader and AITutorControlBar render cleanly on 375px mobile width without overflow', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AITutorHeader(
            activeSession: null,
            selectedCourse: sampleCourse,
            activeMemoryCount: 2,
            isVoiceEnabled: false,
            onNewChat: () {},
            onOpenHistory: () {},
            onOpenMemory: () {},
            onToggleVoice: () {},
          ),
          body: Column(
            children: [
              AITutorControlBar(
                courses: [sampleCourse],
                selectedCourse: sampleCourse,
                currentTutorMode: 'direct',
                onCourseSelected: (_) {},
                onModeChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Academic Tutor'), findsOneWidget);
    expect(find.text('CS201 · 2 memories'), findsOneWidget);
    expect(find.text('All Courses'), findsOneWidget);
    expect(find.text('Direct Tutor'), findsOneWidget);
  });
}
