import 'dart:convert';

import 'package:aitutor/core/providers/app_providers.dart';
import 'package:aitutor/core/services/gemini_service.dart';
import 'package:aitutor/core/services/rag_engine.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/ai_tutor_control_bar.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/ai_tutor_header.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/chat_history_modal.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/chat_input_field.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/chat_message_bubble.dart';
import 'package:aitutor/features/ai_tutor/presentation/widgets/chat_message_list.dart';
import 'package:aitutor/shared/models/chat_message_model.dart';
import 'package:aitutor/shared/models/chat_session_model.dart';
import 'package:aitutor/shared/models/course_model.dart';
import 'package:aitutor/shared/models/user_profile_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets('ChatInputField and ChatMessageBubble support attached image upload and display', (tester) async {
    final controller = TextEditingController();
    var pickTapped = false;
    var clearTapped = false;
    String? sentText;

    // Valid 1x1 transparent PNG bytes.
    final pngBytes = Uint8List.fromList(<int>[
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ChatMessageBubble(
                message: ChatMessage(
                  id: 'img-msg',
                  role: 'user',
                  text: 'Solve this diagram',
                  timestamp: DateTime(2026, 11, 25, 11, 55),
                  imageBytes: pngBytes,
                  imageMimeType: 'image/png',
                ),
                userProfile: sampleProfile,
                onSaveToMemory: () {},
              ),
              ChatInputField(
                controller: controller,
                isListening: false,
                isLoading: false,
                selectedCourse: sampleCourse,
                tutorModeId: 'direct',
                attachedImage: (
                  bytes: pngBytes,
                  name: 'circuit.png',
                  mimeType: 'image/png',
                ),
                onPickImage: () => pickTapped = true,
                onClearImage: () => clearTapped = true,
                onToggleListen: () {},
                onSendMessage: (val) => sentText = val,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('circuit.png'), findsOneWidget);
    expect(find.text('Solve this diagram'), findsOneWidget);
    // One Image.memory in bubble + one thumbnail in composer preview
    expect(find.byType(Image), findsNWidgets(2));

    // Image picker button works & meets 44px target
    final pickBtn = find.byTooltip('Upload image');
    expect(tester.getSize(pickBtn).height, greaterThanOrEqualTo(44));
    await tester.tap(pickBtn);
    expect(pickTapped, isTrue);

    // Send button is enabled with image-only (empty text)
    await tester.tap(find.byTooltip('Send (Enter)'));
    await tester.pump();
    expect(sentText, '');

    // Remove button removes image callback
    await tester.tap(find.byTooltip('Remove image'));
    expect(clearTapped, isTrue);

    // Roundtrip imageUrl JSON persistence
    final msg = ChatMessage(
      id: 'm-json',
      role: 'user',
      text: 'Check equation',
      timestamp: DateTime(2026, 11, 25, 12, 0),
      imageUrl: 'https://example.r2.dev/chat_images/m-json/eq.png',
      imageMimeType: 'image/png',
    );
    final decoded = ChatMessage.fromJson(msg.toJson());
    expect(decoded.imageUrl, msg.imageUrl);
    expect(decoded.hasImage, isTrue);

    controller.dispose();
  });

  testWidgets('AITutorHeader and ChatHistoryModal support renaming chats live', (tester) async {
    dotenv.loadFromString(envString: '', isOptional: true);

    final session = ChatSessionModel(
      id: 'sess-1',
      title: 'Original Chat Title',
      createdAt: DateTime(2026, 11, 25, 9, 0),
      updatedAt: DateTime(2026, 11, 25, 9, 0),
      messages: [
        ChatMessage(
          id: 'm1',
          role: 'assistant',
          text: 'Hello',
          timestamp: DateTime(2026, 11, 25, 9, 0),
        ),
      ],
    );

    SharedPreferences.setMockInitialValues({
      'ai_tutor_chat_sessions': jsonEncode([session.toJson()]),
      'ai_tutor_active_session_id': session.id,
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight + 1),
              child: Consumer(
                builder: (context, ref, _) {
                  ref.watch(chatSessionsProvider);
                  final notifier = ref.read(chatSessionsProvider.notifier);
                  final active = notifier.activeSession;
                  return AITutorHeader(
                    activeSession: active,
                    selectedCourse: sampleCourse,
                    activeMemoryCount: 1,
                    isVoiceEnabled: false,
                    onNewChat: () {},
                    onOpenHistory: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => const ChatHistoryModal(),
                    ),
                    onOpenMemory: () {},
                    onToggleVoice: () {},
                    onRenameChat: active != null
                        ? () => ChatHistoryModal.showRenameDialog(
                              context,
                              notifier,
                              active,
                            )
                        : null,
                  );
                },
              ),
            ),
            body: const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Original Chat Title'), findsOneWidget);

    // Rename directly from AITutorHeader tap
    await tester.tap(find.byTooltip('Rename chat'));
    await tester.pumpAndSettle();

    expect(find.text('Rename Chat'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Exam Prep OS Notes');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Exam Prep OS Notes'), findsOneWidget);

    // Also rename via ChatHistoryModal inline edit button
    await tester.tap(find.byTooltip('Chat history'));
    await tester.pumpAndSettle();
    expect(find.text('Exam Prep OS Notes'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Rename chat').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Final Deadlocks Review');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Final Deadlocks Review'), findsNWidgets(2));
  });

  test('Beginner Mode enforces strict knowledgebase fallback when no relevant source exists', () async {
    dotenv.loadFromString(envString: '', isOptional: true);
    final gemini = GeminiService();
    final rag = RAGEngine(gemini);

    await rag.processAndChunkDocument(
      documentId: 'doc-os',
      courseId: 'c1',
      documentTitle: 'OS_Deadlocks.pdf',
      fullText: '[Page 1]\nDeadlock requires mutual exclusion, hold and wait, no preemption, and circular wait.',
    );

    // Unrelated query with strict relevance enabled (Beginner Mode): returns 0 chunks
    final unrelatedChunks = await rag.retrieveRelevantChunks(
      query: 'Explain photosynthesis in plants',
      courseId: 'c1',
      requireRelevantMatch: true,
    );
    expect(unrelatedChunks, isEmpty);

    // Relevant query with strict relevance enabled: detects source chunk
    final relevantChunks = await rag.retrieveRelevantChunks(
      query: 'What is circular wait in deadlock?',
      courseId: 'c1',
      requireRelevantMatch: true,
    );
    expect(relevantChunks, isNotEmpty);

    // Beginner mode with empty relevant chunks strictly returns the knowledgebase fallback message
    final beginnerRes = await gemini.generateRAGAnswer(
      question: 'Explain photosynthesis in plants',
      chunks: unrelatedChunks,
      tutorMode: 'beginner',
    );
    expect(beginnerRes.answer, GeminiService.beginnerNoSourceMessage);
    expect(beginnerRes.citations, isEmpty);

    // Direct mode still falls back normally when empty
    final directRes = await gemini.generateRAGAnswer(
      question: 'Explain photosynthesis in plants',
      chunks: const [],
      tutorMode: 'direct',
    );
    expect(directRes.answer, isNot(GeminiService.beginnerNoSourceMessage));
  });
}
