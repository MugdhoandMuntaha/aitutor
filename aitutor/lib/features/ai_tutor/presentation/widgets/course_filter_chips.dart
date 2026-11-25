import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/course_model.dart';

/// Interactive chip selector for filtering AI knowledge base context by course.
/// Follows UX best practices: 8px touch spacing, clear active state beyond color,
/// full-title tooltips on course codes, and semantic selection metadata.
class CourseFilterChips extends StatelessWidget {
  final List<CourseModel> courses;
  final CourseModel? selectedCourse;
  final ValueChanged<CourseModel?> onCourseSelected;

  const CourseFilterChips({
    super.key,
    required this.courses,
    required this.selectedCourse,
    required this.onCourseSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAllSelected = selectedCourse == null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _buildChip(
            context: context,
            label: "All Courses",
            tooltip: "Search across all uploaded course materials",
            icon: Icons.auto_stories_outlined,
            isSelected: isAllSelected,
            onTap: () => onCourseSelected(null),
            isDark: isDark,
          ),
          ...courses.map((course) {
            final isSelected = selectedCourse?.id == course.id;
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _buildChip(
                context: context,
                label: course.code,
                tooltip: "${course.code}: ${course.title}",
                icon: Icons.menu_book_outlined,
                isSelected: isSelected,
                onTap: () => onCourseSelected(isSelected ? null : course),
                isDark: isDark,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildChip({
    required BuildContext context,
    required String label,
    required String tooltip,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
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
            onTap: onTap,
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
                    isSelected ? Icons.check_rounded : icon,
                    size: 15,
                    color: isSelected
                        ? accent
                        : (isDark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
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
    );
  }
}
