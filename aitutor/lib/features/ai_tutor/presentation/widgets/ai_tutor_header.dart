import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/chat_session_model.dart';
import '../../../../shared/models/course_model.dart';

/// Top AppBar header for AI Tutor.
/// Single source of truth for session actions (New Chat, History, Memory, Voice),
/// eliminating duplicated action bars and maximizing message feed space.
class AITutorHeader extends StatelessWidget implements PreferredSizeWidget {
  final ChatSessionModel? activeSession;
  final CourseModel? selectedCourse;
  final int activeMemoryCount;
  final bool isVoiceEnabled;
  final VoidCallback onNewChat;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenMemory;
  final VoidCallback onToggleVoice;

  const AITutorHeader({
    super.key,
    required this.activeSession,
    required this.selectedCourse,
    required this.activeMemoryCount,
    required this.isVoiceEnabled,
    required this.onNewChat,
    required this.onOpenHistory,
    required this.onOpenMemory,
    required this.onToggleVoice,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final secondaryText =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    return AppBar(
      titleSpacing: 16,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: hairline),
      ),
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.school_rounded,
              color: accent,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  activeSession != null ? activeSession!.title : "Academic Tutor",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  selectedCourse == null
                      ? "All courses · $activeMemoryCount memories"
                      : "${selectedCourse!.code} · $activeMemoryCount memories",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: secondaryText,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _HeaderActionButton(
          icon: Icons.add_comment_outlined,
          tooltip: "New chat session",
          semanticLabel: "Start new chat session",
          color: accent,
          onPressed: onNewChat,
        ),
        const SizedBox(width: 4),
        _HeaderActionButton(
          icon: Icons.history_rounded,
          tooltip: "Chat history",
          semanticLabel: "Open chat history",
          color: secondaryText,
          onPressed: onOpenHistory,
        ),
        const SizedBox(width: 4),
        Semantics(
          button: true,
          label: "Tutor memory, $activeMemoryCount active",
          child: IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Badge(
              isLabelVisible: activeMemoryCount > 0,
              label: Text(
                "$activeMemoryCount",
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              backgroundColor: accent,
              textColor: Colors.white,
              child: Icon(
                Icons.bookmark_outline_rounded,
                color: secondaryText,
                size: 20,
              ),
            ),
            tooltip: "Tutor memory ($activeMemoryCount active)",
            onPressed: onOpenMemory,
          ),
        ),
        const SizedBox(width: 4),
        Semantics(
          button: true,
          toggled: isVoiceEnabled,
          label: isVoiceEnabled
              ? "Voice responses enabled. Tap to mute"
              : "Voice responses muted. Tap to enable",
          child: IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            style: isVoiceEnabled
                ? IconButton.styleFrom(
                    backgroundColor: accent.withValues(alpha: 0.12),
                  )
                : null,
            icon: Icon(
              isVoiceEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_outlined,
              color: isVoiceEnabled ? accent : secondaryText,
              size: 20,
            ),
            tooltip: isVoiceEnabled ? "Mute voice output" : "Enable voice output",
            onPressed: onToggleVoice,
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String semanticLabel;
  final Color color;
  final VoidCallback onPressed;

  const _HeaderActionButton({
    required this.icon,
    required this.tooltip,
    required this.semanticLabel,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: IconButton(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: Icon(icon, color: color, size: 20),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
