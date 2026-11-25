import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Formatter that parses LaTeX formulas ($$...$$ and \[...\]) and renders
/// rich Markdown with clean academic typography.
/// Follows Single Responsibility Principle (SRP).
class ChatMathMarkdownViewer extends StatelessWidget {
  final String rawText;
  final Color textColor;

  const ChatMathMarkdownViewer({
    super.key,
    required this.rawText,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final RegExp blockEqRegex = RegExp(r'(\$\$[\s\S]*?\$\$|\\\[[\s\S]*?\\\])');
    final matches = blockEqRegex.allMatches(rawText);

    if (matches.isEmpty) {
      return _buildMarkdownSegment(context, rawText, textColor);
    }

    final List<Widget> children = [];
    int lastIndex = 0;

    for (final match in matches) {
      if (match.start > lastIndex) {
        final textSegment = rawText.substring(lastIndex, match.start);
        if (textSegment.trim().isNotEmpty) {
          children.add(_buildMarkdownSegment(context, textSegment, textColor));
        }
      }

      String eqRaw = match.group(0)!;
      String texCode = eqRaw;
      if (texCode.startsWith(r'$$') && texCode.endsWith(r'$$')) {
        texCode = texCode.substring(2, texCode.length - 2).trim();
      } else if (texCode.startsWith(r'\[') && texCode.endsWith(r'\]')) {
        texCode = texCode.substring(2, texCode.length - 2).trim();
      }

      // Clean $1 artifacts if any exist
      texCode = texCode.replaceAll(r'$1', '');

      final isDark = Theme.of(context).brightness == Brightness.dark;
      final isLightText = textColor.computeLuminance() > 0.5;
      final mathBgColor = isLightText
          ? Colors.black.withValues(alpha: 0.22)
          : (isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF4F4F5));
      final mathBorderColor = isLightText
          ? Colors.white.withValues(alpha: 0.22)
          : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08));

      children.add(
        Container(
          width: double.infinity,
          alignment: Alignment.center,
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: mathBgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: mathBorderColor,
              width: 1.0,
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Math.tex(
              texCode,
              textStyle: TextStyle(
                color: textColor,
                fontSize: 16,
              ),
              onErrorFallback: (err) {
                return Text(
                  texCode,
                  style: TextStyle(
                    color: textColor,
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                );
              },
            ),
          ),
        ),
      );

      lastIndex = match.end;
    }

    if (lastIndex < rawText.length) {
      final remaining = rawText.substring(lastIndex);
      if (remaining.trim().isNotEmpty) {
        children.add(_buildMarkdownSegment(context, remaining, textColor));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildMarkdownSegment(BuildContext context, String text, Color textColor) {
    final cleanedText = _cleanInlineMath(text);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLightText = textColor.computeLuminance() > 0.5;
    return MarkdownBody(
      data: cleanedText,
      selectable: true,
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: TextStyle(color: textColor, fontSize: 14.5, height: 1.55),
        h1: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.w600, height: 1.3),
        h2: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
        h3: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.w600, height: 1.4),
        listBullet: TextStyle(color: textColor),
        strong: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        tableHead: TextStyle(fontWeight: FontWeight.w600, color: textColor, fontSize: 13),
        tableBody: TextStyle(color: textColor, fontSize: 13),
        tableBorder: TableBorder.all(
          color: isLightText
              ? Colors.white.withValues(alpha: 0.25)
              : (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.12)),
          width: 1,
        ),
        tableCellsPadding: const EdgeInsets.all(8),
        code: TextStyle(
          backgroundColor: isLightText
              ? Colors.black.withValues(alpha: 0.20)
              : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06)),
          color: textColor,
          fontFamily: 'monospace',
          fontSize: 13,
        ),
      ),
    );
  }

  String _cleanInlineMath(String text) {
    if (text.isEmpty) return text;
    String s = text;

    // Convert single inline dollar math $eq$ into bold/clean notation
    s = s.replaceAllMapped(RegExp(r'\$([^$\n]+)\$'), (m) {
      String eq = m.group(1)?.trim() ?? '';
      return '**${_cleanSimpleMath(eq)}**';
    });

    // Convert \(eq\) into bold/clean notation
    s = s.replaceAllMapped(RegExp(r'\\\((.*?)\\\)'), (m) {
      String eq = m.group(1)?.trim() ?? '';
      return '**${_cleanSimpleMath(eq)}**';
    });

    return s;
  }

  String _cleanSimpleMath(String eq) {
    String s = eq;
    s = s.replaceAll(r'\to', '→');
    s = s.replaceAll(r'\rightarrow', '→');
    s = s.replaceAll(r'\approx', '≈');
    s = s.replaceAll(r'\infty', '∞');
    s = s.replaceAll(r'\times', '×');
    s = s.replaceAll(r'\cdot', '·');
    s = s.replaceAll(r'\le', '≤');
    s = s.replaceAll(r'\ge', '≥');
    s = s.replaceAll(r'\neq', '≠');
    s = s.replaceAll(r'\_', '_');
    s = s.replaceAllMapped(RegExp(r'\\text\s*\{([^}]+)\}'), (m) => m.group(1) ?? '');
    s = s.replaceAllMapped(RegExp(r'\\([a-zA-Z]+)'), (m) => m.group(1) ?? '');
    return s.replaceAll('{', '').replaceAll('}', '').trim();
  }
}
