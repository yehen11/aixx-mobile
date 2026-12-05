import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../services/providers/competency_provider.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/competency_profile_model.dart';

/// The learner's competency profile: per course, where they are strong and
/// where they need more learning, instead of only a score.
///
/// No route extra. Data: competencyProfileProvider (GET me/competency-profile).
///
/// Colours follow the server's own lists, not a fixed list of status names:
/// an area named in `strengths` is green, one named in `development_areas`
/// is red, anything else is neutral. The status text is shown as sent.
class CompetencyProfileScreen extends ConsumerWidget {
  const CompetencyProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(competencyProfileProvider);

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: onSurfaceColor),
                    onPressed: () => context.pop(),
                  ),
                  Text(
                    'My competency profile',
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: profileAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback:
                        'Could not load your competency profile. Please try again.',
                  ),
                  onRetry: () => ref.invalidate(competencyProfileProvider),
                ),
                data: (profiles) => RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(competencyProfileProvider);
                    await ref.read(competencyProfileProvider.future);
                  },
                  child: profiles.isEmpty
                      ? const _EmptyView()
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                          children: [
                            for (final profile in profiles)
                              _CourseProfile(profile: profile),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "not_assessed" -> "Not assessed". Formatting only, no fixed list of names.
String _statusLabel(String status) {
  final text = status.replaceAll('_', ' ').trim();
  if (text.isEmpty) return '';
  return text[0].toUpperCase() + text.substring(1);
}

class _CourseProfile extends StatelessWidget {
  final CourseCompetencyProfile profile;

  const _CourseProfile({required this.profile});

  @override
  Widget build(BuildContext context) {
    final overall = profile.overallScore;

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            profile.courseName,
            style: TextStyle(
              color: onSurfaceColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceCards,
              borderRadius: BorderRadius.circular(kCardRadius),
              border: Border.all(color: glossOutline),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: actionHighlight.withValues(alpha: 0.1),
                    border: Border.all(
                      color: actionHighlight.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      overall == null ? '-' : '${overall.round()}%',
                      style: TextStyle(
                        color: actionHighlight,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Overall score',
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${profile.assessedAreas} of ${profile.totalAreas} '
                        'areas assessed',
                        style: TextStyle(color: mutedTextColor, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (profile.strengths.isNotEmpty) ...[
            const SizedBox(height: 16),
            _ChipGroup(
              title: 'Strengths',
              labels: profile.strengths,
              color: successColor,
            ),
          ],
          if (profile.developmentAreas.isNotEmpty) ...[
            const SizedBox(height: 16),
            _ChipGroup(
              title: 'Needs more learning',
              labels: profile.developmentAreas,
              color: errorColor,
            ),
          ],
          if (profile.areas.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'All areas',
              style: TextStyle(
                color: onSurfaceColor,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            for (final area in profile.areas)
              _AreaRow(
                area: area,
                color: profile.strengths.contains(area.area)
                    ? successColor
                    : profile.developmentAreas.contains(area.area)
                        ? errorColor
                        : mutedTextColor,
              ),
          ],
        ],
      ),
    );
  }
}

class _ChipGroup extends StatelessWidget {
  final String title;
  final List<String> labels;
  final Color color;

  const _ChipGroup({
    required this.title,
    required this.labels,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: onSurfaceColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final label in labels)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Text(
                  label,
                  style: TextStyle(color: color, fontSize: 12),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AreaRow extends StatelessWidget {
  final CompetencyArea area;
  final Color color;

  const _AreaRow({required this.area, required this.color});

  @override
  Widget build(BuildContext context) {
    final score = area.score;
    final fraction = score == null ? 0.0 : (score / 100).clamp(0.0, 1.0);
    final status = _statusLabel(area.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surfaceCards,
          borderRadius: BorderRadius.circular(kCardRadius),
          border: Border.all(color: glossOutline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    area.area,
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  score == null ? 'Not assessed' : '${score.round()}%',
                  style: TextStyle(
                    color: score == null ? mutedTextColor : color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (area.description != null && area.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                area.description!,
                style: TextStyle(
                  color: mutedTextColor,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: canvasBase,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            if (status.isNotEmpty || area.evidenceCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                [
                  if (status.isNotEmpty) status,
                  if (area.evidenceCount > 0)
                    'Based on ${area.evidenceCount} '
                        '${area.evidenceCount == 1 ? 'answer' : 'answers'}',
                ].join(' · '),
                style: TextStyle(color: mutedTextColor, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Nothing assessed yet. Scrollable so pull-to-refresh still works.
class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(Icons.insights_outlined, size: 48, color: mutedTextColor),
        const SizedBox(height: 16),
        Text(
          'Nothing assessed yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: onSurfaceColor,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pass a module quiz and your strengths and the areas that need more '
          'learning will appear here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: mutedTextColor, fontSize: 14, height: 1.4),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: errorColor, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: actionHighlight,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}