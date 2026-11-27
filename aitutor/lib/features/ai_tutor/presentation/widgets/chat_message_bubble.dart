import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/chat_message_model.dart';
import '../../../../shared/models/user_profile_model.dart';
import '../../../../shared/widgets/profile_avatar.dart';
import 'chat_math_markdown_viewer.dart';
import 'citation_dialog.dart';

/// Single message bubble supporting user & AI tutor layouts, grounded citations,
/// LaTeX equations, readable prose measure, and accessible action controls.
class ChatMessageBubble extends StatefulWidget {
  final ChatMessage message;
  final UserProfileModel userProfile;
  final VoidCallback onSaveToMemory;
  final VoidCallback? onSpeak;
  final VoidCallback? onSaveAsNote;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onToggleSelect;

  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.userProfile,
    required this.onSaveToMemory,
    this.onSpeak,
    this.onSaveAsNote,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onToggleSelect,
  });

  @override
  State<ChatMessageBubble> createState() => _ChatMessageBubbleState();
}

class _ChatMessageBubbleState extends State<ChatMessageBubble> {
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  void _handleCopy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: widget.message.text));
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Copied to clipboard"),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = widget.message.isUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final secondaryText =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final mutedText =
        isDark ? AppTheme.darkTextTertiary : AppTheme.lightTextTertiary;

    // #4F46E5 with white text yields >6.5:1 WCAG AA contrast in both themes.
    final bubbleColor = isUser
        ? AppTheme.primaryIndigo
        : (isDark ? AppTheme.darkCard : AppTheme.lightSurface);

    final textColor = isUser
        ? Colors.white
        : (isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary);

    final screenWidth = MediaQuery.of(context).size.width;
    final maxBubbleWidth =
        screenWidth > 800 ? 640.0 : (screenWidth * 0.84).clamp(240.0, 640.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: widget.isSelectionMode ? widget.onToggleSelect : null,
        behavior: HitTestBehavior.translucent,
        child: Row(
          mainAxisAlignment:
              isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.isSelectionMode) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 6),
                child: Semantics(
                  checked: widget.isSelected,
                  label: "Select message for note export",
                  child: Checkbox(
                    value: widget.isSelected,
                    activeColor: accent,
                    onChanged: (_) => widget.onToggleSelect?.call(),
                  ),
                ),
              ),
            ],
            if (!isUser) ...[
              Semantics(
                excludeSemantics: true,
                child: Container(
                  margin: const EdgeInsets.only(top: 2, right: 10),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.12),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.school_rounded,
                      color: accent,
                      size: 16,
                    ),
                  ),
                ),
              ),
            ],

            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                child: Container(
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.circular(12),
                    border: widget.isSelectionMode && widget.isSelected
                        ? Border.all(color: accent, width: 2.0)
                        : (isUser
                            ? null
                            : Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.08),
                                width: 1.0,
                              )),
                  ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Role & timestamp metadata
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isUser ? "You" : "Academic Tutor",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isUser ? Colors.white.withValues(alpha: 0.85) : accent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(widget.message.timestamp),
                          style: TextStyle(
                            fontSize: 11,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: isUser
                                ? Colors.white.withValues(alpha: 0.72)
                                : mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    if (widget.message.hasImage) ...[
                      _ChatMessageImage(
                        message: widget.message,
                        isSelectionMode: widget.isSelectionMode,
                      ),
                      const SizedBox(height: 8),
                    ],

                    // Message body
                    ChatMathMarkdownViewer(
                      rawText: widget.message.text,
                      textColor: textColor,
                    ),

                    // Grounded Sources / Citations
                    if (!isUser && widget.message.citations.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : AppTheme.lightInputFill,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.verified_outlined,
                                  size: 14,
                                  color: isDark
                                      ? const Color(0xFF4CC38A)
                                      : AppTheme.accentEmerald,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    "Sources from your course materials",
                                    style: TextStyle(
                                      color: isDark
                                          ? AppTheme.darkTextPrimary
                                          : AppTheme.lightTextPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: widget.message.citations.map((c) {
                                return Semantics(
                                  button: true,
                                  label:
                                      "Open source ${c.documentTitle}, page ${c.pageNumber}",
                                  child: Material(
                                    color: isDark
                                        ? AppTheme.darkCard
                                        : AppTheme.lightSurface,
                                    borderRadius: BorderRadius.circular(8),
                                    child: InkWell(
                                      onTap: () => CitationDialog.show(context, c),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        constraints:
                                            const BoxConstraints(minHeight: 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: isDark
                                                ? Colors.white.withValues(alpha: 0.10)
                                                : Colors.black.withValues(alpha: 0.10),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.description_outlined,
                                              color: accent,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                "${c.documentTitle} · p.${c.pageNumber}",
                                                style: TextStyle(
                                                  color: isDark
                                                      ? AppTheme.darkTextPrimary
                                                      : AppTheme.lightTextPrimary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (!widget.isSelectionMode) ...[
                      const SizedBox(height: 6),

                      // Message Actions Row (min 36px touch height, 8px spacing)
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _MessageActionButton(
                            icon: _copied
                                ? Icons.check_rounded
                                : Icons.copy_outlined,
                            label: _copied ? "Copied" : "Copy",
                            semanticLabel: _copied
                                ? "Message copied"
                                : "Copy message text",
                            foregroundColor: isUser
                                ? Colors.white.withValues(alpha: 0.88)
                                : secondaryText,
                            onTap: () => _handleCopy(context),
                          ),
                          if (!isUser && widget.onSpeak != null)
                            _MessageActionButton(
                              icon: Icons.volume_up_outlined,
                              label: "Listen",
                              semanticLabel: "Read response aloud",
                              foregroundColor: secondaryText,
                              onTap: widget.onSpeak!,
                            ),
                          if (widget.onSaveAsNote != null)
                            _MessageActionButton(
                              icon: Icons.note_add_outlined,
                              label: "Save Note",
                              semanticLabel:
                                  "Save this message as PDF or Markdown note",
                              foregroundColor: isUser
                                  ? Colors.white.withValues(alpha: 0.92)
                                  : secondaryText,
                              onTap: widget.onSaveAsNote!,
                            ),
                          if (!isUser)
                            _MessageActionButton(
                              icon: Icons.bookmark_add_outlined,
                              label: "Save to Memory",
                              semanticLabel: "Save response to tutor memory",
                              foregroundColor: accent,
                              onTap: widget.onSaveToMemory,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          if (isUser) ...[
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Semantics(
                excludeSemantics: true,
                child: ProfileAvatar(profile: widget.userProfile, radius: 16),
              ),
            ),
          ],
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour =
        time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final ampm = time.hour >= 12 ? 'PM' : 'AM';
    return "$hour:$minute $ampm";
  }
}

class _ChatMessageImage extends StatelessWidget {
  final ChatMessage message;
  final bool isSelectionMode;

  const _ChatMessageImage({
    required this.message,
    required this.isSelectionMode,
  });

  Uint8List? _resolveMemoryBytes() {
    if (message.imageBytes != null && message.imageBytes!.isNotEmpty) {
      return message.imageBytes;
    }
    final url = message.imageUrl;
    if (url != null && url.startsWith('data:image')) {
      final commaIdx = url.indexOf(',');
      if (commaIdx != -1) {
        try {
          return base64Decode(url.substring(commaIdx + 1));
        } catch (_) {
          return null;
        }
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final memBytes = _resolveMemoryBytes();
    final url = message.imageUrl;

    Widget imageWidget;
    if (memBytes != null) {
      imageWidget = Image.memory(
        memBytes,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const _BrokenChatImage(),
      );
    } else if (url != null && url.isNotEmpty) {
      imageWidget = Image.network(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const _BrokenChatImage(),
      );
    } else {
      imageWidget = const _BrokenChatImage();
    }

    return GestureDetector(
      onTap: isSelectionMode
          ? null
          : () => showDialog<void>(
                context: context,
                builder: (ctx) => Dialog(
                  backgroundColor: Colors.black.withValues(alpha: 0.90),
                  insetPadding: const EdgeInsets.all(16),
                  child: Stack(
                    children: [
                      InteractiveViewer(
                        maxScale: 4.0,
                        child: Center(child: imageWidget),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          tooltip: "Close image",
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220, maxWidth: 340),
          child: imageWidget,
        ),
      ),
    );
  }
}

class _BrokenChatImage extends StatelessWidget {
  const _BrokenChatImage();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      height: 96,
      color: Colors.black.withValues(alpha: 0.10),
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, size: 28),
    );
  }
}

class _MessageActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String semanticLabel;
  final Color foregroundColor;
  final VoidCallback onTap;

  const _MessageActionButton({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.foregroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: foregroundColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
