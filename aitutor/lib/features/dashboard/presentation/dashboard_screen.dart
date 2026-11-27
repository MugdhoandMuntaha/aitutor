import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../../shared/widgets/weak_spot_radar_card.dart';

class DashboardScreen extends ConsumerWidget {
  final Function(int) onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final courses = ref.watch(coursesProvider);
    final documents = ref.watch(documentsProvider);
    final weakSpots = ref.watch(weakSpotsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final avgMastery = courses.isEmpty
        ? 0
        : (courses.map((c) => c.masteryScore).reduce((a, b) => a + b) / courses.length).round();

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Calm, Quiet Academic Header
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Student Info Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        InkWell(
                          onTap: () => onNavigateTab(4),
                          borderRadius: BorderRadius.circular(20),
                          child: ProfileAvatar(profile: profile, radius: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                profile.fullName.isNotEmpty ? profile.fullName : "Student",
                                style: TextStyle(
                                  color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                profile.major.isNotEmpty ? profile.major : "Academic Workspace",
                                style: TextStyle(
                                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Three Balanced Stat Cards (4px scale, tabular figures)
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            context,
                            label: "Mastery",
                            value: "$avgMastery%",
                            onTap: () => onNavigateTab(1),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            label: "Study Time",
                            value: "${profile.todayStudyMinutes}m",
                            onTap: () => _showLogStudyTimeDialog(context, ref),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            label: "Courses",
                            value: "${courses.length}",
                            onTap: () => onNavigateTab(1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Main Body Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section Header: Quick Actions
                  Text(
                    "Quick Actions",
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Responsive Glassmorphic Action Cards Grid
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossCount = constraints.maxWidth > 600 ? 4 : 2;
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: crossCount,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: constraints.maxWidth > 600 ? 1.5 : 1.35,
                        children: [
                          _buildSolidActionCard(
                            context,
                            title: "AI Tutor Chat",
                            subtitle: "Ask RAG Grounded Qs",
                            icon: Icons.psychology,
                            color: const Color(0xFF9395D3),
                            onTap: () => onNavigateTab(2),
                          ),
                          _buildSolidActionCard(
                            context,
                            title: "Upload Materials",
                            subtitle: "PDFs, Slides & Notes",
                            icon: Icons.upload_file,
                            color: const Color(0xFF76B09D),
                            onTap: () => onNavigateTab(1),
                          ),
                          _buildSolidActionCard(
                            context,
                            title: "AI Quiz Generator",
                            subtitle: "Test Knowledge",
                            icon: Icons.quiz,
                            color: const Color(0xFFD9B28F),
                            onTap: () => onNavigateTab(3),
                          ),
                          _buildSolidActionCard(
                            context,
                            title: "Study Schedule",
                            subtitle: "Adaptive Exam Planner",
                            icon: Icons.calendar_today,
                            color: const Color(0xFFDF8CB1),
                            onTap: () {
                              ref.read(studyToolsTabProvider.notifier).state = 2;
                              onNavigateTab(3);
                            },
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // Weak Topics Alert Card (Glassmorphic)
                  GlassContainer(
                    borderRadius: 20,
                    blur: 16,
                    opacity: 0.15,
                    borderColor: avgMastery < 70
                        ? AppTheme.accentRose.withValues(alpha: 0.4)
                        : AppTheme.accentEmerald.withValues(alpha: 0.4),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (avgMastery < 70 ? AppTheme.accentRose : AppTheme.accentEmerald).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            avgMastery < 70 ? Icons.warning_amber_rounded : Icons.workspace_premium,
                            color: avgMastery < 70 ? AppTheme.accentRose : AppTheme.accentEmerald,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                avgMastery < 70 ? "Weak Topics Recommendation" : "Mastery Progress",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: avgMastery < 70 ? AppTheme.accentRose : AppTheme.accentEmerald,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                avgMastery < 70
                                    ? "Average mastery is $avgMastery%. Take a 5-min revision quiz to improve weak topics."
                                    : "Great progress! Overall course mastery is $avgMastery%. Keep it up!",
                                style: TextStyle(
                                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black87,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => onNavigateTab(3),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: avgMastery < 70 ? AppTheme.accentRose : AppTheme.accentEmerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(avgMastery < 70 ? "Revise" : "Quiz", style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (weakSpots.isNotEmpty) ...[
                    WeakSpotRadarCard(
                      spots: weakSpots,
                      maxItems: 3,
                      onDrillInTutor: (spot) => ref
                          .read(weakSpotsProvider.notifier)
                          .drillWeakSpotInTutor(spot),
                      onRecoveryQuiz: (spot) => ref
                          .read(weakSpotsProvider.notifier)
                          .launchRecoveryQuiz(spot),
                      onOpenSchedule: () {
                        ref.read(studyToolsTabProvider.notifier).state = 2;
                        onNavigateTab(3);
                      },
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Course Knowledge Bases Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Course Knowledge Bases",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
                      ),
                      TextButton(
                        onPressed: () => onNavigateTab(1),
                        child: const Text("View All"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Courses Glass Horizontal ListView
                  if (courses.isEmpty)
                    GlassContainer(
                      padding: const EdgeInsets.all(20),
                      width: double.infinity,
                      child: const Center(
                        child: Text("No courses added yet. Tap 'View All' to create a course!"),
                      ),
                    )
                  else
                    SizedBox(
                      height: 140,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: courses.length,
                        itemBuilder: (context, index) {
                          final course = courses[index];
                          return _buildGlassCourseCard(context, ref, course);
                        },
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Recent Uploaded Documents Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Recent Course Materials",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
                      ),
                      TextButton(
                        onPressed: () => onNavigateTab(1),
                        child: const Text("Upload"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (documents.isEmpty)
                    GlassContainer(
                      padding: const EdgeInsets.all(20),
                      width: double.infinity,
                      child: const Center(
                        child: Text("No materials uploaded yet. Tap 'Upload' to add PDF slides or notes!"),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: documents.length,
                      itemBuilder: (context, index) {
                        final doc = documents[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassContainer(
                            borderRadius: 16,
                            blur: 12,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            onTap: () => onNavigateTab(2), // Jump to AI Tutor
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        doc.title,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "${doc.pageCount} Pages • ${doc.chunkCount} Chunks Indexed",
                                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                                  onPressed: () {
                                    ref.read(documentsProvider.notifier).deleteDocument(doc.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text("Removed ${doc.title}")),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSolidActionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
      borderRadius: BorderRadius.circular(12),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
                  size: 18,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      letterSpacing: -0.1,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassCourseCard(BuildContext context, WidgetRef ref, dynamic course) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.08),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  course.code,
                  style: TextStyle(
                    color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                "${course.masteryScore}%",
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                ),
              ),
            ],
          ),
          Text(
            course.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary,
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: course.masteryScore / 100.0,
              backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
              color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
              minHeight: 3,
            ),
          ),
        ],
      ),
    );
  }

  void _showLogStudyTimeDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(text: "15");
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Log Active Study Time ⏱️"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Add active study duration in minutes:"),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Minutes (e.g. 15, 30, 60)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ActionChip(label: const Text("+15m"), onPressed: () => controller.text = "15"),
                ActionChip(label: const Text("+30m"), onPressed: () => controller.text = "30"),
                ActionChip(label: const Text("+60m"), onPressed: () => controller.text = "60"),
              ],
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
              final mins = int.tryParse(controller.text.trim()) ?? 0;
              if (mins > 0) {
                ref.read(userProfileProvider.notifier).incrementStudyTime(mins);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Logged +$mins mins to today's study progress!")),
                );
              }
            },
            child: const Text("Log Time"),
          ),
        ],
      ),
    );
  }
}
