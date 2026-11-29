import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/lesson_model.dart';
import '../../model/module_steps_model.dart';

/// Scenarios of one module. They come from the lesson response, so there is
/// no extra API call. image_url can be null: a placeholder is shown.
/// Completes the 'scenario' step.
class ScenariosScreen extends ConsumerStatefulWidget {
  final ModuleArgs args;

  const ScenariosScreen({super.key, required this.args});

  @override
  ConsumerState<ScenariosScreen> createState() => _ScenariosScreenState();
}

class _ScenariosScreenState extends ConsumerState<ScenariosScreen> {
  bool _completing = false;

  ModuleArgs get _args => widget.args;

  Future<void> _complete() async {
    setState(() => _completing = true);
    try {
      await ref
          .read(lessonProvider(_args).notifier)
          .completeStep(ModuleStep.scenario);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _completing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(curriculumErrorMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lessonAsync = ref.watch(lessonProvider(_args));

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: () => context.pop()),
            Expanded(
              child: lessonAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback: 'Could not load the scenarios.',
                  ),
                  onRetry: () => ref.invalidate(lessonProvider(_args)),
                ),
                data: (lesson) => _buildContent(lesson),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(LessonModel lesson) {
    final stepDone = lesson.steps?.isCompleted(ModuleStep.scenario) ?? false;
    final canComplete = lesson.steps != null && !stepDone && !_completing;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            children: [
              Text(
                lesson.title,
                style: TextStyle(
                  color: onSurfaceColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Study each scenario and think about how the ideas from this '
                'module apply.',
                style: TextStyle(
                  color: mutedTextColor,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              if (lesson.scenarios.isEmpty)
                Text('No scenarios for this module.',
                    style: TextStyle(color: mutedTextColor)),
              ...lesson.scenarios.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _ScenarioCard(scenario: s),
                ),
              ),
            ],
          ),
        ),
        if (lesson.steps != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: canComplete ? _complete : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: actionHighlight,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor:
                      actionHighlight.withValues(alpha: 0.3),
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kCardRadius),
                  ),
                ),
                child: _completing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        stepDone ? 'Scenarios completed' : 'Complete scenarios',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  final LessonScenarioModel scenario;

  const _ScenarioCard({required this.scenario});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: scenario.hasImage
                ? Image.network(
                    scenario.imageUrl!,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const _ImagePlaceholder(loading: true);
                    },
                    errorBuilder: (context, error, stackTrace) =>
                        const _ImagePlaceholder(),
                  )
                : const _ImagePlaceholder(),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scenario.title,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  scenario.description,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontSize: 14,
                    height: 1.55,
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

/// Shown when the scenario has no image, while it loads, or if it fails.
class _ImagePlaceholder extends StatelessWidget {
  final bool loading;

  const _ImagePlaceholder({this.loading = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white.withValues(alpha: 0.04),
      alignment: Alignment.center,
      child: loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: mutedTextColor,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.image_outlined, size: 32, color: mutedTextColor),
                const SizedBox(height: 6),
                Text(
                  'Image not available',
                  style: TextStyle(color: mutedTextColor, fontSize: 11),
                ),
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onBack;

  const _Header({required this.onBack});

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
            'Scenarios',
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