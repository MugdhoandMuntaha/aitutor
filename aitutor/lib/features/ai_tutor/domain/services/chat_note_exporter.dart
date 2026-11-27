import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../../shared/models/chat_message_model.dart';

/// Output document formats supported when converting AI Tutor chat portions to course notes.
enum ChatNoteFormat {
  markdown('md', 'Markdown (.md)'),
  pdf('pdf', 'PDF (.pdf)');

  final String extension;
  final String label;

  const ChatNoteFormat(this.extension, this.label);
}

/// Result of converting a chat excerpt into a persisted note payload.
typedef ChatNoteExportResult = ({
  Uint8List bytes,
  int pageCount,
  String fileName,
  String fullText,
});

/// Pure domain service converting any selected portion of AI Tutor chat messages
/// into structured Markdown (`.md`) or paginated multi-page PDF (`.pdf`) study notes.
class ChatNoteExporter {
  /// Builds an editable draft body from one or more selected [ChatMessage] items.
  static String buildEditableDraftFromMessages(
    List<ChatMessage> messages, {
    bool includeRoleHeaders = true,
    bool includeCitations = true,
  }) {
    if (messages.isEmpty) return '';

    final buffer = StringBuffer();
    final showHeaders = includeRoleHeaders && messages.length > 1;

    for (int i = 0; i < messages.length; i++) {
      final msg = messages[i];
      if (i > 0) {
        buffer.writeln();
        buffer.writeln('---');
        buffer.writeln();
      }
      if (showHeaders) {
        buffer.writeln(msg.isUser ? '### You' : '### Academic Tutor');
        buffer.writeln();
      }
      buffer.writeln(msg.text.trim());

      if (includeCitations && msg.citations.isNotEmpty) {
        buffer.writeln();
        final sources = msg.citations
            .map((c) => '${c.documentTitle} (p.${c.pageNumber})')
            .join(', ');
        buffer.writeln('> Sources: $sources');
      }
    }
    return buffer.toString().trim();
  }

  /// Suggests a concise, readable filename base from selected chat messages.
  static String suggestTitleFromMessages(
    List<ChatMessage> messages, {
    String? fallbackSessionTitle,
  }) {
    for (final msg in messages) {
      final lines = msg.text.split('\n');
      for (final rawLine in lines) {
        final cleaned = rawLine
            .replaceAll(RegExp(r'^#{1,6}\s*'), '')
            .replaceAll(RegExp(r'[*_`>\[\]]'), '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (cleaned.length >= 6) {
          final clipped = cleaned.length > 44
              ? '${cleaned.substring(0, 44).trim()} Notes'
              : '$cleaned Notes';
          return clipped;
        }
      }
    }
    if (fallbackSessionTitle != null && fallbackSessionTitle.trim().isNotEmpty) {
      return '${fallbackSessionTitle.trim()} Notes';
    }
    return 'AI Tutor Study Notes';
  }

  /// Normalizes user-entered note title into a valid filename with the target extension.
  static String sanitizeFileName(String rawTitle, ChatNoteFormat format) {
    final withoutExt = rawTitle
        .trim()
        .replaceAll(RegExp(r'\.(md|markdown|pdf|txt)$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final baseName = withoutExt.isEmpty ? 'AI Tutor Study Notes' : withoutExt;
    return '$baseName.${format.extension}';
  }

  /// Builds a complete Markdown note document including heading and optional course metadata.
  static String buildMarkdownDocument({
    required String title,
    required String bodyText,
    String? courseLabel,
    DateTime? timestamp,
  }) {
    final displayTitle = title
        .trim()
        .replaceAll(RegExp(r'\.(md|markdown|pdf|txt)$', caseSensitive: false), '')
        .trim();
    final effectiveTitle =
        displayTitle.isEmpty ? 'AI Tutor Study Notes' : displayTitle;
    final formattedDate =
        DateFormat('MMM d, yyyy · h:mm a').format(timestamp ?? DateTime.now());

    final metaParts = <String>[
      if (courseLabel != null && courseLabel.trim().isNotEmpty)
        'Course: ${courseLabel.trim()}',
      'Saved from AI Tutor on $formattedDate',
    ];

    final buffer = StringBuffer()
      ..writeln('# $effectiveTitle')
      ..writeln()
      ..writeln('*${metaParts.join(' · ')}*')
      ..writeln()
      ..writeln(bodyText.trim());

    return buffer.toString().trimRight();
  }

  /// Generates binary payload (`.md` UTF-8 or multi-page `.pdf`), page count, and indexed text.
  static Future<ChatNoteExportResult> exportToBytes({
    required String title,
    required String bodyText,
    required ChatNoteFormat format,
    String? courseLabel,
    DateTime? timestamp,
  }) async {
    final fileName = sanitizeFileName(title, format);
    final trimmedBody = bodyText.trim();

    if (format == ChatNoteFormat.markdown) {
      final markdown = buildMarkdownDocument(
        title: title,
        bodyText: trimmedBody,
        courseLabel: courseLabel,
        timestamp: timestamp,
      );
      final bytes = Uint8List.fromList(utf8.encode(markdown));
      final wordCount =
          markdown.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final inferredPages = (wordCount / 220).ceil().clamp(1, 999);
      return (
        bytes: bytes,
        pageCount: inferredPages,
        fileName: fileName,
        fullText: markdown,
      );
    }

    final pdfDoc = PdfDocument();
    pdfDoc.pageSettings.size = PdfPageSize.a4;
    pdfDoc.pageSettings.margins.all = 40;

    final page = pdfDoc.pages.add();
    final pageWidth = page.getClientSize().width;

    final displayTitle = title
        .trim()
        .replaceAll(RegExp(r'\.(md|markdown|pdf|txt)$', caseSensitive: false), '')
        .trim();
    final safeTitle = _sanitizeForWinAnsi(
      displayTitle.isEmpty ? 'AI Tutor Study Notes' : displayTitle,
    );

    final formattedDate =
        DateFormat('MMM d, yyyy · h:mm a').format(timestamp ?? DateTime.now());
    final metaLine = _sanitizeForWinAnsi([
      if (courseLabel != null && courseLabel.trim().isNotEmpty)
        courseLabel.trim(),
      'Saved from AI Tutor on $formattedDate',
    ].join('  |  '));

    // Indigo accent rule
    page.graphics.drawRectangle(
      brush: PdfSolidBrush(PdfColor(79, 70, 229)),
      bounds: Rect.fromLTWH(0, 0, pageWidth, 4),
    );

    final titleFont =
        PdfStandardFont(PdfFontFamily.helvetica, 18, style: PdfFontStyle.bold);
    final titleElement = PdfTextElement(
      text: safeTitle,
      font: titleFont,
      brush: PdfSolidBrush(PdfColor(24, 24, 27)),
    );
    final titleResult = titleElement.draw(
      page: page,
      bounds: Rect.fromLTWH(0, 14, pageWidth, 64),
    )!;

    final metaFont = PdfStandardFont(PdfFontFamily.helvetica, 9.5);
    final metaElement = PdfTextElement(
      text: metaLine,
      font: metaFont,
      brush: PdfSolidBrush(PdfColor(100, 100, 112)),
    );
    final metaResult = metaElement.draw(
      page: titleResult.page,
      bounds: Rect.fromLTWH(
        0,
        titleResult.bounds.bottom + 4,
        pageWidth,
        30,
      ),
    )!;

    // Divider below header
    final dividerY = metaResult.bounds.bottom + 8;
    metaResult.page.graphics.drawLine(
      PdfPen(PdfColor(220, 220, 228), width: 0.75),
      Offset(0, dividerY),
      Offset(pageWidth, dividerY),
    );

    // Body content paginated automatically across A4 pages
    final bodyFont = PdfStandardFont(PdfFontFamily.helvetica, 11);
    final bodyTextForPdf = _formatMarkdownLightlyForPdf(trimmedBody);
    final bodyElement = PdfTextElement(
      text: bodyTextForPdf,
      font: bodyFont,
      brush: PdfSolidBrush(PdfColor(32, 32, 38)),
      format: PdfStringFormat(lineSpacing: 4),
    );
    bodyElement.draw(
      page: metaResult.page,
      bounds: Rect.fromLTWH(
        0,
        dividerY + 14,
        pageWidth,
        metaResult.page.getClientSize().height - (dividerY + 14),
      ),
      format: PdfLayoutFormat(layoutType: PdfLayoutType.paginate),
    );

    final savedBytes = Uint8List.fromList(await pdfDoc.save());
    final pageCount = pdfDoc.pages.count;
    pdfDoc.dispose();

    return (
      bytes: savedBytes,
      pageCount: pageCount > 0 ? pageCount : 1,
      fileName: fileName,
      fullText: trimmedBody,
    );
  }

  /// Cleans Markdown markers subtly for readable PDF prose and normalizes WinAnsi glyphs.
  static String _formatMarkdownLightlyForPdf(String text) {
    final normalized = text
        .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
        .replaceAll(RegExp(r'```[a-zA-Z0-9_-]*\n?'), '')
        .replaceAll('```', '')
        .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1) ?? '');
    return _sanitizeForWinAnsi(normalized);
  }

  /// Maps common Unicode math/typography characters to ASCII/WinAnsi equivalents so
  /// Syncfusion standard PDF fonts never fail or drop glyphs.
  static String _sanitizeForWinAnsi(String input) {
    const replacements = <String, String>{
      '\u2192': '->',
      '\u2190': '<-',
      '\u2194': '<->',
      '\u21D2': '=>',
      '\u2022': '*',
      '\u2014': '-',
      '\u2013': '-',
      '\u2018': "'",
      '\u2019': "'",
      '\u201C': '"',
      '\u201D': '"',
      '\u2026': '...',
      '\u00B7': ' | ',
      '\u00D7': 'x',
      '\u00F7': '/',
      '\u2264': '<=',
      '\u2265': '>=',
      '\u2260': '!=',
      '\u2248': '~=',
      '\u221E': 'infinity',
      '\u2212': '-',
      '\u2208': 'in',
      '\u2200': 'for all',
      '\u2203': 'exists',
      '\u03BB': 'lambda',
      '\u03B8': 'theta',
      '\u03A9': 'Omega',
      '\u03A3': 'Sigma',
      '\u03C0': 'pi',
      '\u03B1': 'alpha',
      '\u03B2': 'beta',
      '\u03B4': 'delta',
      '\u03B5': 'epsilon',
      '\u2713': '[ok]',
      '\u2714': '[ok]',
      '\u2717': '[x]',
    };

    var out = input;
    replacements.forEach((k, v) {
      out = out.replaceAll(k, v);
    });

    // Replace any remaining non-WinAnsi code points (keep CR/LF/Tab and <= 0xFF).
    final buf = StringBuffer();
    for (final rune in out.runes) {
      if (rune == 0x0A ||
          rune == 0x0D ||
          rune == 0x09 ||
          (rune >= 0x20 && rune <= 0xFF)) {
        buf.writeCharCode(rune);
      } else {
        buf.write(' ');
      }
    }
    return buf.toString();
  }
}
