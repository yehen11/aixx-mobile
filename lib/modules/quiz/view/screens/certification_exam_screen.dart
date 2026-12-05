import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/certification_provider.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/certification_model.dart';

/// The structured certification exam.
///
/// Route extra: the course slug (String).
///
/// Opening the screen starts an attempt, or resumes the open one (the server
/// sends each question's `selected_option`, so earlier answers come back and
/// the exam opens at the first unanswered question).
///
/// Each answer is saved to the server as soon as it is picked, so leaving the
/// exam loses nothing. Unanswered questions count as wrong and there is no
/// time limit, so the learner can finish with blanks after a confirmation.
/// The graded attempt goes to the results screen (CertificationAttemptResponse
/// as the route extra).
class CertificationExamScreen extends ConsumerStatefulWidget {
  final String slug;

  const CertificationExamScreen({super.key, required this.slug});

  @override
  ConsumerState<CertificationExamScreen> createState() =>
      _CertificationExamScreenState();
}

class _CertificationExamScreenState
    extends ConsumerState<CertificationExamScreen> {
  int _currentIndex = 0;

  // questionId -> selected option letter. Filled from the server on the
  // first build, then kept up to date as the learner answers.
  final Map<int, String> _selected = {};
  bool _initialised = false;

  // Saves still on their way to the server.
  final Set<Future<void>> _pending = {};

  bool _finishing = false;

  void _initFrom(List<CertificationQuestion> questions) {
    _selected.clear();
    for (final q in questions) {
      final option = q.selectedOption;
      if (option != null) _selected[q.questionId] = option;
    }

    // Resume at the first unanswered question.
    final firstOpen =
        questions.indexWhere((q) => !_selected.containsKey(q.questionId));
    _currentIndex = firstOpen == -1 ? 0 : firstOpen;
    _initialised = true;
  }

  void _select(CertificationQuestion question, String option) {
    final previous = _selected[question.questionId];
    if (previous == option) return;

    setState(() {
      _selected[question.questionId] = option;
    });

    final save = _save(question, option, previous);
    _pending.add(save);
    save.whenComplete(() => _pending.remove(save));
  }

  Future<void> _save(
    CertificationQuestion question,
    String option,
    String? previous,
  ) async {
    try {
      await ref
          .read(certificationAttemptProvider(widget.slug).notifier)
          .saveAnswer(question.questionId, option);
    } catch (e) {
      if (!mounted) return;

      // Put the earlier answer back, so what the learner sees matches what
      // the server has.
      if (_selected[question.questionId] == option) {
        setState(() {
          if (previous == null) {
            _selected.remove(question.questionId);
          } else {
            _selected[question.questionId] = previous;
          }
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(curriculumErrorMessage(
            e,
            fallback: 'Could not save your answer. Please try again.',
          )),
          backgroundColor: errorColor,
        ),
      );
    }
  }

  Future<void> _finish(List<CertificationQuestion> questions) async {
    final answered =
        questions.where((q) => _selected.containsKey(q.questionId)).length;
    final unanswered = questions.length - answered;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceCards,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kCardRadius),
        ),
        title: Text(
          'Finish the exam?',
          style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w700),
        ),
        content: Text(
          unanswered == 0
              ? 'You have answered all ${questions.length} questions. '
                  'Once you finish, your answers are graded.'
              : 'You have answered $answered of ${questions.length} '
                  'questions. $unanswered unanswered '
                  '${unanswered == 1 ? 'question counts' : 'questions count'}'
                  ' as wrong.',
          style: TextStyle(color: mutedTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Keep going', style: TextStyle(color: actionHighlight)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Finish', style: TextStyle(color: actionHighlight)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _finishing = true;
    });

    try {
      // Let any answer still being saved reach the server first.
      await Future.wait(_pending.toList());

      final graded = await ref
          .read(certificationAttemptProvider(widget.slug).notifier)
          .complete();

      if (!mounted) return;

      context.pushReplacement(AppRoutes.certificationResults, extra: graded);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(curriculumErrorMessage(
            e,
            fallback: 'Could not finish the exam. Please try again.',
          )),
          backgroundColor: errorColor,
        ),
      );

      setState(() {
        _finishing = false;
      });
    }
  }

  Future<void> _confirmExit() async {
    if (_finishing) return;

    // Nothing answered yet, so there is nothing to resume.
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
          'Leave the exam?',
          style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Your answers are saved. You can resume this attempt later.',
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
    final attemptAsync = ref.watch(certificationAttemptProvider(widget.slug));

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
              message: certificationStartErrorMessage(error),
              onRetry: () {
                _initialised = false;
                ref.invalidate(certificationAttemptProvider(widget.slug));
              },
              onBack: () => context.pop(),
            ),
            data: (response) => _buildExam(response),
          ),
        ),
      ),
    );
  }

  Widget _buildExam(CertificationAttemptResponse response) {
    final attempt = response.attempt;
    final questions = attempt.questions;

    if (questions.isEmpty) {
      return _ErrorView(
        message: 'No questions available for this exam yet.',
        onBack: () => context.pop(),
      );
    }

    if (!_initialised) {
      _initFrom(questions);
    }

    final question = questions[_currentIndex];
    final selectedOption = _selected[question.questionId];
    final isLast = _currentIndex == questions.length - 1;
    final answered =
        questions.where((q) => _selected.containsKey(q.questionId)).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: _finishing ? null : _confirmExit,
                child: Icon(Icons.close, color: mutedTextColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Certification exam',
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
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              response.resumed && answered > 0 && _currentIndex == 0
                  ? 'Continuing your open attempt. '
                      'Answered $answered of ${questions.length}.'
                  : 'Answered $answered of ${questions.length}',
              style: TextStyle(color: mutedTextColor, fontSize: 12),
            ),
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
                      onTap: _finishing
                          ? null
                          : () => _select(question, optionKey),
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
                  onPressed: _finishing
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
                  onPressed: _finishing
                      ? null
                      : () {
                          if (isLast) {
                            _finish(questions);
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
                  child: _finishing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          isLast ? 'Finish' : 'Next',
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