import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/models/course_model.dart';
import '../../courses/domain/course_file_type.dart';

/// Upload screen for adding any whole study file (PDF, docs, images, notes, and other files)
/// into a course folder, backed by Cloudflare R2 + Supabase + full-document RAG indexing.
class DocumentUploadScreen extends ConsumerStatefulWidget {
  final CourseModel? selectedCourse;

  const DocumentUploadScreen({super.key, this.selectedCourse});

  @override
  ConsumerState<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState extends ConsumerState<DocumentUploadScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  CourseModel? _course;
  Uint8List? _pickedFileBytes;
  String? _pickedFileName;
  int? _detectedPageCount;
  bool _isExtracting = false;
  bool _isProcessing = false;
  String _processingStep = "";

  @override
  void initState() {
    super.initState();
    _course = widget.selectedCourse;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  int _inferPageCountFromText(String text) {
    final matches = RegExp(
      r'\[Page\s*\d+\]|---+\s*Page\s*\d+|Page\s+\d+:\s*|\f',
      caseSensitive: false,
    ).allMatches(text).length;
    if (matches > 0) return matches;
    final wordCount = text.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).length;
    if (wordCount > 0) return (wordCount / 120).ceil().clamp(1, 999);
    return 1;
  }

  Future<void> _pickFile() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.any);
      if (file == null) return;

      setState(() {
        _isExtracting = true;
        _pickedFileName = file.name;
        _titleController.text = file.name;
      });

      final bytes = await file.readAsBytes();
      final ext = CourseFileTypeResolver.extractExtension(file.name);
      final category = CourseFileTypeResolver.categoryForExtension(ext);

      int detectedPages = 1;
      String extractedText = '';

      if (bytes.isNotEmpty && category == CourseFileCategory.pdf) {
        try {
          final pdfDoc = PdfDocument(inputBytes: bytes);
          detectedPages = pdfDoc.pages.count;
          final extractor = PdfTextExtractor(pdfDoc);
          final buffer = StringBuffer();
          for (int i = 0; i < detectedPages; i++) {
            final pageText =
                extractor.extractText(startPageIndex: i, endPageIndex: i).trim();
            if (pageText.isNotEmpty) {
              buffer.writeln('[Page ${i + 1}]');
              buffer.writeln(pageText);
              buffer.writeln();
            }
          }
          pdfDoc.dispose();
          extractedText = buffer.toString().trim();
        } catch (e) {
          debugPrint("⚠️ PDF text extraction fallback: $e");
        }
      } else if (bytes.isNotEmpty && CourseFileTypeResolver.isPlainTextExtension(ext)) {
        extractedText = utf8.decode(bytes, allowMalformed: true);
        detectedPages = _inferPageCountFromText(extractedText);
      }

      if (!mounted) return;
      setState(() {
        _pickedFileBytes = bytes;
        _detectedPageCount = detectedPages;
        _isExtracting = false;
        if (extractedText.isNotEmpty) {
          _contentController.text = extractedText;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isExtracting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not read selected file: $e")),
        );
      }
    }
  }

  Future<void> _processAndUpload() async {
    final courses = ref.read(coursesProvider);
    final activeCourse = _course ?? (courses.isNotEmpty ? courses.first : null);

    if (activeCourse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Create a course folder first before uploading files.")),
      );
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select a file or enter a file name.")),
      );
      return;
    }

    final manualText = _contentController.text.trim();
    final textPayload = manualText.isNotEmpty
        ? manualText
        : "Uploaded file: $title";

    final pageCount = _detectedPageCount ?? _inferPageCountFromText(textPayload);

    setState(() {
      _isProcessing = true;
      _processingStep = "Uploading whole document to Cloudflare R2 & indexing for AI Tutor...";
    });

    await ref.read(documentsProvider.notifier).uploadDocument(
          courseId: activeCourse.id,
          title: title,
          fullText: textPayload,
          pageCountOverride: pageCount,
          rawFileBytes: _pickedFileBytes,
          fileName: _pickedFileName,
        );

    if (!mounted) return;
    setState(() => _isProcessing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Uploaded $title to ${activeCourse.code}")),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final courses = ref.watch(coursesProvider);
    final currentCourseId = (_course != null && courses.any((c) => c.id == _course!.id))
        ? _course!.id
        : (courses.isNotEmpty ? courses.first.id : null);

    final pickedExt = _pickedFileName != null
        ? CourseFileTypeResolver.extractExtension(_pickedFileName!)
        : null;
    final pickedCategory = pickedExt != null
        ? CourseFileTypeResolver.categoryForExtension(pickedExt)
        : null;

    String subtitle = "PDF, Word/Slides, images, Markdown, text notes, or any file";
    if (_isExtracting) {
      subtitle = "Reading full document...";
    } else if (_pickedFileBytes != null && pickedCategory != null) {
      final sizeKb = (_pickedFileBytes!.length / 1024).toStringAsFixed(1);
      final pagesInfo = _detectedPageCount != null && pickedCategory == CourseFileCategory.pdf
          ? " · $_detectedPageCount ${_detectedPageCount == 1 ? 'page' : 'pages'}"
          : "";
      subtitle = "${pickedCategory.singularLabel} · $sizeKb KB$pagesInfo · Whole file ready";
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Upload Course File"),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Destination Course Folder",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: currentCourseId,
                  decoration: const InputDecoration(hintText: "Select course folder"),
                  items: courses
                      .map((c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Text("${c.code} — ${c.title}"),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _course = courses.firstWhere((c) => c.id == val));
                    }
                  },
                ),

                const SizedBox(height: 20),

                // Whole-file Picker Card
                Material(
                  color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: (_isProcessing || _isExtracting) ? null : _pickFile,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _pickedFileBytes != null
                              ? accent.withValues(alpha: 0.45)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : Colors.black.withValues(alpha: 0.10)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: _isExtracting
                                ? Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: accent,
                                    ),
                                  )
                                : Icon(
                                    pickedCategory != null
                                        ? CourseFileTypeResolver.iconForCategory(pickedCategory)
                                        : Icons.upload_file_outlined,
                                    color: accent,
                                    size: 22,
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pickedFileName ?? "Choose whole file from device",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppTheme.darkTextPrimary
                                        : AppTheme.lightTextPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  subtitle,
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
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: (_isProcessing || _isExtracting) ? null : _pickFile,
                            child: Text(_pickedFileBytes != null ? "Replace" : "Browse"),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: "File Name",
                    hintText: "e.g. Lecture_06.pdf, Diagram.png, Notes.md",
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  "Extracted Text / Optional Study Notes",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Automatically extracted for PDFs and text notes; optional for images or other files.",
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _contentController,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    hintText: "Optional study notes or extracted document text...",
                  ),
                ),

                const SizedBox(height: 24),

                if (_isProcessing) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  Text(
                    _processingStep,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: (_isProcessing || _isExtracting) ? null : _processAndUpload,
                    icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: const Text("Upload & Save to Folder"),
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
