import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/lesson_model.dart';
import '../../model/module_steps_model.dart';

/// Module summary (the 'review' step). The summary points and objectives come
/// from the lesson response, so there is no extra API call.
/// Completes the 'review' step.
class SummaryScreen extends ConsumerStatefulWidget {
  final ModuleArgs args;

  const SummaryScreen({super.key, required this.args});

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  bool _completing = false;

  ModuleArgs get _args => widget.args;

  Future<void> _complete() async {
    setState(() => _completing = true);
    try {
      await ref
          .read(lessonProvider(_args).notifier)
          .completeStep(ModuleStep.review);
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
                    fallback: 'Could not load the summary.',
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
    final stepDone = lesson.steps?.isCompleted(ModuleStep.review) ?? false;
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
              const SizedBox(height: 20),
              if (lesson.summary.isEmpty && lesson.objectives.isEmpty)
                Text('No summary for this module.',
                    style: TextStyle(color: mutedTextColor)),
              if (lesson.summary.isNotEmpty)
                _BulletCard(
                  title: 'Summary',
                  icon: Icons.summarize_outlined,
                  items: lesson.summary,
                ),
              if (lesson.summary.isNotEmpty && lesson.objectives.isNotEmpty)
                const SizedBox(height: 14),
              if (lesson.objectives.isNotEmpty)
                _BulletCard(
                  title: 'Learning objectives',
                  icon: Icons.flag_outlined,
                  items: lesson.objectives,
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
                        stepDone ? 'Review completed' : 'Complete review',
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

class _BulletCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;

  const _BulletCard({
    required this.title,
    required this.icon,
    required this.items,
  });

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: actionHighlight),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: onSurfaceColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: actionHighlight,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
            'Module review',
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