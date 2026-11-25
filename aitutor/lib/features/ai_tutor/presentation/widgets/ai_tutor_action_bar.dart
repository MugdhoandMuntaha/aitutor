import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Top Quick Action toolbar with cohesive, high-contrast, well-aligned action pills.
/// Replaces the stretched-out full-width buttons with a responsive, modern button group.
/// Follows Single Responsibility Principle (SRP).
class AITutorActionBar extends StatelessWidget {
  final int activeMemoryCount;
  final bool isVoiceEnabled;
  final VoidCallback onNewChat;
  final VoidCallback onOpenMemory;
  final VoidCallback onOpenHistory;
  final VoidCallback onToggleVoice;

  const AITutorActionBar({
    super.key,
    required this.activeMemoryCount,
    required this.isVoiceEnabled,
    required this.onNewChat,
    required this.onOpenMemory,
    required this.onOpenHistory,
    required this.onToggleVoice,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          // 1. New Session Button (Primary Solid Button)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onNewChat,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 5),
                    Text(
                      "New Chat",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 2. Memory Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenMemory,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bookmark_outline_rounded,
                      size: 15,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "Memory",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "$activeMemoryCount",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 3. Threads / History Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpenHistory,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 15,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      "History",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 4. Voice Audio Toggle Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggleVoice,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isVoiceEnabled
                      ? (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo).withValues(alpha: 0.12)
                      : (isDark ? AppTheme.darkCard : AppTheme.lightSurface),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isVoiceEnabled
                        ? (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo).withValues(alpha: 0.4)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.08)),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVoiceEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                      size: 15,
                      color: isVoiceEnabled
                          ? (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo)
                          : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isVoiceEnabled ? "Voice On" : "Voice Off",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: isVoiceEnabled
                            ? (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo)
                            : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
