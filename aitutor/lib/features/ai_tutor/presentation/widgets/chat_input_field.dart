import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/course_model.dart';
import '../../domain/models/tutor_mode.dart';

/// Accessible, responsive chat composer with visible keyboard focus ring,
/// IME-safe Enter-to-send / Shift+Enter newline handling, active context indicator,
/// voice input feedback, and async loading state.
class ChatInputField extends StatefulWidget {
  final TextEditingController controller;
  final bool isListening;
  final bool isLoading;
  final CourseModel? selectedCourse;
  final String tutorModeId;
  final VoidCallback onToggleListen;
  final ValueChanged<String> onSendMessage;

  const ChatInputField({
    super.key,
    required this.controller,
    required this.isListening,
    required this.isLoading,
    required this.selectedCourse,
    required this.tutorModeId,
    required this.onToggleListen,
    required this.onSendMessage,
  });

  @override
  State<ChatInputField> createState() => _ChatInputFieldState();
}

class _ChatInputFieldState extends State<ChatInputField> {
  final FocusNode _inputFocusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _inputFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted && _isFocused != _inputFocusNode.hasFocus) {
      setState(() => _isFocused = _inputFocusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _inputFocusNode.removeListener(_onFocusChange);
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _submitCurrentText() {
    if (widget.isLoading) return;
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;
    widget.onSendMessage(text);
    widget.controller.clear();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final isEnter = event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) return KeyEventResult.ignored;

    // Preserve Shift+Enter for multi-line study questions and ignore active IME composition.
    if (HardwareKeyboard.instance.isShiftPressed ||
        !widget.controller.value.composing.isCollapsed) {
      return KeyEventResult.ignored;
    }

    _submitCurrentText();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final secondaryText =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final mutedText =
        isDark ? AppTheme.darkTextTertiary : AppTheme.lightTextTertiary;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final bottomPadding = MediaQuery.of(context).padding.bottom > 0
        ? MediaQuery.of(context).padding.bottom + 8
        : 12.0;

    final mode = TutorMode.fromId(widget.tutorModeId);
    final contextSummary = widget.selectedCourse != null
        ? "${widget.selectedCourse!.code} · ${mode.shortLabel}"
        : "All courses · ${mode.shortLabel}";
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.isListening)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accentRose.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.accentRose.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.graphic_eq_rounded,
                              size: 15,
                              color: AppTheme.accentRose,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Listening — speak your question or tap mic to stop",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppTheme.darkTextPrimary
                                    : AppTheme.lightTextPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Main Composer Card with Focus Ring
                AnimatedContainer(
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: widget.isListening
                          ? AppTheme.accentRose
                          : (_isFocused
                              ? accent
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : Colors.black.withValues(alpha: 0.10))),
                      width: _isFocused || widget.isListening ? 1.5 : 1.0,
                    ),
                    boxShadow: [
                      if (_isFocused)
                        BoxShadow(
                          color: accent.withValues(alpha: 0.14),
                          blurRadius: 0,
                          spreadRadius: 2.5,
                        )
                      else
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.18 : 0.04,
                          ),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Voice Input Button (>=44x44 touch target)
                      Semantics(
                        button: true,
                        toggled: widget.isListening,
                        label: widget.isListening
                            ? "Stop voice dictation"
                            : "Start voice dictation",
                        child: IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          style: widget.isListening
                              ? IconButton.styleFrom(
                                  backgroundColor:
                                      AppTheme.accentRose.withValues(alpha: 0.12),
                                )
                              : null,
                          icon: Icon(
                            widget.isListening
                                ? Icons.mic_rounded
                                : Icons.mic_none_rounded,
                            color: widget.isListening
                                ? AppTheme.accentRose
                                : secondaryText,
                            size: 20,
                          ),
                          tooltip: widget.isListening
                              ? "Stop listening"
                              : "Voice input",
                          onPressed: widget.onToggleListen,
                        ),
                      ),

                      const SizedBox(width: 4),

                      // Multiline Input Field with IME-safe Enter shortcut
                      Expanded(
                        child: Focus(
                          onKeyEvent: _handleKeyEvent,
                          child: Semantics(
                            textField: true,
                            label: "Ask your academic tutor",
                            child: TextField(
                              controller: widget.controller,
                              focusNode: _inputFocusNode,
                              minLines: 1,
                              maxLines: 5,
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.45,
                                color: isDark
                                    ? AppTheme.darkTextPrimary
                                    : AppTheme.lightTextPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: widget.isListening
                                    ? "Listening..."
                                    : "Ask a question about your course materials...",
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: mutedText,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 10,
                                ),
                                filled: false,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Send / Loading Button (>=44x44 touch target)
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: widget.controller,
                        builder: (context, value, _) {
                          final hasText = value.text.trim().isNotEmpty;
                          final canSend = hasText && !widget.isLoading;

                          return Semantics(
                            button: true,
                            enabled: canSend,
                            label: widget.isLoading
                                ? "Generating response"
                                : "Send question",
                            child: Tooltip(
                              message: widget.isLoading
                                  ? "Generating response..."
                                  : (hasText ? "Send (Enter)" : "Type a question to send"),
                              child: Material(
                                color: canSend
                                    ? AppTheme.primaryIndigo
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.black.withValues(alpha: 0.05)),
                                borderRadius: BorderRadius.circular(10),
                                child: InkWell(
                                  onTap: canSend ? _submitCurrentText : null,
                                  borderRadius: BorderRadius.circular(10),
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Center(
                                      child: widget.isLoading
                                          ? SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: accent,
                                              ),
                                            )
                                          : Icon(
                                              Icons.arrow_upward_rounded,
                                              size: 20,
                                              color: canSend
                                                  ? Colors.white
                                                  : mutedText,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Helper & Active Context Metadata Row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          "Context: $contextSummary",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (screenWidth >= 560) ...[
                        const SizedBox(width: 12),
                        Text(
                          "Enter to send · Shift+Enter for new line",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: mutedText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
