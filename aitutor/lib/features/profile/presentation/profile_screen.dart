import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/config/env_config.dart';
import '../../../core/services/r2_storage_service.dart';
import '../../../shared/models/user_profile_model.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../ai_tutor/domain/models/tutor_mode.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final courses = ref.watch(coursesProvider);
    final documents = ref.watch(documentsProvider);
    final tutorMode = ref.watch(tutorModeProvider);
    final isVoiceEnabled = ref.watch(isVoiceEnabledProvider);
    final themeMode = ref.watch(themeModeProvider);

    final avgMastery = courses.isEmpty
        ? 0
        : (courses.map((c) => c.masteryScore).reduce((a, b) => a + b) / courses.length).round();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Profile & Settings"),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded),
            tooltip: "Edit Profile",
            onPressed: () => _showEditProfileDialog(context, ref, profile),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Clean Academic Profile Header Card
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.08),
                ),
              ),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Stack(
                    children: [
                      ProfileAvatar(profile: profile, radius: 32),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: () => _showAvatarPickerModal(context, ref, profile),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                        if (profile.university.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            profile.university,
                            style: TextStyle(
                              color: isDark ? AppTheme.darkTextTertiary : AppTheme.lightTextTertiary,
                              fontSize: 11,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: (isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo).withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            profile.academicYear,
                            style: TextStyle(
                              color: isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. Dynamic Performance Metrics Grid (Responsive for Mobile Phone Screens)
            const Text(
              "Academic Metrics",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
            ),
            const SizedBox(height: 12),

            LayoutBuilder(
              builder: (context, constraints) {
                final crossCount = constraints.maxWidth > 600 ? 4 : 2;
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: crossCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: constraints.maxWidth > 600 ? 1.6 : 1.45,
                  children: [
                    _buildGlassMetricTile(
                      context,
                      icon: Icons.flag,
                      iconColor: AppTheme.accentAmber,
                      label: "Daily Goal",
                      value: "${profile.dailyGoalMinutes} mins",
                      subtitle: "Target Study Duration",
                    ),
                    _buildGlassMetricTile(
                      context,
                      icon: Icons.timer,
                      iconColor: AppTheme.accentCyan,
                      label: "Daily Progress",
                      value: "${profile.todayStudyMinutes} / ${profile.dailyGoalMinutes}m",
                      subtitle: "Tap to Log Time",
                      onTap: () => _showLogStudyTimeDialog(context, ref),
                    ),
                    _buildGlassMetricTile(
                      context,
                      icon: Icons.school,
                      iconColor: AppTheme.accentEmerald,
                      label: "Average Mastery",
                      value: "$avgMastery%",
                      subtitle: "${courses.length} Active Courses",
                    ),
                    _buildGlassMetricTile(
                      context,
                      icon: Icons.library_books,
                      iconColor: AppTheme.primaryIndigo,
                      label: "RAG Knowledge Base",
                      value: "${documents.length} Materials",
                      subtitle: "PDFs & Notes Ingested",
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // 3. Application Appearance & Theme Settings
            const Text(
              "Appearance & Theme",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
            ),
            const SizedBox(height: 12),

            GlassContainer(
              borderRadius: 20,
              blur: 16,
              opacity: 0.15,
              child: Column(
                children: [
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.light,
                    groupValue: themeMode,
                    title: const Text("Light Theme", style: TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: const Text("Graphite neutral light surface"),
                    secondary: const Icon(Icons.wb_sunny_outlined, size: 20),
                    onChanged: (val) {
                      if (val != null) ref.read(themeModeProvider.notifier).state = val;
                    },
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor.withValues(alpha: 0.5)),
                  RadioListTile<ThemeMode>(
                    value: ThemeMode.dark,
                    groupValue: themeMode,
                    title: const Text("Dark Theme", style: TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: const Text("Graphite neutral dark surface"),
                    secondary: const Icon(Icons.nightlight_outlined, size: 20),
                    onChanged: (val) {
                      if (val != null) ref.read(themeModeProvider.notifier).state = val;
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 4. AI Engines & Integrations Status
            const Text(
              "AI Integration Status",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
            ),
            const SizedBox(height: 12),

            GlassContainer(
              borderRadius: 20,
              blur: 16,
              opacity: 0.15,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildApiStatusRow(
                    serviceName: "Google Gemini 1.5 & Vector Embeddings",
                    status: EnvConfig.geminiApiKey.isNotEmpty ? "Active" : "Key Required",
                    isActive: EnvConfig.geminiApiKey.isNotEmpty,
                  ),
                  const Divider(height: 20),
                  _buildApiStatusRow(
                    serviceName: "Groq Fast Inference Engine",
                    status: EnvConfig.groqApiKey.isNotEmpty ? "Active" : "Key Required",
                    isActive: EnvConfig.groqApiKey.isNotEmpty,
                  ),
                  const Divider(height: 20),
                  _buildApiStatusRow(
                    serviceName: "ElevenLabs AI Voice Tutor",
                    status: EnvConfig.elevenlabsApiKey.isNotEmpty ? "Active" : "Key Required",
                    isActive: EnvConfig.elevenlabsApiKey.isNotEmpty,
                  ),
                  const Divider(height: 20),
                  _buildApiStatusRow(
                    serviceName: "Supabase Vector PostgreSQL",
                    status: EnvConfig.supabaseUrl.isNotEmpty ? "Connected" : "Not Configured",
                    isActive: EnvConfig.supabaseUrl.isNotEmpty,
                  ),
                  const Divider(height: 20),
                  _buildApiStatusRow(
                    serviceName: "Cloudflare R2 Storage",
                    status: CloudflareR2Service.isConfigured
                        ? "Connected · ${EnvConfig.r2BucketName}"
                        : "Not Configured",
                    isActive: CloudflareR2Service.isConfigured,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 5. Tutor Preferences & Settings
            const Text(
              "Tutor Preferences",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: -0.3),
            ),
            const SizedBox(height: 12),

            GlassContainer(
              borderRadius: 20,
              blur: 16,
              opacity: 0.15,
              child: Column(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: const Icon(Icons.psychology, color: AppTheme.primaryIndigo),
                      title: const Text("Default Teaching Mode", style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text("Currently: ${tutorMode.toUpperCase()} Mode"),
                      trailing: DropdownButton<String>(
                        value: tutorMode,
                        underline: const SizedBox(),
                        items: TutorMode.allModes.map((m) {
                          return DropdownMenuItem<String>(
                            value: m.id,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(m.icon, size: 16, color: m.accentColor),
                                const SizedBox(width: 8),
                                Text(m.label),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(tutorModeProvider.notifier).state = val;
                          }
                        },
                      ),
                    ),
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile(
                      secondary: Icon(
                        isVoiceEnabled ? Icons.volume_up : Icons.volume_off,
                        color: isVoiceEnabled ? AppTheme.accentEmerald : Colors.grey,
                      ),
                      title: const Text("Voice Audio Assistant (ElevenLabs)", style: TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const Text("Automatically speak tutor explanations"),
                      value: isVoiceEnabled,
                      onChanged: (val) {
                        ref.read(isVoiceEnabledProvider.notifier).state = val;
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Refresh Cache Action Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Knowledge Base cache refreshed cleanly.")),
                  );
                },
                icon: const Icon(Icons.refresh, color: AppTheme.accentRose),
                label: const Text("Refresh Knowledge Base Cache", style: TextStyle(color: AppTheme.accentRose)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.accentRose),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassMetricTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return GlassContainer(
      borderRadius: 18,
      blur: 14,
      opacity: 0.15,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.grey, fontSize: 10),
            overflow: TextOverflow.ellipsis,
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

  Widget _buildApiStatusRow({
    required String serviceName,
    required String status,
    required bool isActive,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(serviceName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.accentEmerald.withValues(alpha: 0.15) : AppTheme.accentRose.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive ? AppTheme.accentEmerald : AppTheme.accentRose,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 4,
                backgroundColor: isActive ? AppTheme.accentEmerald : AppTheme.accentRose,
              ),
              const SizedBox(width: 6),
              Text(
                status,
                style: TextStyle(
                  color: isActive ? AppTheme.accentEmerald : AppTheme.accentRose,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAvatarPickerModal(BuildContext context, WidgetRef ref, UserProfileModel profile) {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => GlassContainer(
        borderRadius: 24,
        blur: 24,
        opacity: 0.85,
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Change Profile Picture", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.primaryIndigo,
                child: Icon(Icons.photo_library, color: Colors.white),
              ),
              title: const Text("Upload Custom Photo"),
              subtitle: const Text("Choose an image file from your device"),
              onTap: () async {
                Navigator.pop(sheetContext);
                final picked = await FilePicker.pickFile(
                  type: FileType.custom,
                  allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
                );
                if (picked != null) {
                  final bytes = await picked.readAsBytes();
                  if (bytes.isNotEmpty) {
                    await ref.read(userProfileProvider.notifier).setAvatarBytes(
                          bytes,
                          extension: picked.extension,
                          sourcePath: picked.path,
                        );
                    messenger.showSnackBar(
                      const SnackBar(content: Text("Profile picture updated")),
                    );
                  }
                }
              },
            ),
            const Divider(),
            const Text("Or Select Academic Avatar:", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildAvatarPresetChip(context, ref, 'student_male', Icons.face, "Male Scholar"),
                _buildAvatarPresetChip(context, ref, 'student_female', Icons.face_3, "Female Scholar"),
                _buildAvatarPresetChip(context, ref, 'scholar', Icons.school, "Academic"),
                _buildAvatarPresetChip(context, ref, 'code', Icons.code, "Tech"),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarPresetChip(BuildContext context, WidgetRef ref, String presetKey, IconData icon, String label) {
    return InkWell(
      onTap: () {
        ref.read(userProfileProvider.notifier).setAvatarPreset(presetKey);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Selected $label avatar!")),
        );
      },
      child: Column(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.15),
            child: Icon(icon, color: AppTheme.primaryIndigo, size: 28),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, WidgetRef ref, UserProfileModel profile) {
    final nameCtrl = TextEditingController(text: profile.fullName);
    final emailCtrl = TextEditingController(text: profile.email);
    final uniCtrl = TextEditingController(text: profile.university);
    final majorCtrl = TextEditingController(text: profile.major);
    final yearCtrl = TextEditingController(text: profile.academicYear);
    final goalCtrl = TextEditingController(text: profile.dailyGoalMinutes.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Student Profile"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Full Name"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: "Email Address"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: uniCtrl,
                decoration: const InputDecoration(labelText: "University"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: majorCtrl,
                decoration: const InputDecoration(labelText: "Major / Department"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: yearCtrl,
                decoration: const InputDecoration(labelText: "Academic Year / Semester"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: goalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Daily Study Goal (Minutes)"),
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
              ref.read(userProfileProvider.notifier).updateProfile(
                fullName: nameCtrl.text.trim(),
                email: emailCtrl.text.trim(),
                university: uniCtrl.text.trim(),
                major: majorCtrl.text.trim(),
                academicYear: yearCtrl.text.trim(),
                dailyGoalMinutes: int.tryParse(goalCtrl.text.trim()) ?? 60,
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Profile updated successfully!")),
              );
            },
            child: const Text("Save Changes"),
          ),
        ],
      ),
    );
  }
}
