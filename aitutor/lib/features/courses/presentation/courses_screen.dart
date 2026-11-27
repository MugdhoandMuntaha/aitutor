import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/models/course_model.dart';
import '../../../shared/models/document_model.dart';
import '../../../shared/widgets/weak_spot_radar_card.dart';
import '../../documents/presentation/document_upload_screen.dart';
import '../domain/course_file_type.dart';
import 'widgets/course_file_tile.dart';
import 'widgets/course_folder_card.dart';
import 'widgets/file_preview_modal.dart';

/// Courses screen organized as course folders containing all uploaded study files
/// (PDFs, Word/Slides docs, images, notes, and other attachments) with category filters
/// and a multi-format preview modal.
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  String? _openedCourseId;
  CourseFileCategory? _selectedCategory;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openFolder(CourseModel course) {
    setState(() {
      _openedCourseId = course.id;
      _selectedCategory = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  void _closeFolder() {
    setState(() {
      _openedCourseId = null;
      _selectedCategory = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(coursesProvider);
    final documents = ref.watch(documentsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    CourseModel? openedCourse;
    if (_openedCourseId != null) {
      openedCourse =
          courses.where((c) => c.id == _openedCourseId).firstOrNull;
      if (openedCourse == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _closeFolder();
        });
      }
    }

    if (openedCourse != null) {
      return _buildFolderDetailView(
        context,
        course: openedCourse,
        allDocs: documents,
        isDark: isDark,
      );
    }

    return _buildFoldersRootView(
      context,
      courses: courses,
      documents: documents,
      isDark: isDark,
    );
  }

  Widget _buildFoldersRootView(
    BuildContext context, {
    required List<CourseModel> courses,
    required List<DocumentModel> documents,
    required bool isDark,
  }) {
    final filteredCourses = courses.where((c) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.title.toLowerCase().contains(q) ||
          c.code.toLowerCase().contains(q) ||
          c.semester.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Course Folders"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _showAddCourseDialog(context),
              icon: const Icon(Icons.create_new_folder_outlined, size: 18),
              label: const Text("New Folder"),
            ),
          ),
        ],
      ),
      body: courses.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.folder_open_rounded,
                      size: 56,
                      color: isDark
                          ? AppTheme.darkTextTertiary
                          : AppTheme.lightTextTertiary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "No course folders yet",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Create a course folder to organize PDFs, docs, images, and notes.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _showAddCourseDialog(context),
                      icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                      label: const Text("Create Course Folder"),
                    ),
                  ],
                ),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: "Search course folders...",
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final crossCount = constraints.maxWidth >= 900
                              ? 3
                              : (constraints.maxWidth >= 560 ? 2 : 1);
                          return GridView.builder(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossCount,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              mainAxisExtent: 176,
                            ),
                            itemCount: filteredCourses.length,
                            itemBuilder: (context, index) {
                              final course = filteredCourses[index];
                              final courseDocs = documents
                                  .where((d) => d.courseId == course.id)
                                  .toList();
                              return CourseFolderCard(
                                course: course,
                                files: courseDocs,
                                onOpen: () => _openFolder(course),
                                onUploadFile: () =>
                                    _navigateToUpload(context, course),
                                onEditCourse: () =>
                                    _showEditCourseDialog(context, course),
                                onDeleteCourse: () =>
                                    _showDeleteCourseDialog(context, course),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildFolderDetailView(
    BuildContext context, {
    required CourseModel course,
    required List<DocumentModel> allDocs,
    required bool isDark,
  }) {
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final courseDocs = allDocs.where((d) => d.courseId == course.id).toList();

    final filteredDocs = courseDocs.where((doc) {
      final matchesCategory = _selectedCategory == null ||
          CourseFileTypeResolver.resolveCategory(doc) == _selectedCategory;
      final matchesSearch = _searchQuery.trim().isEmpty ||
          doc.title.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    final allWeakSpots = ref.watch(weakSpotsProvider);
    final courseWeakSpots =
        allWeakSpots.where((s) => s.courseId == course.id).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: "Back to all folders",
          onPressed: _closeFolder,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "${course.code} · ${course.title}",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              "${course.semester} · ${courseDocs.length} ${courseDocs.length == 1 ? 'file' : 'files'}",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.psychology_outlined),
            tooltip: "Use this folder as AI Tutor context",
            onPressed: () {
              ref.read(selectedCourseProvider.notifier).state = course;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("AI Tutor context set to ${course.code}")),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: () => _navigateToUpload(context, course),
              icon: const Icon(Icons.upload_file_outlined, size: 16),
              label: const Text("Add File"),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search + Category Filter Strip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: "Search files in ${course.code}...",
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    _buildCategoryChip(
                      label: "All (${courseDocs.length})",
                      isSelected: _selectedCategory == null,
                      onTap: () => setState(() => _selectedCategory = null),
                      isDark: isDark,
                      accent: accent,
                    ),
                    ...CourseFileCategory.values.map((category) {
                      final count = courseDocs
                          .where((d) =>
                              CourseFileTypeResolver.resolveCategory(d) ==
                              category)
                          .length;
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildCategoryChip(
                          label: "${category.filterLabel} ($count)",
                          icon: CourseFileTypeResolver.iconForCategory(category),
                          isSelected: _selectedCategory == category,
                          onTap: () => setState(() {
                            _selectedCategory =
                                _selectedCategory == category ? null : category;
                          }),
                          isDark: isDark,
                          accent: accent,
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              if (courseWeakSpots.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: WeakSpotRadarCard(
                    spots: courseWeakSpots,
                    title: "${course.code} Weak-Spot Radar",
                    maxItems: 3,
                    onDrillInTutor: (spot) => ref
                        .read(weakSpotsProvider.notifier)
                        .drillWeakSpotInTutor(spot),
                    onRecoveryQuiz: (spot) => ref
                        .read(weakSpotsProvider.notifier)
                        .launchRecoveryQuiz(spot),
                    onOpenSchedule: () {
                      ref.read(studyToolsTabProvider.notifier).state = 2;
                      ref.read(activeMainTabProvider.notifier).state = 3;
                    },
                  ),
                ),
              Expanded(
                child: filteredDocs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.note_add_outlined,
                                size: 48,
                                color: isDark
                                    ? AppTheme.darkTextTertiary
                                    : AppTheme.lightTextTertiary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                courseDocs.isEmpty
                                    ? "This folder has no files yet"
                                    : "No matching files in this category",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppTheme.darkTextPrimary
                                      : AppTheme.lightTextPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "Upload PDFs, Word docs, slides, images, markdown notes, or other files.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppTheme.darkTextSecondary
                                      : AppTheme.lightTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () =>
                                    _navigateToUpload(context, course),
                                icon: const Icon(Icons.upload_file_outlined,
                                    size: 18),
                                label: const Text("Upload Study File"),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                        itemCount: filteredDocs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final doc = filteredDocs[index];
                          return CourseFileTile(
                            document: doc,
                            onPreview: () => FilePreviewModal.show(context, doc),
                            onEdit: () => _showEditDocumentDialog(context, doc),
                            onDelete: () =>
                                _showDeleteDocumentDialog(context, doc),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    required Color accent,
  }) {
    return Material(
      color: isSelected
          ? accent.withValues(alpha: 0.12)
          : (isDark ? AppTheme.darkCard : AppTheme.lightSurface),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? accent.withValues(alpha: 0.45)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.08)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? accent
                      : (isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? accent
                      : (isDark
                          ? AppTheme.darkTextPrimary
                          : AppTheme.lightTextPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToUpload(BuildContext context, CourseModel course) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocumentUploadScreen(selectedCourse: course),
      ),
    );
  }

  void _showAddCourseDialog(BuildContext context) {
    final titleController = TextEditingController();
    final codeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Create Course Folder"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: "Course Title (e.g. Computer Networks)",
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(
                labelText: "Course Code (e.g. CSE-3107)",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.trim().isNotEmpty &&
                  codeController.text.trim().isNotEmpty) {
                ref.read(coursesProvider.notifier).addCourse(
                      title: titleController.text.trim(),
                      code: codeController.text.trim(),
                      colorHex: '#4F46E5',
                    );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Course folder created")),
                );
              }
            },
            child: const Text("Create"),
          ),
        ],
      ),
    );
  }

  void _showEditCourseDialog(BuildContext context, CourseModel course) {
    final titleController = TextEditingController(text: course.title);
    final codeController = TextEditingController(text: course.code);
    final masteryController =
        TextEditingController(text: course.masteryScore.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Course Folder"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: "Course Title"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(labelText: "Course Code"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: masteryController,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: "Mastery Level (0 - 100%)"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.trim().isNotEmpty &&
                  codeController.text.trim().isNotEmpty) {
                final mastery =
                    (int.tryParse(masteryController.text.trim()) ??
                            course.masteryScore)
                        .clamp(0, 100);
                final updated = course.copyWith(
                  title: titleController.text.trim(),
                  code: codeController.text.trim(),
                  masteryScore: mastery,
                );
                ref.read(coursesProvider.notifier).updateCourse(updated);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Course folder updated")),
                );
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showEditDocumentDialog(BuildContext context, DocumentModel doc) {
    final titleController = TextEditingController(text: doc.title);
    final pagesController =
        TextEditingController(text: doc.pageCount.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit File Details"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: "File Name"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pagesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Page Count"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.trim().isNotEmpty) {
                final pages =
                    int.tryParse(pagesController.text.trim()) ?? doc.pageCount;
                ref.read(documentsProvider.notifier).updateDocument(
                      id: doc.id,
                      title: titleController.text.trim(),
                      pageCount: pages,
                    );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("File details updated")),
                );
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _showDeleteCourseDialog(BuildContext context, CourseModel course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete ${course.code}?"),
        content: const Text(
          "Are you sure you want to delete this course folder? Associated files will be unlinked.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentRose),
            onPressed: () {
              ref.read(coursesProvider.notifier).deleteCourse(course.id);
              if (_openedCourseId == course.id) {
                _closeFolder();
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Deleted ${course.title}")),
              );
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDeleteDocumentDialog(BuildContext context, DocumentModel doc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete File?"),
        content: Text(
          "Remove \"${doc.title}\" from this course folder and Cloudflare R2?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentRose),
            onPressed: () {
              ref.read(documentsProvider.notifier).deleteDocument(doc.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Deleted ${doc.title}")),
              );
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
