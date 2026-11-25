import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/course_model.dart';
import 'course_filter_chips.dart';
import 'tutor_mode_chips.dart';

/// Compact, responsive context bar for course knowledge scope and tutor pedagogy mode.
/// Adapts between a single horizontal row on wide viewports and two compact rows on mobile.
class AITutorControlBar extends StatelessWidget {
  final List<CourseModel> courses;
  final CourseModel? selectedCourse;
  final String currentTutorMode;
  final ValueChanged<CourseModel?> onCourseSelected;
  final ValueChanged<String> onModeChanged;

  const AITutorControlBar({
    super.key,
    required this.courses,
    required this.selectedCourse,
    required this.currentTutorMode,
    required this.onCourseSelected,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);
    final surface = isDark ? AppTheme.darkBackground : AppTheme.lightBackground;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: hairline, width: 1)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 740;
              if (isWide) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Flexible(
                        flex: 5,
                        child: CourseFilterChips(
                          courses: courses,
                          selectedCourse: selectedCourse,
                          onCourseSelected: onCourseSelected,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 24,
                        color: hairline,
                      ),
                      Flexible(
                        flex: 5,
                        child: TutorModeChips(
                          currentModeId: currentTutorMode,
                          onModeChanged: onModeChanged,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CourseFilterChips(
                      courses: courses,
                      selectedCourse: selectedCourse,
                      onCourseSelected: onCourseSelected,
                    ),
                    const SizedBox(height: 4),
                    TutorModeChips(
                      currentModeId: currentTutorMode,
                      onModeChanged: onModeChanged,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
