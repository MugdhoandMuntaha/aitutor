import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/models/course_model.dart';
import '../../../shared/models/document_model.dart';
import '../../../shared/models/quiz_model.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/weak_spot_radar_card.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _currentIndex = 0;
  int _score = 0;
  int? _selectedOptionIndex;
  bool _submitted = false;
  final List<({QuizQuestion question, bool isCorrect})> _sessionResults = [];

  String? _selectedCourseId;
  bool _initializedCourse = false;
  final Set<String> _selectedDocumentIds = <String>{};
  int _questionCount = 5;
  final TextEditingController _topicFocusController = TextEditingController();
  bool _showScopePanel = true;

  @override
  void dispose() {
    _topicFocusController.dispose();
    super.dispose();
  }

  void _triggerGeneration({
    required String? courseId,
    required List<DocumentModel> scopedDocs,
  }) {
    final chosenDocIds = _selectedDocumentIds
        .where((id) => scopedDocs.any((d) => d.id == id))
        .toList();

    ref.read(quizProvider.notifier).generateQuiz(
          courseId: courseId,
          documentIds: chosenDocIds.isNotEmpty ? chosenDocIds : null,
          customTopic: _topicFocusController.text.trim(),
          questionCount: _questionCount,
        );
    setState(() {
      _currentIndex = 0;
      _score = 0;
      _selectedOptionIndex = null;
      _submitted = false;
      _showScopePanel = false;
      _sessionResults.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final questions = ref.watch(quizProvider);
    final isGenerating = ref.watch(isQuizGeneratingProvider);
    final globalSelectedCourse = ref.watch(selectedCourseProvider);
    final courses = ref.watch(coursesProvider);
    final documents = ref.watch(documentsProvider);

    if (!_initializedCourse) {
      _initializedCourse = true;
      _selectedCourseId = globalSelectedCourse?.id;
    }

    final activeCourseId = (_selectedCourseId != null &&
            courses.any((c) => c.id == _selectedCourseId))
        ? _selectedCourseId
        : null;

    final scopedDocuments = activeCourseId == null
        ? documents
        : documents.where((d) => d.courseId == activeCourseId).toList();

    final validSelectedDocIds = _selectedDocumentIds
        .where((id) => scopedDocuments.any((d) => d.id == id))
        .toSet();

    final CourseModel? activeCourse = activeCourseId == null
        ? null
        : courses.firstWhere((c) => c.id == activeCourseId);

    final scopeSummary = validSelectedDocIds.isNotEmpty
        ? "${activeCourse?.code ?? 'All courses'} · ${validSelectedDocIds.length} selected ${validSelectedDocIds.length == 1 ? 'note' : 'notes'}"
        : (activeCourse != null
            ? "${activeCourse.code} · All ${scopedDocuments.length} notes"
            : "All courses · ${scopedDocuments.length} notes");

    if (_currentIndex >= questions.length && questions.isNotEmpty) {
      _currentIndex = questions.length - 1;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quiz Setup Banner
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: hairline),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Quiz Assessment",
                            style: TextStyle(
                              color: isDark
                                  ? AppTheme.darkTextPrimary
                                  : AppTheme.lightTextPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            scopeSummary,
                            style: TextStyle(
                              color: isDark
                                  ? AppTheme.darkTextSecondary
                                  : AppTheme.lightTextSecondary,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            _showScopePanel
                                ? Icons.tune_rounded
                                : Icons.tune_outlined,
                            size: 20,
                            color: _showScopePanel
                                ? accent
                                : (isDark
                                    ? AppTheme.darkTextSecondary
                                    : AppTheme.lightTextSecondary),
                          ),
                          tooltip: _showScopePanel
                              ? "Hide quiz options"
                              : "Select courses & notes",
                          onPressed: () => setState(
                            () => _showScopePanel = !_showScopePanel,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.add_comment_outlined,
                            size: 20,
                            color: isDark
                                ? AppTheme.darkTextSecondary
                                : AppTheme.lightTextSecondary,
                          ),
                          tooltip: "Add Custom Question",
                          onPressed: () => _showAddQuestionDialog(),
                        ),
                        if (questions.isNotEmpty)
                          IconButton(
                            icon: Icon(
                              Icons.restart_alt,
                              size: 20,
                              color: isDark
                                  ? AppTheme.darkTextSecondary
                                  : AppTheme.lightTextSecondary,
                            ),
                            tooltip: "Reset Quiz Session",
                            onPressed: () {
                              ref.read(quizProvider.notifier).resetQuiz();
                              setState(() {
                                _currentIndex = 0;
                                _score = 0;
                                _selectedOptionIndex = null;
                                _submitted = false;
                                _showScopePanel = true;
                                _sessionResults.clear();
                              });
                            },
                          ),
                        const SizedBox(width: 4),
                        FilledButton(
                          onPressed: isGenerating
                              ? null
                              : () => _triggerGeneration(
                                    courseId: activeCourseId,
                                    scopedDocs: scopedDocuments,
                                  ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryIndigo,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          child: const Text("Generate Quiz"),
                        ),
                      ],
                    ),
                  ],
                ),

                if (_showScopePanel) ...[
                  const SizedBox(height: 12),
                  Divider(height: 1, color: hairline),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 280),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [

                  // Course Folder + Question Count Row
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 500;
                      final courseDropdown = DropdownButtonFormField<String?>(
                        initialValue: activeCourseId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Course Scope",
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text("All Courses"),
                          ),
                          ...courses.map(
                            (c) => DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(
                                "${c.code} — ${c.title}",
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: isGenerating
                            ? null
                            : (val) {
                                setState(() {
                                  _selectedCourseId = val;
                                  _selectedDocumentIds.clear();
                                });
                              },
                      );

                      final countDropdown = DropdownButtonFormField<int>(
                        initialValue: _questionCount,
                        decoration: const InputDecoration(
                          labelText: "Questions",
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 5, child: Text("5 Questions")),
                          DropdownMenuItem(value: 10, child: Text("10 Questions")),
                          DropdownMenuItem(value: 15, child: Text("15 Questions")),
                        ],
                        onChanged: isGenerating
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _questionCount = val);
                                }
                              },
                      );

                      if (narrow) {
                        return Column(
                          children: [
                            courseDropdown,
                            const SizedBox(height: 10),
                            countDropdown,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(flex: 3, child: courseDropdown),
                          const SizedBox(width: 10),
                          Expanded(flex: 2, child: countDropdown),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 10),
                  TextField(
                    controller: _topicFocusController,
                    enabled: !isGenerating,
                    decoration: const InputDecoration(
                      labelText: "Optional Topic Focus",
                      hintText: "Leave blank to cover all selected notes",
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Specific Notes & Files (${scopedDocuments.length})",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      ),
                      if (scopedDocuments.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _selectedDocumentIds
                                    ..clear()
                                    ..addAll(scopedDocuments.map((d) => d.id));
                                });
                              },
                              child: const Text("Select All"),
                            ),
                            if (validSelectedDocIds.isNotEmpty)
                              TextButton(
                                onPressed: () {
                                  setState(() => _selectedDocumentIds.clear());
                                },
                                child: const Text("Clear"),
                              ),
                          ],
                        ),
                    ],
                  ),
                  if (scopedDocuments.isEmpty)
                    Text(
                      "No notes in this course yet. Upload files or enter an optional topic above.",
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppTheme.darkTextTertiary
                            : AppTheme.lightTextTertiary,
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 110),
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: scopedDocuments.map((doc) {
                            final isPicked =
                                validSelectedDocIds.contains(doc.id);
                            return FilterChip(
                              label: Text(
                                doc.title,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                              selected: isPicked,
                              selectedColor: accent.withValues(alpha: 0.16),
                              checkmarkColor: accent,
                              onSelected: isGenerating
                                  ? null
                                  : (selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedDocumentIds.add(doc.id);
                                        } else {
                                          _selectedDocumentIds.remove(doc.id);
                                        }
                                      });
                                    },
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (isGenerating)
            const Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(30.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: AppTheme.accentAmber),
                      SizedBox(height: 12),
                      Text(
                        "Generating AI Questions from Selected Notes...",
                        style: TextStyle(color: AppTheme.accentAmber),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (questions.isEmpty)
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    const Icon(Icons.quiz_outlined, size: 56, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text(
                      "Choose a course or specific notes above, then generate a quiz.",
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _triggerGeneration(
                            courseId: activeCourseId,
                            scopedDocs: scopedDocuments,
                          ),
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text("Generate AI Quiz"),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () => _showAddQuestionDialog(),
                          icon: const Icon(Icons.add),
                          label: const Text("Add Question"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Builder(
                      builder: (context) {
                        final allSpots = ref.watch(weakSpotsProvider);
                        final visibleSpots = activeCourseId == null
                            ? allSpots
                            : allSpots
                                .where((s) => s.courseId == activeCourseId)
                                .toList();
                        return WeakSpotRadarCard(
                          spots: visibleSpots,
                          title: activeCourse != null
                              ? "${activeCourse.code} Weak-Spot Radar"
                              : "Weak-Spot Radar",
                          maxItems: 4,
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
                        );
                      },
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question Progress Indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Question ${_currentIndex + 1} of ${questions.length}", style: const TextStyle(fontWeight: FontWeight.bold)),
                        Row(
                          children: [
                            Text("Score: $_score", style: const TextStyle(color: AppTheme.accentEmerald, fontWeight: FontWeight.bold)),
                            const SizedBox(width: 10),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                              tooltip: "Delete Question",
                              onPressed: () {
                                final curId = questions[_currentIndex].id;
                                ref.read(quizProvider.notifier).deleteQuestion(curId);
                                setState(() {
                                  if (_currentIndex > 0) _currentIndex--;
                                  _selectedOptionIndex = null;
                                  _submitted = false;
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (_currentIndex + 1) / questions.length,
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        color: AppTheme.accentAmber,
                        minHeight: 6,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Current Question Glass Card
                    GlassContainer(
                      borderRadius: 20,
                      blur: 16,
                      opacity: 0.15,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            questions[_currentIndex].question,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),

                          // Options
                          ...List.generate(
                            questions[_currentIndex].options.length,
                            (index) => Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                color: _getOptionColor(index, questions[_currentIndex].correctIndex),
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: _submitted ? null : () {
                                    setState(() {
                                      _selectedOptionIndex = index;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: _selectedOptionIndex == index ? AppTheme.accentAmber : Theme.of(context).dividerColor,
                                      ),
                                    ),
                                    child: Text(questions[_currentIndex].options[index], style: const TextStyle(fontSize: 14)),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          if (_submitted) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Explanation:", style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentCyan)),
                                  const SizedBox(height: 4),
                                  Text(questions[_currentIndex].explanation, style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // Action Button
            Padding(
              padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _selectedOptionIndex == null
                      ? null
                      : () {
                          if (!_submitted) {
                            final q = questions[_currentIndex];
                            final isCorrect =
                                _selectedOptionIndex == q.correctIndex;
                            _sessionResults.add((
                              question: q,
                              isCorrect: isCorrect,
                            ));
                            setState(() {
                              _submitted = true;
                              if (isCorrect) {
                                _score++;
                              }
                            });
                          } else {
                            if (_currentIndex < questions.length - 1) {
                              setState(() {
                                _currentIndex++;
                                _selectedOptionIndex = null;
                                _submitted = false;
                              });
                            } else {
                              _showResultsDialog();
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentAmber,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    _submitted ? (_currentIndex < questions.length - 1 ? "Next Question" : "Finish Quiz") : "Submit Answer",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getOptionColor(int optionIndex, int correctIndex) {
    if (!_submitted) {
      return _selectedOptionIndex == optionIndex ? AppTheme.primaryIndigo.withValues(alpha: 0.3) : Theme.of(context).cardColor;
    }
    if (optionIndex == correctIndex) {
      return AppTheme.accentEmerald.withValues(alpha: 0.3);
    }
    if (_selectedOptionIndex == optionIndex) {
      return AppTheme.accentRose.withValues(alpha: 0.3);
    }
    return Theme.of(context).cardColor;
  }

  void _showAddQuestionDialog() {
    final qCtrl = TextEditingController();
    final opt1Ctrl = TextEditingController();
    final opt2Ctrl = TextEditingController();
    final opt3Ctrl = TextEditingController();
    final opt4Ctrl = TextEditingController();
    final expCtrl = TextEditingController();
    int correctIndex = 0;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text("Add Custom Quiz Question"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: qCtrl,
                  decoration: const InputDecoration(labelText: "Question Prompt"),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: opt1Ctrl,
                  decoration: const InputDecoration(labelText: "Option 1"),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: opt2Ctrl,
                  decoration: const InputDecoration(labelText: "Option 2"),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: opt3Ctrl,
                  decoration: const InputDecoration(labelText: "Option 3"),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: opt4Ctrl,
                  decoration: const InputDecoration(labelText: "Option 4"),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: correctIndex,
                  decoration: const InputDecoration(labelText: "Correct Option Index"),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text("Option 1 is Correct")),
                    DropdownMenuItem(value: 1, child: Text("Option 2 is Correct")),
                    DropdownMenuItem(value: 2, child: Text("Option 3 is Correct")),
                    DropdownMenuItem(value: 3, child: Text("Option 4 is Correct")),
                  ],
                  onChanged: (val) {
                    if (val != null) setStateDialog(() => correctIndex = val);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(labelText: "Explanation"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (qCtrl.text.isNotEmpty && opt1Ctrl.text.isNotEmpty && opt2Ctrl.text.isNotEmpty) {
                  final newQ = QuizQuestion(
                    id: const Uuid().v4(),
                    question: qCtrl.text.trim(),
                    options: [
                      opt1Ctrl.text.trim(),
                      opt2Ctrl.text.trim(),
                      opt3Ctrl.text.trim().isNotEmpty ? opt3Ctrl.text.trim() : "None",
                      opt4Ctrl.text.trim().isNotEmpty ? opt4Ctrl.text.trim() : "All of the above",
                    ],
                    correctIndex: correctIndex,
                    explanation: expCtrl.text.trim().isNotEmpty ? expCtrl.text.trim() : "Correct answer verified.",
                    topic: "Custom Quiz",
                  );
                  ref.read(quizProvider.notifier).addQuestion(newQ);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Custom question added!")),
                  );
                }
              },
              child: const Text("Add Question"),
            ),
          ],
        ),
      ),
    );
  }

  void _showResultsDialog() {
    final questions = ref.read(quizProvider);
    final totalQ = questions.isEmpty ? 1 : questions.length;
    final masteryPct = ((_score / totalQ) * 100).round();

    final courses = ref.read(coursesProvider);
    final documents = ref.read(documentsProvider);
    final targetCourseId = _selectedCourseId ??
        ref.read(selectedCourseProvider)?.id ??
        (courses.isNotEmpty ? courses.first.id : null);
    final targetCourse = targetCourseId != null
        ? courses.where((c) => c.id == targetCourseId).firstOrNull
        : null;

    if (targetCourseId != null) {
      ref
          .read(coursesProvider.notifier)
          .updateMasteryScore(targetCourseId, masteryPct);
    }

    final scopedDocIds = _selectedDocumentIds.isNotEmpty
        ? _selectedDocumentIds.toList()
        : documents
            .where((d) => targetCourseId == null || d.courseId == targetCourseId)
            .map((d) => d.id)
            .toList();
    final scopedDocTitles = documents
        .where((d) => scopedDocIds.contains(d.id))
        .map((d) => d.title)
        .toList();

    final touchedSpots = ref.read(weakSpotsProvider.notifier).recordQuizAttempt(
          courseId: targetCourseId,
          courseCode: targetCourse?.code,
          documentIds: scopedDocIds,
          documentTitles: scopedDocTitles,
          results: _sessionResults,
        );
    final weakTopics = touchedSpots.where((s) => s.needsReview).toList();
    final primaryWeakSpot = weakTopics.isNotEmpty ? weakTopics.first : null;

    // Increment study time for quiz completion
    ref.read(userProfileProvider.notifier).incrementStudyTime(5);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text("Quiz Completed"),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Final Score: $_score / ${questions.length} ($masteryPct%)",
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  weakTopics.isEmpty
                      ? "All tested concepts are above 70% mastery."
                      : "${weakTopics.length} weak ${weakTopics.length == 1 ? 'topic' : 'topics'} detected and added to your Study Plan.",
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                if (touchedSpots.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    "Concept Mastery Breakdown",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  ...touchedSpots.map(
                    (spot) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              spot.topic,
                              style: const TextStyle(fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${spot.masteryPercent}%",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: spot.needsReview
                                  ? AppTheme.accentRose
                                  : AppTheme.accentEmerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (primaryWeakSpot != null)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogCtx);
                ref
                    .read(weakSpotsProvider.notifier)
                    .drillWeakSpotInTutor(primaryWeakSpot);
              },
              icon: const Icon(Icons.psychology_outlined, size: 18),
              label: const Text("Drill in Tutor"),
            ),
          if (primaryWeakSpot != null)
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.pop(dialogCtx);
                _sessionResults.clear();
                setState(() {
                  _currentIndex = 0;
                  _score = 0;
                  _selectedOptionIndex = null;
                  _submitted = false;
                });
                ref
                    .read(weakSpotsProvider.notifier)
                    .launchRecoveryQuiz(primaryWeakSpot);
              },
              icon: const Icon(Icons.quiz_outlined, size: 18),
              label: const Text("Recovery Quiz"),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _sessionResults.clear();
              setState(() {
                _currentIndex = 0;
                _score = 0;
                _selectedOptionIndex = null;
                _submitted = false;
              });
            },
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }
}
