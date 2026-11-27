import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/chat_message_model.dart';
import '../../../../shared/models/course_model.dart';
import '../../domain/services/chat_note_exporter.dart';

/// Modal dialog allowing the user to convert any selected/edited portion of AI Tutor chat
/// into a `.pdf` or `.md` note saved inside a specified course folder (R2 + Supabase + RAG).
class SaveChatNoteDialog extends ConsumerStatefulWidget {
  final List<ChatMessage> selectedMessages;
  final CourseModel? initialCourse;
  final String? sessionTitle;

  const SaveChatNoteDialog({
    super.key,
    required this.selectedMessages,
    this.initialCourse,
    this.sessionTitle,
  });

  static Future<void> show(
    BuildContext context, {
    required List<ChatMessage> selectedMessages,
    CourseModel? initialCourse,
    String? sessionTitle,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => SaveChatNoteDialog(
        selectedMessages: selectedMessages,
        initialCourse: initialCourse,
        sessionTitle: sessionTitle,
      ),
    );
  }

  @override
  ConsumerState<SaveChatNoteDialog> createState() => _SaveChatNoteDialogState();
}

class _SaveChatNoteDialogState extends ConsumerState<SaveChatNoteDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _excerptController;
  ChatNoteFormat _format = ChatNoteFormat.pdf;
  String? _selectedCourseId;
  bool _includeSpeakerHeaders = true;
  bool _includeCitations = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.initialCourse?.id;
    _titleController = TextEditingController(
      text: ChatNoteExporter.suggestTitleFromMessages(
        widget.selectedMessages,
        fallbackSessionTitle: widget.sessionTitle,
      ),
    );
    _excerptController = TextEditingController(
      text: ChatNoteExporter.buildEditableDraftFromMessages(
        widget.selectedMessages,
        includeRoleHeaders: _includeSpeakerHeaders,
        includeCitations: _includeCitations,
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _excerptController.dispose();
    super.dispose();
  }

  void _rebuildExcerpt() {
    _excerptController.text = ChatNoteExporter.buildEditableDraftFromMessages(
      widget.selectedMessages,
      includeRoleHeaders: _includeSpeakerHeaders,
      includeCitations: _includeCitations,
    );
  }

  Future<void> _saveNote() async {
    final courses = ref.read(coursesProvider);
    if (courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Create a course folder in the Courses tab first."),
        ),
      );
      return;
    }

    final targetCourse = courses.firstWhere(
      (c) => c.id == _selectedCourseId,
      orElse: () => courses.first,
    );
    final excerpt = _excerptController.text.trim();
    if (excerpt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Include at least a short portion of chat text to save."),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final exported = await ChatNoteExporter.exportToBytes(
        title: _titleController.text,
        bodyText: excerpt,
        format: _format,
        courseLabel: "${targetCourse.code} — ${targetCourse.title}",
      );

      await ref.read(documentsProvider.notifier).uploadDocument(
            courseId: targetCourse.id,
            title: exported.fileName,
            fullText: exported.fullText,
            pageCountOverride: exported.pageCount,
            rawFileBytes: exported.bytes,
            fileName: exported.fileName,
          );

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Saved ${exported.fileName} to ${targetCourse.code}",
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not save note: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final courses = ref.watch(coursesProvider);
    final effectiveCourseId =
        (_selectedCourseId != null && courses.any((c) => c.id == _selectedCourseId))
            ? _selectedCourseId
            : (courses.isNotEmpty ? courses.first.id : null);

    final hasCitations =
        widget.selectedMessages.any((m) => m.citations.isNotEmpty);
    final targetFilename =
        ChatNoteExporter.sanitizeFileName(_titleController.text, _format);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.note_add_outlined,
                      size: 19,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Save Chat Portion as Note",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.darkTextPrimary
                                : AppTheme.lightTextPrimary,
                          ),
                        ),
                        Text(
                          "${widget.selectedMessages.length} ${widget.selectedMessages.length == 1 ? 'message' : 'messages'} selected · $targetFilename",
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
                  IconButton(
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    tooltip: "Close",
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Course folder selector
                      Text(
                        "Destination Course Folder",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (courses.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: AppTheme.accentAmber.withValues(alpha: 0.12),
                          ),
                          child: const Text(
                            "No course folders found. Create a course in the Courses tab first.",
                            style: TextStyle(fontSize: 13),
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: effectiveCourseId,
                          decoration: const InputDecoration(
                            hintText: "Choose course folder",
                          ),
                          items: courses
                              .map((c) => DropdownMenuItem<String>(
                                    value: c.id,
                                    child: Text("${c.code} — ${c.title}"),
                                  ))
                              .toList(),
                          onChanged: _isSaving
                              ? null
                              : (val) {
                                  if (val != null) {
                                    setState(() => _selectedCourseId = val);
                                  }
                                },
                        ),

                      const SizedBox(height: 16),

                      // Format + Title row (responsive)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 480;
                          final titleField = TextField(
                            controller: _titleController,
                            enabled: !_isSaving,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: "Note File Name",
                              hintText: "e.g., Deadlock Summary",
                            ),
                          );
                          final formatPicker = SegmentedButton<ChatNoteFormat>(
                            segments: ChatNoteFormat.values
                                .map(
                                  (f) => ButtonSegment<ChatNoteFormat>(
                                    value: f,
                                    label: Text(
                                      f == ChatNoteFormat.pdf ? "PDF" : "Markdown",
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    icon: Icon(
                                      f == ChatNoteFormat.pdf
                                          ? Icons.picture_as_pdf_outlined
                                          : Icons.description_outlined,
                                      size: 16,
                                    ),
                                  ),
                                )
                                .toList(),
                            selected: {_format},
                            onSelectionChanged: _isSaving
                                ? null
                                : (s) => setState(() => _format = s.first),
                            showSelectedIcon: false,
                          );

                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                titleField,
                                const SizedBox(height: 12),
                                formatPicker,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: titleField),
                              const SizedBox(width: 12),
                              formatPicker,
                            ],
                          );
                        },
                      ),

                      if (widget.selectedMessages.length > 1 || hasCitations) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (widget.selectedMessages.length > 1)
                              FilterChip(
                                label: const Text("Speaker labels"),
                                selected: _includeSpeakerHeaders,
                                onSelected: _isSaving
                                    ? null
                                    : (v) {
                                        setState(() {
                                          _includeSpeakerHeaders = v;
                                          _rebuildExcerpt();
                                        });
                                      },
                              ),
                            if (hasCitations)
                              FilterChip(
                                label: const Text("Include sources"),
                                selected: _includeCitations,
                                onSelected: _isSaving
                                    ? null
                                    : (v) {
                                        setState(() {
                                          _includeCitations = v;
                                          _rebuildExcerpt();
                                        });
                                      },
                              ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 14),
                      Text(
                        "Chat Excerpt (edit or trim to keep only what you want)",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _excerptController,
                        enabled: !_isSaving,
                        minLines: 8,
                        maxLines: 14,
                        style: const TextStyle(fontSize: 13, height: 1.45),
                        decoration: const InputDecoration(
                          alignLabelWithHint: true,
                          hintText: "Paste or trim the chat portion to save...",
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: (_isSaving || courses.isEmpty) ? null : _saveNote,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryIndigo,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                    ),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _format == ChatNoteFormat.pdf
                                ? Icons.picture_as_pdf_outlined
                                : Icons.save_alt_rounded,
                            size: 18,
                          ),
                    label: Text(
                      _isSaving
                          ? "Saving..."
                          : (_format == ChatNoteFormat.pdf
                              ? "Save PDF to Folder"
                              : "Save Markdown to Folder"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
