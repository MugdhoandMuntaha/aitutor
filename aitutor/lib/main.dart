import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/env_config.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/app_providers.dart';

import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/courses/presentation/courses_screen.dart';
import 'features/ai_tutor/presentation/ai_tutor_screen.dart';
import 'features/quiz/presentation/quiz_screen.dart';
import 'features/flashcards/presentation/flashcards_screen.dart';
import 'features/study_plan/presentation/study_plan_screen.dart';
import 'features/profile/presentation/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EnvConfig.init();
  await SupabaseService.init();

  runApp(
    const ProviderScope(
      child: AIStudyCompanionApp(),
    ),
  );
}

class AIStudyCompanionApp extends ConsumerWidget {
  const AIStudyCompanionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'AI Study Companion',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      darkTheme: AppTheme.darkTheme,
      theme: AppTheme.lightTheme,
      home: const MainNavigationScaffold(),
    );
  }
}

class MainNavigationScaffold extends ConsumerWidget {
  const MainNavigationScaffold({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentIndex = ref.watch(activeMainTabProvider);

    final List<Widget> screens = [
      DashboardScreen(
        onNavigateTab: (index) =>
            ref.read(activeMainTabProvider.notifier).state = index,
      ),
      const CoursesScreen(),
      const AITutorScreen(),
      const QuizAndFlashcardsTabScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.lightBackground,
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),

      // Clean, Grounded Academic Navigation Bar with Hairline Top Border
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkSurface : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.08),
              width: 1.0,
            ),
          ),
        ),
        child: SafeArea(
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            height: 64,
            indicatorColor: (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo).withValues(alpha: 0.12),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: currentIndex,
            onDestinationSelected: (index) =>
                ref.read(activeMainTabProvider.notifier).state = index,
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                selectedIcon: Icon(Icons.dashboard_rounded, color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.folder_outlined, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                selectedIcon: Icon(Icons.folder_rounded, color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo),
                label: 'Courses',
              ),
              NavigationDestination(
                icon: Icon(Icons.school_outlined, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                selectedIcon: Icon(Icons.school_rounded, color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo),
                label: 'AI Tutor',
              ),
              NavigationDestination(
                icon: Icon(Icons.quiz_outlined, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                selectedIcon: Icon(Icons.quiz_rounded, color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo),
                label: 'Quizzes',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                selectedIcon: Icon(Icons.person_rounded, color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QuizAndFlashcardsTabScreen extends ConsumerStatefulWidget {
  const QuizAndFlashcardsTabScreen({super.key});

  @override
  ConsumerState<QuizAndFlashcardsTabScreen> createState() =>
      _QuizAndFlashcardsTabScreenState();
}

class _QuizAndFlashcardsTabScreenState
    extends ConsumerState<QuizAndFlashcardsTabScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: ref.read(studyToolsTabProvider),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        ref.read(studyToolsTabProvider.notifier).state = _tabController.index;
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(studyToolsTabProvider, (_, next) {
      if (_tabController.index != next && next >= 0 && next < 3) {
        _tabController.animateTo(next);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text("Study Tools"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.quiz), text: "Quizzes"),
            Tab(icon: Icon(Icons.style), text: "Flashcards"),
            Tab(icon: Icon(Icons.calendar_month), text: "Schedule"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          QuizScreen(),
          FlashcardsScreen(),
          StudyPlanScreen(),
        ],
      ),
    );
  }
}
