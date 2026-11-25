import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/models/tutor_mode.dart';

/// Interactive chips for selecting the AI Tutor pedagogy mode.
/// Follows UX best practices: semantic selection state, 8px spacing,
/// non-color selection cues, and accessible descriptions.
class TutorModeChips extends StatelessWidget {
  final String currentModeId;
  final ValueChanged<String> onModeChanged;

  const TutorModeChips({
    super.key,
    required this.currentModeId,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: TutorMode.allModes.map((mode) {
          final isSelected = mode.id == currentModeId;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: '${mode.label}: ${mode.description}',
              child: Tooltip(
                message: mode.description,
                waitDuration: const Duration(milliseconds: 350),
                child: Material(
                  color: isSelected
                      ? accent.withValues(alpha: 0.12)
                      : (isDark ? AppTheme.darkCard : AppTheme.lightSurface),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: isSelected
                          ? accent.withValues(alpha: 0.45)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.black.withValues(alpha: 0.08)),
                      width: 1.0,
                    ),
                  ),
                  child: InkWell(
                    onTap: () => onModeChanged(mode.id),
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      curve: Curves.easeOutCubic,
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected ? Icons.check_rounded : mode.icon,
                            size: 15,
                            color: isSelected
                                ? accent
                                : (isDark
                                    ? AppTheme.darkTextSecondary
                                    : AppTheme.lightTextSecondary),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            mode.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                              color: isSelected
                                  ? accent
                                  : (isDark
                                      ? AppTheme.darkTextPrimary
                                      : AppTheme.lightTextPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
