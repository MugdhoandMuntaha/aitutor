import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../models/weak_spot_model.dart';

/// Shared closed-loop Weak-Spot Radar widget displaying concept-level mastery,
/// weak topics needing attention, and direct remediation triggers (AI Tutor / Recovery Quiz).
class WeakSpotRadarCard extends StatelessWidget {
  final List<WeakSpotModel> spots;
  final String title;
  final String? subtitle;
  final int maxItems;
  final ValueChanged<WeakSpotModel> onDrillInTutor;
  final ValueChanged<WeakSpotModel> onRecoveryQuiz;
  final VoidCallback? onOpenSchedule;

  const WeakSpotRadarCard({
    super.key,
    required this.spots,
    this.title = 'Weak-Spot Radar',
    this.subtitle,
    this.maxItems = 5,
    required this.onDrillInTutor,
    required this.onRecoveryQuiz,
    this.onOpenSchedule,
  });

  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryLight : AppTheme.primaryIndigo;
    final secondaryText =
        isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary;
    final hairline = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    final sorted = [...spots]
      ..sort((a, b) {
        final pctCompare = a.masteryPercent.compareTo(b.masteryPercent);
        if (pctCompare != 0) return pctCompare;
        return b.lastTestedAt.compareTo(a.lastTestedAt);
      });

    final visible = sorted.take(maxItems).toList();
    final weakCount = sorted.where((s) => s.needsReview).length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: (weakCount > 0
                          ? AppTheme.accentRose
                          : AppTheme.accentEmerald)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  weakCount > 0
                      ? Icons.track_changes_rounded
                      : Icons.verified_rounded,
                  size: 18,
                  color: weakCount > 0
                      ? AppTheme.accentRose
                      : AppTheme.accentEmerald,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                      ),
                    ),
                    Text(
                      subtitle ??
                          (weakCount > 0
                              ? "$weakCount ${weakCount == 1 ? 'topic needs' : 'topics need'} review · synced to Study Plan"
                              : "All tracked concepts above 70% mastery"),
                      style: TextStyle(fontSize: 12, color: secondaryText),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (onOpenSchedule != null && weakCount > 0)
                TextButton(
                  onPressed: onOpenSchedule,
                  child: const Text("Schedule"),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ...visible.map((spot) {
            final pct = spot.masteryPercent;
            final statusColor = pct < 50
                ? AppTheme.accentRose
                : (pct < 70 ? AppTheme.accentAmber : AppTheme.accentEmerald);
            final statusLabel = pct < 70 ? "Needs review" : "On track";

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.03)
                    : AppTheme.lightInputFill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: spot.needsReview
                      ? statusColor.withValues(alpha: 0.30)
                      : hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          spot.topic,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppTheme.darkTextPrimary
                                : AppTheme.lightTextPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "$pct% · $statusLabel",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct / 100.0,
                      minHeight: 5,
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.08),
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "${spot.courseCode ?? 'Course'} · ${spot.correctCount}/${spot.attempts} correct"
                    "${spot.documentTitles.isNotEmpty ? ' · ${spot.documentTitles.first}' : ''}",
                    style: TextStyle(fontSize: 11.5, color: secondaryText),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => onDrillInTutor(spot),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accent,
                          side: BorderSide(color: accent.withValues(alpha: 0.45)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 34),
                        ),
                        icon: const Icon(Icons.psychology_outlined, size: 15),
                        label: const Text(
                          "Drill in Tutor",
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => onRecoveryQuiz(spot),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 34),
                        ),
                        icon: const Icon(Icons.quiz_outlined, size: 15),
                        label: const Text(
                          "Recovery Quiz",
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
