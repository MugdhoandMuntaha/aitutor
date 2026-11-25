import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/document_model.dart';

/// Semantic file categories inside a course folder.
enum CourseFileCategory {
  pdf('PDFs', 'PDF'),
  document('Docs', 'Document'),
  image('Images', 'Image'),
  note('Notes', 'Note'),
  other('Other', 'File');

  final String filterLabel;
  final String singularLabel;

  const CourseFileCategory(this.filterLabel, this.singularLabel);
}

/// Pure domain resolver mapping filenames, extensions, and [DocumentModel] metadata
/// to categories, MIME types, icons, and labels without duplicating switch logic.
class CourseFileTypeResolver {
  static const Map<String, CourseFileCategory> _extensionMap = {
    'pdf': CourseFileCategory.pdf,
    'doc': CourseFileCategory.document,
    'docx': CourseFileCategory.document,
    'ppt': CourseFileCategory.document,
    'pptx': CourseFileCategory.document,
    'xls': CourseFileCategory.document,
    'xlsx': CourseFileCategory.document,
    'rtf': CourseFileCategory.document,
    'odt': CourseFileCategory.document,
    'png': CourseFileCategory.image,
    'jpg': CourseFileCategory.image,
    'jpeg': CourseFileCategory.image,
    'webp': CourseFileCategory.image,
    'gif': CourseFileCategory.image,
    'bmp': CourseFileCategory.image,
    'txt': CourseFileCategory.note,
    'md': CourseFileCategory.note,
    'markdown': CourseFileCategory.note,
    'csv': CourseFileCategory.note,
    'json': CourseFileCategory.note,
  };

  static const Map<String, String> _mimeMap = {
    'pdf': 'application/pdf',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'bmp': 'image/bmp',
    'txt': 'text/plain; charset=utf-8',
    'md': 'text/markdown; charset=utf-8',
    'markdown': 'text/markdown; charset=utf-8',
    'csv': 'text/csv; charset=utf-8',
    'json': 'application/json; charset=utf-8',
  };

  /// Extracts a normalized lowercase extension (without leading dot) from a file name or URL.
  static String extractExtension(String nameOrPath, {String fallback = 'txt'}) {
    final cleaned = nameOrPath.split('?').first.split('#').first.trim();
    final dotIndex = cleaned.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex + 1 < cleaned.length) {
      final ext = cleaned.substring(dotIndex + 1).toLowerCase();
      if (RegExp(r'^[a-z0-9]{1,10}$').hasMatch(ext)) {
        return ext;
      }
    }
    return fallback.toLowerCase();
  }

  /// Resolves the normalized extension for an existing [DocumentModel].
  static String resolveExtension(DocumentModel doc) {
    final fromTitle = extractExtension(doc.title, fallback: '');
    if (fromTitle.isNotEmpty) return fromTitle;
    if (doc.fileUrl != null && doc.fileUrl!.isNotEmpty) {
      final fromUrl = extractExtension(doc.fileUrl!, fallback: '');
      if (fromUrl.isNotEmpty) return fromUrl;
    }
    return doc.fileType.trim().isNotEmpty ? doc.fileType.trim().toLowerCase() : 'txt';
  }

  /// Resolves the [CourseFileCategory] for a [DocumentModel].
  static CourseFileCategory resolveCategory(DocumentModel doc) {
    return categoryForExtension(resolveExtension(doc));
  }

  /// Resolves the [CourseFileCategory] for a raw extension.
  static CourseFileCategory categoryForExtension(String extension) {
    final normalized = extension.replaceFirst('.', '').toLowerCase().trim();
    return _extensionMap[normalized] ?? CourseFileCategory.other;
  }

  /// Infers MIME type for R2 upload headers.
  static String mimeTypeForName(String fileName) {
    final ext = extractExtension(fileName);
    return _mimeMap[ext] ?? 'application/octet-stream';
  }

  /// Returns whether text can be decoded directly as UTF-8 from raw file bytes.
  static bool isPlainTextExtension(String extension) {
    return categoryForExtension(extension) == CourseFileCategory.note;
  }

  /// Consistent icon per category.
  static IconData iconForCategory(CourseFileCategory category) {
    switch (category) {
      case CourseFileCategory.pdf:
        return Icons.picture_as_pdf_outlined;
      case CourseFileCategory.document:
        return Icons.description_outlined;
      case CourseFileCategory.image:
        return Icons.image_outlined;
      case CourseFileCategory.note:
        return Icons.sticky_note_2_outlined;
      case CourseFileCategory.other:
        return Icons.insert_drive_file_outlined;
    }
  }

  /// Subtle semantic icon tint per category (kept restrained on the palette).
  static Color colorForCategory(CourseFileCategory category, {required bool isDark}) {
    switch (category) {
      case CourseFileCategory.pdf:
        return isDark ? const Color(0xFFF87171) : AppTheme.accentRose;
      case CourseFileCategory.document:
        return isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
      case CourseFileCategory.image:
        return isDark ? const Color(0xFF38BDF8) : AppTheme.accentCyan;
      case CourseFileCategory.note:
        return isDark ? const Color(0xFF4CC38A) : AppTheme.accentEmerald;
      case CourseFileCategory.other:
        return isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    }
  }
}
