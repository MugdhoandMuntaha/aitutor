import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/document_model.dart';
import '../../domain/course_file_type.dart';

/// Displays an individual file item inside a course folder with type badge,
/// image thumbnail preview when applicable, R2 sync status, and quick actions.
class CourseFileTile extends ConsumerWidget {
  final DocumentModel document;
  final VoidCallback onPreview;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const CourseFileTile({
    super.key,
    required this.document,
    required this.onPreview,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final category = CourseFileTypeResolver.resolveCategory(document);
    final ext = CourseFileTypeResolver.resolveExtension(document).toUpperCase();
    final catColor = CourseFileTypeResolver.colorForCategory(category, isDark: isDark);
    final cachedBytes = ref.watch(documentBytesCacheProvider)[document.id];
    final hasCloudUrl = document.fileUrl != null && document.fileUrl!.isNotEmpty;

    return Semantics(
      button: true,
      label: "Preview ${document.title}, ${category.singularLabel}",
      child: Material(
        color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPreview,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                _buildLeadingThumbnail(
                  category: category,
                  catColor: catColor,
                  cachedBytes: cachedBytes,
                  hasCloudUrl: hasCloudUrl,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        document.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppTheme.darkTextPrimary
                              : AppTheme.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              ext,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: catColor,
                              ),
                            ),
                          ),
                          Text(
                            "${document.pageCount}p · ${document.chunkCount} chunks",
                            style: TextStyle(
                              fontSize: 11.5,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              color: isDark
                                  ? AppTheme.darkTextSecondary
                                  : AppTheme.lightTextSecondary,
                            ),
                          ),
                          if (hasCloudUrl)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.cloud_done_outlined,
                                  size: 13,
                                  color: isDark
                                      ? const Color(0xFF4CC38A)
                                      : AppTheme.accentEmerald,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  "R2",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? const Color(0xFF4CC38A)
                                        : AppTheme.accentEmerald,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  icon: Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: isDark
                        ? AppTheme.darkTextSecondary
                        : AppTheme.lightTextSecondary,
                  ),
                  tooltip: "Preview file",
                  onPressed: onPreview,
                ),
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 18,
                    color: isDark
                        ? AppTheme.darkTextSecondary
                        : AppTheme.lightTextSecondary,
                  ),
                  tooltip: "File actions",
                  onSelected: (value) {
                    if (value == 'preview') {
                      onPreview();
                    } else if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'preview',
                      child: Row(
                        children: [
                          Icon(Icons.visibility_outlined, size: 18),
                          SizedBox(width: 8),
                          Text("Preview"),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text("Edit Details"),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: AppTheme.accentRose),
                          SizedBox(width: 8),
                          Text("Delete File", style: TextStyle(color: AppTheme.accentRose)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingThumbnail({
    required CourseFileCategory category,
    required Color catColor,
    required Uint8List? cachedBytes,
    required bool hasCloudUrl,
  }) {
    final fallback = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: catColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        CourseFileTypeResolver.iconForCategory(category),
        color: catColor,
        size: 20,
      ),
    );

    if (category != CourseFileCategory.image) return fallback;

    if (cachedBytes != null && cachedBytes.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          cachedBytes,
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }

    if (hasCloudUrl) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          document.fileUrl!,
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }

    return fallback;
  }
}
