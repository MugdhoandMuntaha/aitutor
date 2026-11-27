import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/chat_message_model.dart';
import '../../../../shared/models/course_model.dart';
import '../../../../shared/models/user_profile_model.dart';
import '../../domain/models/tutor_mode.dart';
import 'chat_message_bubble.dart';

/// Scrollable message feed with responsive max-width centering,
/// contextual starter prompts for fresh sessions, an inline thinking indicator,
/// and a floating jump-to-latest control when scrolled up.
class ChatMessageList extends StatelessWidget {
  final ScrollController scrollController;
  final List<ChatMessage> messages;
  final bool isLoading;
  final bool showJumpToBottom;
  final UserProfileModel userProfile;
  final CourseModel? selectedCourse;
  final String tutorModeId;
  final ValueChanged<String> onSaveToMemory;
  final ValueChanged<String> onSelectPrompt;
  final ValueChanged<String>? onSpeak;
  final ValueChanged<ChatMessage>? onSaveAsNote;
  final bool isSelectionMode;
  final Set<String> selectedMessageIds;
  final ValueChanged<String>? onToggleMessageSelection;
  final VoidCallback onJumpToBottom;

  const ChatMessageList({
    super.key,
    required this.scrollController,
    required this.messages,
    required this.isLoading,
    required this.showJumpToBottom,
    required this.userProfile,
    required this.selectedCourse,
    required this.tutorModeId,
    required this.onSaveToMemory,
    required this.onSelectPrompt,
    required this.onJumpToBottom,
    this.onSpeak,
    this.onSaveAsNote,
    this.isSelectionMode = false,
    this.selectedMessageIds = const {},
    this.onToggleMessageSelection,
  });

  @override
  Widget build(BuildContext context) {
    final showStarterPrompts = messages.length <= 1 && !isLoading;
    final itemCount =
        messages.length + (showStarterPrompts ? 1 : 0) + (isLoading ? 1 : 0);

    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              physics: const BouncingScrollPhysics(),
              itemCount: itemCount,
              itemBuilder: (context, index) {
                if (index < messages.length) {
                  final msg = messages[index];
                  return ChatMessageBubble(
                    message: msg,
                    userProfile: userProfile,
                    onSaveToMemory: () => onSaveToMemory(msg.text),
                    onSpeak:
                        !msg.isUser && onSpeak != null ? () => onSpeak!(msg.text) : null,
                    onSaveAsNote:
                        onSaveAsNote != null ? () => onSaveAsNote!(msg) : null,
                    isSelectionMode: isSelectionMode,
                    isSelected: selectedMessageIds.contains(msg.id),
                    onToggleSelect: onToggleMessageSelection != null
                        ? () => onToggleMessageSelection!(msg.id)
                        : null,
                  );
                }

                if (showStarterPrompts && index == messages.length) {
                  return _StarterPromptsSection(
                    selectedCourse: selectedCourse,
                    tutorModeId: tutorModeId,
                    onSelectPrompt: onSelectPrompt,
                  );
                }

                return const _ThinkingIndicatorBubble();
              },
            ),
          ),
        ),
        if (showJumpToBottom)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Center(
              child: _JumpToLatestButton(onPressed: onJumpToBottom),
            ),
          ),
      ],
    );
  }
}

class _StarterPromptsSection extends StatelessWidget {
  final CourseModel? selectedCourse;
  final String tutorModeId;
  final ValueChanged<String> onSelectPrompt;

  const _StarterPromptsSection({
    required this.selectedCourse,
    required this.tutorModeId,
    required this.onSelectPrompt,
  });

  List<({IconData icon, String title, String prompt})> _buildPrompts() {
    final courseLabel =
        selectedCourse != null ? selectedCourse!.code : "my course materials";

    switch (tutorModeId) {
      case 'socratic':
        return [
          (
            icon: Icons.help_outline_rounded,
            title: "Test my intuition",
            prompt:
                "Ask me a guiding question about the core concepts in $courseLabel to check my understanding.",
          ),
          (
            icon: Icons.compare_arrows_rounded,
            title: "Compare key ideas",
            prompt:
                "Help me compare the two most important concepts in $courseLabel step by step.",
          ),
          (
            icon: Icons.build_outlined,
            title: "Walk through a problem",
            prompt:
                "Walk me through solving a typical problem from $courseLabel without giving away the answer right away.",
          ),
        ];
      case 'exam':
        return [
          (
            icon: Icons.quiz_outlined,
            title: "Practice exam question",
            prompt:
                "Give me a realistic exam-level question from $courseLabel and grade my answer against a rubric.",
          ),
          (
            icon: Icons.checklist_rounded,
            title: "High-yield revision checklist",
            prompt:
                "List the highest-yield topics and common exam traps in $courseLabel.",
          ),
          (
            icon: Icons.timer_outlined,
            title: "Quick 3-question drill",
            prompt:
                "Run a quick 3-question rapid drill from $courseLabel starting with question 1.",
          ),
        ];
      case 'beginner':
        return [
          (
            icon: Icons.lightbulb_outline_rounded,
            title: "Explain with an analogy",
            prompt:
                "Explain the main idea of $courseLabel using a simple everyday analogy.",
          ),
          (
            icon: Icons.format_list_numbered_rounded,
            title: "Step-by-step basics",
            prompt:
                "Break down the foundational concepts in $courseLabel into simple beginner steps.",
          ),
          (
            icon: Icons.menu_book_outlined,
            title: "Key terms glossary",
            prompt:
                "Define the 5 most important terms in $courseLabel in plain language.",
          ),
        ];
      default:
        return [
          (
            icon: Icons.summarize_outlined,
            title: "Summarize key concepts",
            prompt:
                "Summarize the key takeaways and definitions from $courseLabel with citations.",
          ),
          (
            icon: Icons.functions_rounded,
            title: "Break down formulas",
            prompt:
                "Explain the most important formulas or algorithms in $courseLabel and when to apply each.",
          ),
          (
            icon: Icons.quiz_outlined,
            title: "Check my understanding",
            prompt:
                "Quiz me with one conceptual question based on $courseLabel.",
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final mode = TutorMode.fromId(tutorModeId);
    final prompts = _buildPrompts();

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 16, left: 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Suggested prompts · ${mode.label}",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: prompts.map((item) {
              return Semantics(
                button: true,
                label: "Send prompt: ${item.title}",
                child: Material(
                  color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    onTap: () => onSelectPrompt(item.prompt),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item.icon, size: 15, color: accent),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppTheme.darkTextPrimary
                                    : AppTheme.lightTextPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ThinkingIndicatorBubble extends StatelessWidget {
  const _ThinkingIndicatorBubble();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      liveRegion: true,
      label: "Academic Tutor is searching course materials and drafting a response",
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2, right: 10),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.12),
              ),
              child: Center(
                child: Icon(Icons.school_rounded, color: accent, size: 16),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!disableAnimations) ...[
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    "Reviewing course materials...",
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JumpToLatestButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _JumpToLatestButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;

    return Semantics(
      button: true,
      label: "Scroll to latest message",
      child: Material(
        color: isDark ? AppTheme.darkInputFill : AppTheme.lightSurface,
        elevation: 2,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.black.withValues(alpha: 0.12),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_downward_rounded, size: 15, color: accent),
                const SizedBox(width: 6),
                Text(
                  "Jump to latest",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
