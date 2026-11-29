import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../../quiz/view/screens/quiz_session_screen.dart' show QuizSessionArgs;
import '../../model/lesson_model.dart';
import '../../model/module_steps_model.dart';

/// Lesson hub for one structured module (GET .../modules/{i}/lesson):
/// objectives, lesson cards, key terms and the study journey
/// Learn > Knowledge check > Scenario > Review > Module quiz.
///
/// next_step only GUIDES the order: the backend does not block pages, so every
/// step stays tappable. The 'learn' step is completed here; check, scenario
/// and review are completed on their own screens; 'assess' completes itself
/// when the module quiz is passed.
class LessonScreen extends ConsumerStatefulWidget {
  final ModuleArgs args;

  const LessonScreen({super.key, required this.args});

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  bool _busy = false;

  ModuleArgs get _args => widget.args;

  Future<void> _completeLearn() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(lessonProvider(_args).notifier)
          .completeStep(ModuleStep.learn);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(curriculumErrorMessage(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openStep(String step, LessonModel lesson) {
    switch (step) {
      case ModuleStep.check:
        context.push(AppRoutes.curriculumKnowledgeChecks, extra: _args);
        break;
      case ModuleStep.scenario:
        context.push(AppRoutes.curriculumScenarios, extra: _args);
        break;
      case ModuleStep.review:
        context.push(AppRoutes.curriculumSummary, extra: _args);
        break;
      case ModuleStep.assess:
        // The existing module quiz. It completes the 'assess' step on the
        // server when the learner passes.
        context.push(
          AppRoutes.quizSession,
          extra: QuizSessionArgs(
            courseSlug: _args.slug,
            moduleIndex: _args.moduleIndex,
            moduleTitle: lesson.title,
          ),
        );
        break;
      default:
        break;
    }
  }

  void _openModule(int moduleIndex) {
    final ModuleArgs next = (slug: _args.slug, moduleIndex: moduleIndex);
    context.pushReplacement(AppRoutes.curriculumLesson, extra: next);
  }

  @override
  Widget build(BuildContext context) {
    final lessonAsync = ref.watch(lessonProvider(_args));

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: 'Module ${_args.moduleIndex}',
              onBack: () => context.pop(),
            ),
            Expanded(
              child: lessonAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback: 'Could not load the lesson. Please try again.',
                  ),
                  onRetry: () => ref.invalidate(lessonProvider(_args)),
                ),
                data: (lesson) => _buildLesson(lesson),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLesson(LessonModel lesson) {
    final steps = lesson.steps;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lesson.title,
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w700,
              fontSize: 22,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (lesson.competencyArea.isNotEmpty)
                _Chip(icon: Icons.track_changes, label: lesson.competencyArea),
              if (lesson.studyTime.isNotEmpty)
                _Chip(icon: Icons.schedule, label: lesson.studyTime),
            ],
          ),

          if (steps != null) ...[
            const SizedBox(height: 20),
            _Journey(
              steps: steps,
              onOpen: (step) => _openStep(step, lesson),
            ),
          ],

          if (lesson.objectives.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle('Learning objectives'),
            const SizedBox(height: 10),
            ...lesson.objectives.map(
              (o) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(Icons.flag_outlined,
                          size: 15, color: actionHighlight),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        o,
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (lesson.cards.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionTitle('Lesson'),
            const SizedBox(height: 12),
            ...lesson.cards.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _LessonCard(card: c),
              ),
            ),
          ],

          if (lesson.terminology.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SectionTitle('Key terms'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  lesson.terminology.map((t) => _Chip(label: t)).toList(),
            ),
          ],

          if (steps != null && !steps.isCompleted(ModuleStep.learn)) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _busy ? null : _completeLearn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: actionHighlight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      actionHighlight.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kCardRadius),
                  ),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'I have finished reading',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
          ],

          // The operational boundary stays visible. The text comes from the API.
          if (lesson.operationalBoundary.isNotEmpty) ...[
            const SizedBox(height: 24),
            _BoundaryNote(text: lesson.operationalBoundary),
          ],

          if (lesson.previousModule != null || lesson.nextModule != null) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                if (lesson.previousModule != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openModule(lesson.previousModule!),
                      icon: Icon(Icons.chevron_left, color: onSurfaceColor),
                      label: Text(
                        'Module ${lesson.previousModule}',
                        style: TextStyle(color: onSurfaceColor),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: glossOutline),
                      ),
                    ),
                  ),
                if (lesson.previousModule != null && lesson.nextModule != null)
                  const SizedBox(width: 12),
                if (lesson.nextModule != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _openModule(lesson.nextModule!),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: glossOutline),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Module ${lesson.nextModule}',
                            style: TextStyle(color: onSurfaceColor),
                          ),
                          Icon(Icons.chevron_right, color: onSurfaceColor),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The study journey. The step in next_step is highlighted.
class _Journey extends StatelessWidget {
  final ModuleStepsModel steps;
  final void Function(String step) onOpen;

  const _Journey({required this.steps, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            steps.moduleCompleted ? 'Module completed' : 'Your study journey',
            style: TextStyle(
              color: steps.moduleCompleted ? successColor : onSurfaceColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          ...ModuleStep.order.map((step) {
            final done = steps.isCompleted(step);
            final isNext = steps.nextStep == step;
            // 'learn' is completed with the button under the lesson text.
            final tappable = step != ModuleStep.learn;

            return InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: tappable ? () => onOpen(step) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      done
                          ? Icons.check_circle
                          : (isNext
                              ? Icons.play_circle_fill
                              : Icons.radio_button_unchecked),
                      size: 20,
                      color: done
                          ? successColor
                          : (isNext ? actionHighlight : mutedTextColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ModuleStep.label(step),
                        style: TextStyle(
                          color: isNext ? onSurfaceColor : mutedTextColor,
                          fontWeight:
                              isNext ? FontWeight.w600 : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (isNext)
                      Text(
                        'Next',
                        style: TextStyle(color: actionHighlight, fontSize: 11),
                      ),
                    if (tappable)
                      Icon(Icons.chevron_right,
                          size: 18, color: mutedTextColor),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final LessonCardModel card;

  const _LessonCard({required this.card});

  @override
  Widget build(BuildContext context) {
    final warning = card.isWarning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warning ? errorColor.withValues(alpha: 0.06) : surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(
          color: warning ? errorColor.withValues(alpha: 0.35) : glossOutline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (warning) ...[
                Icon(Icons.warning_amber_rounded, size: 18, color: errorColor),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  card.heading,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            card.body,
            style: TextStyle(color: onSurfaceColor, fontSize: 14, height: 1.55),
          ),
        ],
      ),
    );
  }
}

class _BoundaryNote extends StatelessWidget {
  final String text;

  const _BoundaryNote({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 15, color: mutedTextColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: mutedTextColor, fontSize: 11, height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _Header({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: canvasBase.withValues(alpha: 0.8),
        border: Border(bottom: BorderSide(color: glossOutline)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                shape: BoxShape.circle,
                border: Border.all(color: glossOutline),
              ),
              child: Icon(Icons.arrow_back, size: 20, color: onSurfaceColor),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            title,
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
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

class _Chip extends StatelessWidget {
  final IconData? icon;
  final String label;

  const _Chip({this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: glossOutline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: mutedTextColor),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: onSurfaceColor, fontSize: 11),
            ),
          ),
        ],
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
              style: TextStyle(color: errorColor),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: glossOutline),
              ),
              child: Text('Try again', style: TextStyle(color: onSurfaceColor)),
            ),
          ],
        ),
      ),
    );
  }
}