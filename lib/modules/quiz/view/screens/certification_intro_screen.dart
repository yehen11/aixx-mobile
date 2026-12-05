import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/certification_provider.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/certification_model.dart';

/// Intro of the structured certification exam.
///
/// Route extra: the course slug (String).
///
/// Loads the blueprint and checks `eligibility` BEFORE the learner can start:
/// the Start button is enabled only when `can_start` is true, and when it is
/// not, the reason is shown (modules not complete, already certified, or no
/// attempts left). The exam itself starts on the exam screen.
class CertificationIntroScreen extends ConsumerWidget {
  final String slug;

  const CertificationIntroScreen({super.key, required this.slug});

  Future<void> _openExam(BuildContext context, WidgetRef ref) async {
    await context.push(AppRoutes.certificationExam, extra: slug);

    // The learner may have started or left an attempt: refresh eligibility.
    if (context.mounted) {
      ref.invalidate(certificationBlueprintProvider(slug));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blueprintAsync = ref.watch(certificationBlueprintProvider(slug));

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
                    'Certification exam',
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
              child: blueprintAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback:
                        'Could not load the exam details. Please try again.',
                  ),
                  onRetry: () =>
                      ref.invalidate(certificationBlueprintProvider(slug)),
                ),
                data: (blueprint) => _buildContent(context, ref, blueprint),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    CertificationBlueprint blueprint,
  ) {
    final eligibility = blueprint.eligibility;
    final blockedMessage = certificationBlockedMessage(eligibility);
    final canStart = blockedMessage == null && eligibility.canStart;
    final isResume = eligibility.inProgressAttemptId != null;

    final allowed = eligibility.attemptsAllowed ?? blueprint.maxAttempts;
    final used = eligibility.attemptsUsed;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(certificationBlueprintProvider(slug));
              await ref.read(certificationBlueprintProvider(slug).future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              children: [
                Text(
                  blueprint.courseName,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 16),
                if (blockedMessage != null) ...[
                  _StatusBanner(
                    message: blockedMessage,
                    isPositive: eligibility.alreadyCertified,
                  ),
                  const SizedBox(height: 16),
                ],
                _FactsCard(
                  facts: [
                    ('Questions', '${blueprint.totalQuestions}'),
                    ('Pass mark', '${blueprint.passMark}%'),
                    (
                      'Modules passed',
                      '${eligibility.modulesCompleted} of '
                          '${eligibility.modulesTotal}',
                    ),
                    if (allowed != null)
                      (
                        'Attempts',
                        used == null
                            ? '$allowed allowed'
                            : '$used of $allowed used',
                      ),
                  ],
                ),
                if (blueprint.rules.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SectionTitle('Rules'),
                  const SizedBox(height: 8),
                  ...blueprint.rules.map(
                    (rule) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6, right: 10),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: mutedTextColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              rule,
                              style: TextStyle(
                                color: mutedTextColor,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (blueprint.topics.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SectionTitle('What the exam covers'),
                  const SizedBox(height: 8),
                  ...blueprint.topics.map(
                    (topic) => _TopicRow(topic: topic),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canStart ? () => _openExam(context, ref) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: actionHighlight,
                foregroundColor: Colors.white,
                disabledBackgroundColor: surfaceCards,
                disabledForegroundColor: mutedTextColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kCardRadius),
                ),
              ),
              child: Text(
                isResume ? 'Resume exam' : 'Start exam',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: onSurfaceColor,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

/// Why the exam is blocked (or that the learner is already certified).
class _StatusBanner extends StatelessWidget {
  final String message;
  final bool isPositive;

  const _StatusBanner({required this.message, required this.isPositive});

  @override
  Widget build(BuildContext context) {
    final color = isPositive ? successColor : errorColor;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isPositive ? Icons.verified : Icons.lock_outline,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: onSurfaceColor, fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactsCard extends StatelessWidget {
  final List<(String, String)> facts;

  const _FactsCard({required this.facts});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: Column(
        children: [
          for (final fact in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      fact.$1,
                      style: TextStyle(color: mutedTextColor, fontSize: 14),
                    ),
                  ),
                  Text(
                    fact.$2,
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  final CertificationTopic topic;

  const _TopicRow({required this.topic});

  @override
  Widget build(BuildContext context) {
    final range = topic.min == topic.max
        ? '${topic.max} questions'
        : '${topic.min}–${topic.max} questions';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surfaceCards,
          borderRadius: BorderRadius.circular(kCardRadius),
          border: Border.all(color: glossOutline),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                topic.competencyArea ?? topic.topic,
                style: TextStyle(
                  color: onSurfaceColor,
                  fontSize: 14,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              range,
              style: TextStyle(color: mutedTextColor, fontSize: 12),
            ),
          ],
        ),
      ),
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