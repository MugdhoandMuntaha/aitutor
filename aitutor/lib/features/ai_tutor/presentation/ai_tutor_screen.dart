import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/chat_message_model.dart';
import '../../../shared/models/course_model.dart';
import '../../courses/domain/course_file_type.dart';
import '../domain/services/speech_service.dart';
import 'widgets/ai_memory_modal.dart';
import 'widgets/chat_history_modal.dart';
import 'widgets/ai_tutor_header.dart';
import 'widgets/ai_tutor_control_bar.dart';
import 'widgets/chat_message_list.dart';
import 'widgets/chat_input_field.dart';
import 'widgets/save_chat_note_dialog.dart';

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
  bool _isSelectionMode = false;
  final Set<String> _selectedMessageIds = <String>{};
  ChatImageAttachment? _attachedImage;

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

  Future<void> _handlePickImage() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || !mounted) return;
      final mime = CourseFileTypeResolver.mimeTypeForName(file.name);
      setState(() {
        _attachedImage = (bytes: bytes, name: file.name, mimeType: mime);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not load image: $e")),
        );
      }
    }
  }

  void _handleSendMessage(String text) {
    final trimmed = text.trim();
    final attachment = _attachedImage;
    if (trimmed.isEmpty && attachment == null) return;

    if (attachment != null && mounted) {
      setState(() => _attachedImage = null);
    }

    ref.read(chatProvider.notifier).sendMessage(
          trimmed,
          imageBytes: attachment?.bytes,
          imageName: attachment?.name,
          imageMimeType: attachment?.mimeType,
        );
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

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedMessageIds.clear();
      }
    });
  }

  void _toggleMessageSelection(String messageId) {
    setState(() {
      if (_selectedMessageIds.contains(messageId)) {
        _selectedMessageIds.remove(messageId);
      } else {
        _selectedMessageIds.add(messageId);
      }
    });
  }

  Future<void> _openSaveNoteDialog(
    List<ChatMessage> messages, {
    required CourseModel? selectedCourse,
    required String? sessionTitle,
  }) async {
    if (messages.isEmpty) return;
    await SaveChatNoteDialog.show(
      context,
      selectedMessages: messages,
      initialCourse: selectedCourse,
      sessionTitle: sessionTitle,
    );
    if (mounted && _isSelectionMode) {
      setState(() {
        _isSelectionMode = false;
        _selectedMessageIds.clear();
      });
    }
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
    ref.watch(chatSessionsProvider);
    final sessionsNotifier = ref.read(chatSessionsProvider.notifier);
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
        isSelectionMode: _isSelectionMode,
        onToggleSelectionMode: messages.isNotEmpty ? _toggleSelectionMode : null,
        onRenameChat: activeSession != null
            ? () => ChatHistoryModal.showRenameDialog(
                  context,
                  sessionsNotifier,
                  activeSession,
                )
            : null,
        onNewChat: () {
          sessionsNotifier.createNewSession();
          if (_isSelectionMode) {
            setState(() {
              _isSelectionMode = false;
              _selectedMessageIds.clear();
            });
          }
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
          if (_isSelectionMode)
            _SelectionExportBar(
              selectedCount: _selectedMessageIds.length,
              totalCount: messages.length,
              onSelectAll: () {
                setState(() {
                  _selectedMessageIds
                    ..clear()
                    ..addAll(messages.map((m) => m.id));
                });
              },
              onClear: () {
                setState(() => _selectedMessageIds.clear());
              },
              onExport: () {
                final picked = messages
                    .where((m) => _selectedMessageIds.contains(m.id))
                    .toList();
                _openSaveNoteDialog(
                  picked,
                  selectedCourse: selectedCourse,
                  sessionTitle: activeSession?.title,
                );
              },
            )
          else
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
              onSaveAsNote: (msg) => _openSaveNoteDialog(
                [msg],
                selectedCourse: selectedCourse,
                sessionTitle: activeSession?.title,
              ),
              isSelectionMode: _isSelectionMode,
              selectedMessageIds: _selectedMessageIds,
              onToggleMessageSelection: _toggleMessageSelection,
              onJumpToBottom: () => _scrollToBottom(force: true),
            ),
          ),
          ChatInputField(
            controller: _messageController,
            isListening: _isListening,
            isLoading: isLoading,
            selectedCourse: selectedCourse,
            tutorModeId: tutorMode,
            attachedImage: _attachedImage,
            onPickImage: _handlePickImage,
            onClearImage: () => setState(() => _attachedImage = null),
            onToggleListen: _handleToggleListening,
            onSendMessage: _handleSendMessage,
          ),
        ],
      ),
    );
  }
}

class _SelectionExportBar extends StatelessWidget {
  final int selectedCount;
  final int totalCount;
  final VoidCallback onSelectAll;
  final VoidCallback onClear;
  final VoidCallback onExport;

  const _SelectionExportBar({
    required this.selectedCount,
    required this.totalCount,
    required this.onSelectAll,
    required this.onClear,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        border: Border(bottom: BorderSide(color: hairline, width: 1)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Row(
            children: [
              Icon(Icons.checklist_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  selectedCount == 0
                      ? "Tap messages below to export ($totalCount total)"
                      : "$selectedCount selected to save as note",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                onPressed: selectedCount < totalCount ? onSelectAll : onClear,
                child: Text(selectedCount < totalCount ? "Select All" : "Clear"),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: selectedCount > 0 ? onExport : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryIndigo,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 38),
                ),
                icon: const Icon(Icons.note_add_outlined, size: 16),
                label: const Text("Export Note"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
