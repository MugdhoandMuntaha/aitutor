import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/r2_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/document_model.dart';
import '../../domain/course_file_type.dart';

/// Multi-format modal previewer for course files (PDF, images, markdown/text notes,
/// Office documents, and arbitrary binary attachments backed by Cloudflare R2).
class FilePreviewModal extends ConsumerStatefulWidget {
  final DocumentModel document;
  @visibleForTesting
  final Future<Uint8List?> Function(String docId)? localBytesLoader;

  const FilePreviewModal({
    super.key,
    required this.document,
    this.localBytesLoader,
  });

  static Future<void> show(BuildContext context, DocumentModel document) {
    return showDialog<void>(
      context: context,
      builder: (_) => FilePreviewModal(document: document),
    );
  }

  @override
  ConsumerState<FilePreviewModal> createState() => _FilePreviewModalState();
}

class _FilePreviewModalState extends ConsumerState<FilePreviewModal> {
  Uint8List? _bytes;
  String? _resolvedText;
  bool _loading = true;
  String? _error;
  bool _pdfLoadFailed = false;
  String? _pdfErrorReason;
  bool _showExtractedTextTab = false;

  @override
  void initState() {
    super.initState();
    _loadPreviewPayload();
  }

  Future<void> _loadPreviewPayload() async {
    final doc = widget.document;
    final category = CourseFileTypeResolver.resolveCategory(doc);

    // Notes with local text already available render immediately with zero spinner flicker.
    if (category == CourseFileCategory.note &&
        doc.fullContent != null &&
        doc.fullContent!.trim().isNotEmpty) {
      _bytes = ref.read(documentBytesCacheProvider)[doc.id];
      _resolvedText = doc.fullContent;
      _loading = false;
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _pdfLoadFailed = false;
      _pdfErrorReason = null;
    });

    try {
      // 1. Check in-memory bytes cache, then persisted local cache, then Cloudflare R2.
      final cachedBytes = ref.read(documentBytesCacheProvider)[doc.id];
      Uint8List? bytes = cachedBytes;
      if (bytes == null) {
        final loader =
            widget.localBytesLoader ?? DocumentsNotifier.readLocalBinaryBytes;
        bytes = await loader(doc.id);
        if (bytes == null &&
            doc.fileUrl != null &&
            doc.fileUrl!.isNotEmpty) {
          bytes = await CloudflareR2Service.fetchBytes(doc.fileUrl!)
              .timeout(const Duration(seconds: 15), onTimeout: () => null);
        }

        if (bytes != null && bytes.isNotEmpty && mounted) {
          final loadedBytes = bytes;
          Future(() {
            if (mounted) {
              ref.read(documentBytesCacheProvider.notifier).update(
                (cache) => {...cache, doc.id: loadedBytes},
              );
            }
          });
        }
      }

      // 2. Always resolve extracted/text notes as primary content for notes
      // or clean fallback when a binary viewer cannot render.
      String? text = doc.fullContent;
      if (text == null || text.trim().isEmpty) {
        if (category == CourseFileCategory.note &&
            bytes != null &&
            bytes.isNotEmpty) {
          text = utf8.decode(bytes, allowMalformed: true);
        } else {
          text = await CloudflareR2Service.fetchTextContent(
            'documents/${doc.id}.txt',
          );
          if ((text == null || text.trim().isEmpty) &&
              category == CourseFileCategory.note &&
              doc.fileUrl != null &&
              doc.fileUrl!.isNotEmpty) {
            text = await CloudflareR2Service.fetchTextContent(doc.fileUrl!);
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _resolvedText = text;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = "Failed to load file preview: $e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final doc = widget.document;
    final category = CourseFileTypeResolver.resolveCategory(doc);
    final ext = CourseFileTypeResolver.resolveExtension(doc).toUpperCase();
    final catColor =
        CourseFileTypeResolver.colorForCategory(category, isDark: isDark);
    final hasNotesText =
        (_resolvedText != null && _resolvedText!.trim().isNotEmpty) ||
            (doc.fullContent != null && doc.fullContent!.trim().isNotEmpty);
    final canSwitchTextTab =
        category != CourseFileCategory.note && hasNotesText;

    final viewport = MediaQuery.of(context).size;
    final dialogWidth = math.min(900.0, viewport.width - 32);
    final dialogHeight = math.min(760.0, viewport.height * 0.84);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      backgroundColor: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.10),
        ),
      ),
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Column(
          children: [
            // Modal Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      CourseFileTypeResolver.iconForCategory(category),
                      color: catColor,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          doc.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.darkTextPrimary
                                : AppTheme.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "$ext · ${doc.pageCount} ${doc.pageCount == 1 ? 'page' : 'pages'} · ${doc.chunkCount} RAG chunks${doc.fileUrl != null ? ' · R2 Cloud' : ''}",
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.darkTextSecondary
                                : AppTheme.lightTextSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (canSwitchTextTab) ...[
                    const SizedBox(width: 8),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: false,
                          label: Text("Preview", style: TextStyle(fontSize: 12)),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text("Notes", style: TextStyle(fontSize: 12)),
                        ),
                      ],
                      selected: {_showExtractedTextTab},
                      onSelectionChanged: (s) {
                        setState(() => _showExtractedTextTab = s.first);
                      },
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                  if (doc.fileUrl != null && doc.fileUrl!.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      icon: Icon(Icons.link_rounded, size: 20, color: accent),
                      tooltip: "Copy R2 file URL",
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: doc.fileUrl!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Copied Cloudflare R2 URL"),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                  IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    tooltip: "Close preview",
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Modal Content Body
            Expanded(
              child: _buildBody(context, category, isDark, accent, catColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CourseFileCategory category,
    bool isDark,
    Color accent,
    Color catColor,
  ) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(strokeWidth: 2.5, color: accent),
            const SizedBox(height: 12),
            Text(
              "Loading preview...",
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 36, color: AppTheme.accentRose),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loadPreviewPayload,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (_showExtractedTextTab) {
      return _buildTextViewer(isDark);
    }

    switch (category) {
      case CourseFileCategory.pdf:
        return _buildPdfPreview(isDark);
      case CourseFileCategory.image:
        return _buildImagePreview(isDark);
      case CourseFileCategory.note:
        return _buildTextViewer(isDark);
      case CourseFileCategory.document:
      case CourseFileCategory.other:
        return _buildGenericDocumentPreview(isDark, accent, catColor);
    }
  }

  Widget _buildPdfPreview(bool isDark) {
    if (!_pdfLoadFailed) {
      if (_bytes != null && _bytes!.isNotEmpty) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
          child: SfPdfViewer.memory(
            _bytes!,
            onDocumentLoadFailed: (details) {
              if (mounted) {
                setState(() {
                  _pdfLoadFailed = true;
                  _pdfErrorReason = details.description;
                });
              }
            },
          ),
        );
      }

      final url = widget.document.fileUrl;
      if (url != null && url.isNotEmpty && url.toLowerCase().contains('.pdf')) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
          child: SfPdfViewer.network(
            url,
            onDocumentLoadFailed: (details) {
              if (mounted) {
                setState(() {
                  _pdfLoadFailed = true;
                  _pdfErrorReason = details.description;
                });
              }
            },
          ),
        );
      }
    }

    final hasText = (_resolvedText ?? widget.document.fullContent ?? '')
        .trim()
        .isNotEmpty;

    if (hasText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : AppTheme.lightInputFill,
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: isDark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _pdfErrorReason != null
                        ? "PDF renderer fallback ($_pdfErrorReason) — showing indexed study notes"
                        : "Showing indexed study notes for this PDF",
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildTextViewer(isDark)),
        ],
      );
    }

    return _buildNoBinaryFallback(isDark, reason: _pdfErrorReason);
  }

  Widget _buildImagePreview(bool isDark) {
    final bg = isDark ? const Color(0xFF0F0F10) : const Color(0xFFF4F4F5);

    Widget? image;
    if (_bytes != null && _bytes!.isNotEmpty) {
      image = Image.memory(
        _bytes!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _buildNoBinaryFallback(isDark),
      );
    } else if (widget.document.fileUrl != null &&
        widget.document.fileUrl!.isNotEmpty) {
      image = Image.network(
        widget.document.fileUrl!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _buildNoBinaryFallback(isDark),
      );
    }

    if (image == null) return _buildNoBinaryFallback(isDark);

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
      ),
      child: InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: SizedBox.expand(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: image,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextViewer(bool isDark) {
    final text = _resolvedText ?? widget.document.fullContent ?? '';
    if (text.trim().isEmpty) {
      return _buildNoBinaryFallback(isDark);
    }

    final ext = CourseFileTypeResolver.resolveExtension(widget.document);
    final isMarkdown = ext == 'md' || ext == 'markdown';
    final primary = isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Align(
        alignment: Alignment.topLeft,
        child: isMarkdown
            ? MarkdownBody(
                data: text,
                selectable: true,
                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                  p: TextStyle(color: primary, fontSize: 14.5, height: 1.6),
                  h1: TextStyle(color: primary, fontSize: 20, fontWeight: FontWeight.w600),
                  h2: TextStyle(color: primary, fontSize: 17, fontWeight: FontWeight.w600),
                ),
              )
            : SelectableText(
                text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: primary,
                ),
              ),
      ),
    );
  }

  Widget _buildGenericDocumentPreview(
    bool isDark,
    Color accent,
    Color catColor,
  ) {
    final doc = widget.document;
    final ext = CourseFileTypeResolver.resolveExtension(doc).toUpperCase();
    final mime = CourseFileTypeResolver.mimeTypeForName(doc.title);
    final sizeLabel = _bytes != null
        ? "${(_bytes!.length / 1024).toStringAsFixed(1)} KB"
        : "Stored in Cloudflare R2";
    final text = _resolvedText ?? doc.fullContent ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkInputFill : AppTheme.lightInputFill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    CourseFileTypeResolver.iconForCategory(
                      CourseFileTypeResolver.resolveCategory(doc),
                    ),
                    color: catColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "$ext File · $sizeLabel",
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
                        "MIME: $mime",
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
              ],
            ),
          ),
          if (text.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              "Indexed Study Notes",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: isDark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoBinaryFallback(bool isDark, {String? reason}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.preview_outlined,
              size: 40,
              color: isDark
                  ? AppTheme.darkTextTertiary
                  : AppTheme.lightTextTertiary,
            ),
            const SizedBox(height: 12),
            Text(
              "No previewable content is available for this file.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
              ),
            ),
            if (reason != null && reason.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                reason,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                ),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadPreviewPayload,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }
}
