/*
@Author - yehenSamarasinghe
@Date - 2026/08/27
*/
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/course_provider.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../services/providers/profile_provider.dart';
import '../../../../themes/utils.dart';
import '../../../curriculum/model/next_step_model.dart';
import '../../../profile/model/module_result_item_model.dart';

/// Quiz tab:
///  - Continue learning: what to do next (GET /me/next-steps)
///  - My results: the latest module quiz results (GET /me/module-results),
///    with a link to the full Past Results screen.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(nextStepsProvider);
    ref.invalidate(moduleResultsProvider);
    try {
      await Future.wait([
        ref.read(nextStepsProvider.future),
        ref.read(moduleResultsProvider.future),
      ]);
    } catch (_) {
      // Each section shows its own error with a retry button.
    }
  }

  /// Opens what a next-step card points to.
  Future<void> _openStep(
    BuildContext context,
    WidgetRef ref,
    NextStepModel step,
  ) async {
    final module = step.targetModule;
        // The certification step opens the exam details (eligibility, rules,
    // attempts) for that course.
    if (step.type == NextStepType.certification &&
        step.courseSlug.isNotEmpty) {
      context.push(AppRoutes.certificationIntro, extra: step.courseSlug);
      return;
    }

    // continue_module and revise open the lesson of that module.
    if (module != null && step.courseSlug.isNotEmpty) {
      final ModuleArgs args = (slug: step.courseSlug, moduleIndex: module);
      context.push(AppRoutes.curriculumLesson, extra: args);
      return;
    }

    // Everything else (certification, next level, start course...) opens the
    // course, where the learner continues from the curriculum screen.
    try {
      final courses = await ref.read(courseListProvider.future);
      final matches = courses.where((c) => c.slug == step.courseSlug).toList();

      if (!context.mounted) return;
      if (matches.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This course is not available.')),
        );
        return;
      }
      context.push(AppRoutes.courseContents, extra: matches.first);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(curriculumErrorMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stepsAsync = ref.watch(nextStepsProvider);
    final resultsAsync = ref.watch(moduleResultsProvider);

    return Scaffold(
      backgroundColor: canvasBase,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: glossOutline)),
            ),
            child: Text(
              'Quiz',
              style: TextStyle(
                color: onSurfaceColor,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  const _SectionTitle('Continue learning'),
                  const SizedBox(height: 12),
                  ..._continueSection(context, ref, stepsAsync),
                  const SizedBox(height: 28),
                  const _SectionTitle('My results'),
                  const SizedBox(height: 12),
                  ..._resultsSection(context, ref, resultsAsync),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _continueSection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<NextStepsModel> async,
  ) {
    return async.when(
      loading: () => [const _Loading()],
      error: (error, stackTrace) => [
        _InlineError(
          message: curriculumErrorMessage(
            error,
            fallback: 'Could not load your next steps.',
          ),
          onRetry: () => ref.invalidate(nextStepsProvider),
        ),
      ],
      data: (data) {
        if (data.items.isEmpty) {
          return [
            const _EmptyCard(
              'Nothing to continue yet. Open a course from the Hub to start '
              'learning.',
            ),
          ];
        }

        return [
          ...data.items.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _NextStepCard(
                step: step,
                onTap: step.isInformational
                    ? null
                    : () => _openStep(context, ref, step),
              ),
            ),
          ),
          // The operational disclaimer comes from the API and stays visible.
          if (data.reminder.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 15, color: mutedTextColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data.reminder,
                      style: TextStyle(
                        color: mutedTextColor,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ];
      },
    );
  }

  List<Widget> _resultsSection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<ModuleResultItemModel>> async,
  ) {
    return async.when(
      loading: () => [const _Loading()],
      error: (error, stackTrace) => [
        _InlineError(
          message: 'Could not load your results.',
          onRetry: () => ref.invalidate(moduleResultsProvider),
        ),
      ],
      data: (items) {
        if (items.isEmpty) {
          return [const _EmptyCard('No module quizzes taken yet.')];
        }

        return [
          ...items.take(3).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ResultCard(item: item),
                ),
              ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.push(AppRoutes.resultsHistory),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: glossOutline),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kCardRadius),
                ),
              ),
              child: Text(
                'View all results',
                style: TextStyle(color: onSurfaceColor),
              ),
            ),
          ),
        ];
      },
    );
  }
}

class _NextStepCard extends StatelessWidget {
  final NextStepModel step;
  final VoidCallback? onTap;

  const _NextStepCard({required this.step, required this.onTap});

  IconData get _icon {
    switch (step.type) {
      case NextStepType.continueModule:
        return Icons.play_circle_outline;
      case NextStepType.revise:
        return Icons.refresh;
      case NextStepType.certification:
        return Icons.workspace_premium_outlined;
      case NextStepType.nextLevel:
        return Icons.trending_up;
      case NextStepType.nextLevelComingSoon:
        return Icons.hourglass_empty;
      case NextStepType.pathwayComplete:
        return Icons.emoji_events_outlined;
      case NextStepType.startCourse:
        return Icons.rocket_launch_outlined;
      default:
        return Icons.arrow_forward;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(kCardRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surfaceCards,
          borderRadius: BorderRadius.circular(kCardRadius),
          border: Border.all(color: glossOutline),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: actionHighlight.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, color: actionHighlight, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      height: 1.3,
                    ),
                  ),
                  if (step.courseName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      step.courseName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: mutedTextColor, fontSize: 12),
                    ),
                  ],
                  if (step.competencyArea != null &&
                      step.competencyArea!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      step.competencyArea!,
                      style: TextStyle(color: actionHighlight, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right, color: mutedTextColor),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final ModuleResultItemModel item;

  const _ResultCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final accent = item.passed ? successColor : errorColor;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              item.bestScoreLabel,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.moduleName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.course} · ${item.attemptsLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: mutedTextColor, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            item.passed ? 'Passed' : 'Not passed yet',
            style: TextStyle(color: accent, fontSize: 11),
          ),
        ],
      ),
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
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String text;

  const _EmptyCard(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: Text(
        text,
        style: TextStyle(color: mutedTextColor, fontSize: 13, height: 1.4),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: errorColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: TextStyle(color: errorColor, fontSize: 13)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: glossOutline),
            ),
            child: Text('Try again', style: TextStyle(color: onSurfaceColor)),
          ),
        ],
      ),
    );
  }
}