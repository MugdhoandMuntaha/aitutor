import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../domain/services/speech_service.dart';
import 'widgets/ai_memory_modal.dart';
import 'widgets/chat_history_modal.dart';
import 'widgets/ai_tutor_header.dart';
import 'widgets/ai_tutor_control_bar.dart';
import 'widgets/chat_message_list.dart';
import 'widgets/chat_input_field.dart';

/// Main screen for the AI Academic Tutor.
/// Redesigned around UX best practices: single-source header actions,
/// compact responsive context bar, smart scroll + jump-to-latest control,
/// starter study prompts, reactive thinking indicator, and accessible composer.
class AITutorScreen extends ConsumerStatefulWidget {
  const AITutorScreen({super.key});

  @override
  ConsumerState<AITutorScreen> createState() => _AITutorScreenState();
}

class _AITutorScreenState extends ConsumerState<AITutorScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isListening = false;
  bool _showJumpToBottom = false;
  int _lastMessageCount = 0;
  bool _wasLoading = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final distanceFromBottom = position.maxScrollExtent - position.pixels;
    final shouldShow = distanceFromBottom > 120;
    if (shouldShow != _showJumpToBottom && mounted) {
      setState(() => _showJumpToBottom = shouldShow);
    }
  }

  void _scrollToBottom({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      final isNearBottom = (position.maxScrollExtent - position.pixels) <= 160;
      if (!force && !isNearBottom) return;

      final disableAnimations =
          mounted && MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        _scrollController.jumpTo(position.maxScrollExtent);
      } else {
        _scrollController.animateTo(
          position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _openChatHistoryModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ChatHistoryModal(),
    );
  }

  void _openAIMemoryModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AIMemoryModal(),
    );
  }

  void _handleToggleListening() async {
    final speechService = ref.read(speechServiceProvider);
    if (_isListening) {
      await speechService.stopListening();
      if (mounted) setState(() => _isListening = false);
    } else {
      final success = await speechService.startListening(
        onResult: (recognized) {
          if (mounted) {
            setState(() {
              _messageController.text = recognized;
            });
          }
        },
      );
      if (mounted) setState(() => _isListening = success);
    }
  }

  void _handleSendMessage(String text) {
    if (text.trim().isEmpty) return;
    ref.read(chatProvider.notifier).sendMessage(text.trim());
    _messageController.clear();
    _scrollToBottom(force: true);
  }

  void _handleSaveToMemory(String text) {
    ref.read(aiMemoriesProvider.notifier).addMemory(text);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Saved to memory"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleSpeakMessage(String text) {
    ref.read(elevenLabsServiceProvider).speak(text);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Reading response aloud"),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatProvider);
    final isLoading = ref.watch(isChatLoadingProvider);
    final userProfile = ref.watch(userProfileProvider);
    final courses = ref.watch(coursesProvider);
    final selectedCourse = ref.watch(selectedCourseProvider);
    final tutorMode = ref.watch(tutorModeProvider);
    final isVoiceEnabled = ref.watch(isVoiceEnabledProvider);
    final sessionsNotifier = ref.watch(chatSessionsProvider.notifier);
    final activeSession = sessionsNotifier.activeSession;
    final memories = ref.watch(aiMemoriesProvider);
    final activeMemoriesCount = memories.where((m) => m.isEnabled).length;

    // Auto-scroll only on newly appended messages or when loading begins.
    if (messages.length != _lastMessageCount || (isLoading && !_wasLoading)) {
      final added = messages.length > _lastMessageCount;
      _lastMessageCount = messages.length;
      _wasLoading = isLoading;
      _scrollToBottom(force: added && messages.isNotEmpty && messages.last.isUser);
    } else {
      _wasLoading = isLoading;
    }

    return Scaffold(
      appBar: AITutorHeader(
        activeSession: activeSession,
        selectedCourse: selectedCourse,
        activeMemoryCount: activeMemoriesCount,
        isVoiceEnabled: isVoiceEnabled,
        onNewChat: () {
          sessionsNotifier.createNewSession();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Started new session"),
              duration: Duration(seconds: 1),
            ),
          );
        },
        onOpenHistory: () => _openChatHistoryModal(context),
        onOpenMemory: () => _openAIMemoryModal(context),
        onToggleVoice: () {
          final newState = !isVoiceEnabled;
          ref.read(isVoiceEnabledProvider.notifier).state = newState;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(newState ? "Voice enabled" : "Voice muted"),
              duration: const Duration(seconds: 1),
            ),
          );
        },
      ),
      body: Column(
        children: [
          AITutorControlBar(
            courses: courses,
            selectedCourse: selectedCourse,
            currentTutorMode: tutorMode,
            onCourseSelected: (c) {
              ref.read(selectedCourseProvider.notifier).state = c;
            },
            onModeChanged: (modeId) {
              ref.read(tutorModeProvider.notifier).state = modeId;
            },
          ),
          Expanded(
            child: ChatMessageList(
              scrollController: _scrollController,
              messages: messages,
              isLoading: isLoading,
              showJumpToBottom: _showJumpToBottom,
              userProfile: userProfile,
              selectedCourse: selectedCourse,
              tutorModeId: tutorMode,
              onSaveToMemory: _handleSaveToMemory,
              onSelectPrompt: _handleSendMessage,
              onSpeak: _handleSpeakMessage,
              onJumpToBottom: () => _scrollToBottom(force: true),
            ),
          ),
          ChatInputField(
            controller: _messageController,
            isListening: _isListening,
            isLoading: isLoading,
            selectedCourse: selectedCourse,
            tutorModeId: tutorMode,
            onToggleListen: _handleToggleListening,
            onSendMessage: _handleSendMessage,
          ),
        ],
      ),
    );
  }
}
