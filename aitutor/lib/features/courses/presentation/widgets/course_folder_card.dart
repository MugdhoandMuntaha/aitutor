import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/course_model.dart';
import '../../../../shared/models/document_model.dart';
import '../../domain/course_file_type.dart';

/// Displays a course as an interactive folder card with file count breakdown,
/// mastery progress bar, and folder management menu.
class CourseFolderCard extends StatelessWidget {
  final CourseModel course;
  final List<DocumentModel> files;
  final VoidCallback onOpen;
  final VoidCallback onUploadFile;
  final VoidCallback onEditCourse;
  final VoidCallback onDeleteCourse;

  const CourseFolderCard({
    super.key,
    required this.course,
    required this.files,
    required this.onOpen,
    required this.onUploadFile,
    required this.onEditCourse,
    required this.onDeleteCourse,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);
    final summary = _buildBreakdownSummary(files);

    return Semantics(
      button: true,
      label: "Open ${course.code} ${course.title} folder, ${files.length} files",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Subtle folder tab silhouette
          Container(
            margin: const EdgeInsets.only(left: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border(
                top: BorderSide(color: hairline),
                left: BorderSide(color: hairline),
                right: BorderSide(color: hairline),
              ),
            ),
            child: Text(
              course.code,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ),

          // Main folder body
          Material(
            color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(12),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
              topLeft: Radius.circular(4),
            ),
            child: InkWell(
              onTap: onOpen,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(12),
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
                topLeft: Radius.circular(4),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                    topLeft: Radius.circular(4),
                  ),
                  border: Border.all(color: hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(Icons.folder_rounded, color: accent, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                course.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppTheme.darkTextPrimary
                                      : AppTheme.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "${course.semester} · ${files.length} ${files.length == 1 ? 'file' : 'files'}",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppTheme.darkTextSecondary
                                      : AppTheme.lightTextSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(
                            Icons.more_vert_rounded,
                            size: 18,
                            color: isDark
                                ? AppTheme.darkTextSecondary
                                : AppTheme.lightTextSecondary,
                          ),
                          tooltip: "Folder options",
                          onSelected: (value) {
                            if (value == 'upload') {
                              onUploadFile();
                            } else if (value == 'edit') {
                              onEditCourse();
                            } else if (value == 'delete') {
                              onDeleteCourse();
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'upload',
                              child: Row(
                                children: [
                                  Icon(Icons.upload_file_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text("Add File to Folder"),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 8),
                                  Text("Edit Course"),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_outline, size: 18, color: AppTheme.accentRose),
                                  SizedBox(width: 8),
                                  Text("Delete Folder", style: TextStyle(color: AppTheme.accentRose)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark
                            ? AppTheme.darkTextTertiary
                            : AppTheme.lightTextTertiary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: course.masteryScore / 100.0,
                              backgroundColor: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.06),
                              color: accent,
                              minHeight: 4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "${course.masteryScore}%",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isDark
                                ? AppTheme.darkTextSecondary
                                : AppTheme.lightTextSecondary,
                          ),
                        ),
                      ],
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

  String _buildBreakdownSummary(List<DocumentModel> docs) {
    if (docs.isEmpty) return "Empty folder · Tap to add PDFs, docs, images or notes";

    final counts = <CourseFileCategory, int>{};
    for (final doc in docs) {
      final cat = CourseFileTypeResolver.resolveCategory(doc);
      counts[cat] = (counts[cat] ?? 0) + 1;
    }

    final parts = <String>[];
    for (final cat in CourseFileCategory.values) {
      final count = counts[cat] ?? 0;
      if (count > 0) {
        parts.add("$count ${count == 1 ? cat.singularLabel : cat.filterLabel}");
      }
    }
    return parts.join(" · ");
  }
}
