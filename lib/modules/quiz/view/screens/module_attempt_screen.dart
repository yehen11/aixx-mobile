import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../services/providers/module_quiz_attempt_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/module_quiz_attempt_model.dart';

/// Module quiz for structured courses (attempt-based).
///
/// Route extra: ModuleArgs (course slug + module index).
/// Opening the screen starts an attempt, or resumes the open one. The learner
/// answers every question and submits; the graded attempt is passed to the
/// results screen (ModuleQuizAttemptResponse as the route extra).
class ModuleAttemptScreen extends ConsumerStatefulWidget {
  final ModuleArgs args;

  const ModuleAttemptScreen({super.key, required this.args});

  @override
  ConsumerState<ModuleAttemptScreen> createState() =>
      _ModuleAttemptScreenState();
}

class _ModuleAttemptScreenState extends ConsumerState<ModuleAttemptScreen> {
  int _currentIndex = 0;

  // questionId -> selected option letter ("A", "B", "C", "D")
  final Map<int, String> _selected = {};

  bool _submitting = false;

  void _selectOption(int questionId, String optionKey) {
    setState(() {
      _selected[questionId] = optionKey;
    });
  }

  Future<void> _submit(List<ModuleQuizAttemptQuestion> questions) async {
    setState(() {
      _submitting = true;
    });

    try {
      final answers = <int, String>{
        for (final q in questions) q.questionId: _selected[q.questionId]!,
      };

      final graded = await ref
          .read(moduleQuizAttemptProvider(widget.args).notifier)
          .submit(answers);

      if (!mounted) return;

      context.pushReplacement(AppRoutes.moduleAttemptResults, extra: graded);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(curriculumErrorMessage(
            e,
            fallback: 'Could not submit your answers. Please try again.',
          )),
          backgroundColor: errorColor,
        ),
      );

      setState(() {
        _submitting = false;
      });
    }
  }

  Future<void> _confirmExit() async {
    if (_submitting) return;

    // Nothing answered yet, so there is nothing to lose.
    if (_selected.isEmpty) {
      context.pop();
      return;
    }

    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceCards,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kCardRadius),
        ),
        title: Text(
          'Leave quiz?',
          style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'The answers on this screen will be lost. Your attempt stays open, '
          'so you can come back to it.',
          style: TextStyle(color: mutedTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Keep going', style: TextStyle(color: actionHighlight)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Leave', style: TextStyle(color: errorColor)),
          ),
        ],
      ),
    );

    if (leave == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final attemptAsync = ref.watch(moduleQuizAttemptProvider(widget.args));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: canvasBase,
        body: SafeArea(
          child: attemptAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => _ErrorView(
              message: curriculumErrorMessage(
                error,
                fallback: 'Could not load the quiz. Please try again.',
              ),
              onRetry: () =>
                  ref.invalidate(moduleQuizAttemptProvider(widget.args)),
              onBack: () => context.pop(),
            ),
            data: (response) => _buildQuiz(response),
          ),
        ),
      ),
    );
  }

  Widget _buildQuiz(ModuleQuizAttemptResponse response) {
    final attempt = response.attempt;
    final questions = attempt.questions;

    if (questions.isEmpty) {
      return _ErrorView(
        message: 'No questions available for this module yet.',
        onBack: () => context.pop(),
      );
    }

    final question = questions[_currentIndex];
    final selectedOption = _selected[question.questionId];
    final isLast = _currentIndex == questions.length - 1;
    final canProceed = selectedOption != null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _submitting ? null : _confirmExit,
                child: Icon(Icons.close, color: mutedTextColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  attempt.moduleTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: mutedTextColor, fontSize: 13),
                ),
              ),
              Text(
                'Question ${_currentIndex + 1} of ${questions.length}',
                style: TextStyle(
                  color: onSurfaceColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: (_currentIndex + 1) / questions.length,
              minHeight: 5,
              backgroundColor: surfaceCards,
              valueColor: AlwaysStoppedAnimation(actionHighlight),
            ),
          ),
        ),
        if (response.resumed && _currentIndex == 0 && _selected.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              'Continuing your open attempt. Pass mark: ${attempt.passMark}%.',
              style: TextStyle(color: mutedTextColor, fontSize: 12),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.question,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                ...question.options.entries.map((entry) {
                  final optionKey = entry.key;
                  final optionText = entry.value;
                  final isSelected = selectedOption == optionKey;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(kCardRadius),
                      onTap: _submitting
                          ? null
                          : () => _selectOption(question.questionId, optionKey),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? actionHighlight.withValues(alpha: 0.1)
                              : surfaceCards,
                          borderRadius: BorderRadius.circular(kCardRadius),
                          border: Border.all(
                            color: isSelected ? actionHighlight : glossOutline,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              size: 20,
                              color:
                                  isSelected ? actionHighlight : mutedTextColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                optionText,
                                style: TextStyle(
                                  color: onSurfaceColor,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Row(
            children: [
              if (_currentIndex > 0) ...[
                OutlinedButton(
                  onPressed: _submitting
                      ? null
                      : () => setState(() => _currentIndex--),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: onSurfaceColor,
                    side: BorderSide(color: glossOutline),
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(kCardRadius),
                    ),
                  ),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: ElevatedButton(
                  onPressed: !canProceed || _submitting
                      ? null
                      : () {
                          if (isLast) {
                            _submit(questions);
                          } else {
                            setState(() => _currentIndex++);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: actionHighlight,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(kCardRadius),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          isLast ? 'Submit' : 'Next',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback onBack;

  const _ErrorView({
    required this.message,
    this.onRetry,
    required this.onBack,
  });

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
            if (onRetry != null)
              ElevatedButton(
                onPressed: onRetry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: actionHighlight,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Try again'),
              ),
            TextButton(
              onPressed: onBack,
              child: Text('Go back', style: TextStyle(color: mutedTextColor)),
            ),
          ],
        ),
      ),
    );
  }
}