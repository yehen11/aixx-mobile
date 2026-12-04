import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/module_quiz_attempt_model.dart';

/// Results of a submitted module quiz attempt (structured courses).
///
/// Route extra: ModuleQuizAttemptResponse (the graded attempt from
/// ModuleQuizAttemptNotifier.submit).
///
/// Per question it shows the learner's answer, the correct answer and the
/// explanation. option_explanations, difficulty and references are shown only
/// when the server sends them (they are null/empty today).
class ModuleAttemptResultsScreen extends StatelessWidget {
  final ModuleQuizAttemptResponse response;

  const ModuleAttemptResultsScreen({super.key, required this.response});

  ModuleQuizAttempt get _attempt => response.attempt;

  void _tryAgain(BuildContext context) {
    final ModuleArgs args = (
      slug: _attempt.courseSlug,
      moduleIndex: _attempt.moduleIndex,
    );
    context.pushReplacement(AppRoutes.moduleQuizAttempt, extra: args);
  }

  void _openNextModule(BuildContext context, int moduleIndex) {
    final ModuleArgs args = (slug: _attempt.courseSlug, moduleIndex: moduleIndex);
    context.pushReplacement(AppRoutes.curriculumLesson, extra: args);
  }

  void _backToLesson(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.dashboard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    final passed = attempt.passed ?? false;
    final resultColor = passed ? successColor : errorColor;
    final score = attempt.score?.round() ?? 0;
    final correct = attempt.correctCount ?? 0;
    final next = attempt.nextModule;
    final progress = attempt.moduleProgress;

    final buttonStyle = ElevatedButton.styleFrom(
      backgroundColor: actionHighlight,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
      ),
    );

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: resultColor.withValues(alpha: 0.1),
                    border: Border.all(
                      color: resultColor.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$score%',
                      style: TextStyle(
                        color: resultColor,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  passed ? 'You passed this module' : 'Not passed yet',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'You scored $correct out of ${attempt.totalQuestions}. '
                  'Pass mark: ${attempt.passMark}%.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedTextColor, fontSize: 15),
                ),
              ),
              if (progress != null) ...[
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    'Best score: ${progress.bestScore?.round() ?? score}% '
                    '· Attempts: ${progress.attempts}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedTextColor, fontSize: 12),
                  ),
                ),
              ],
              if (response.alreadyCompleted) ...[
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'This attempt was already submitted.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedTextColor, fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              Text(
                'Review your answers',
                style: TextStyle(
                  color: onSurfaceColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ...attempt.questions.map((q) => _QuestionReview(question: q)),
              const SizedBox(height: 28),
              if (passed && next != null && next.unlocked) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _openNextModule(context, next.moduleIndex),
                    style: buttonStyle,
                    child: const Text(
                      'Next module',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(AppRoutes.dashboard),
                    child: Text(
                      'Back to Hub',
                      style: TextStyle(color: mutedTextColor),
                    ),
                  ),
                ),
              ] else if (!passed) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _tryAgain(context),
                    style: buttonStyle,
                    child: const Text(
                      'Try again',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => _backToLesson(context),
                    child: Text(
                      'Review the lesson',
                      style: TextStyle(color: mutedTextColor),
                    ),
                  ),
                ),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => context.go(AppRoutes.dashboard),
                    style: buttonStyle,
                    child: const Text(
                      'Back to Hub',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One reviewed question. Wrong answers start expanded.
class _QuestionReview extends StatelessWidget {
  final ModuleQuizAttemptQuestion question;

  const _QuestionReview({required this.question});

  String _optionLabel(String? letter) {
    if (letter == null) return 'No answer';
    final text = question.options[letter];
    return text == null ? letter : '$letter. $text';
  }

  String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  String _referenceLine(QuizReference r) {
    final parts = [r.title, r.source, r.section]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final isCorrect = question.isCorrect ?? false;
    final color = isCorrect ? successColor : errorColor;
    final explanations = question.optionExplanations;
    final references = question.references
        .map(_referenceLine)
        .where((line) => line.isNotEmpty)
        .toList();

    final detailStyle =
        TextStyle(color: mutedTextColor, fontSize: 13, height: 1.4);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: !isCorrect,
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: mutedTextColor,
          collapsedIconColor: mutedTextColor,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Icon(
            isCorrect ? Icons.check_circle : Icons.cancel,
            color: color,
          ),
          title: Text(
            '${question.number}. ${question.question}',
            style: TextStyle(
              color: onSurfaceColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          children: [
            Text(
              'Your answer: ${_optionLabel(question.selectedOption)}',
              style: TextStyle(
                color: isCorrect ? successColor : errorColor,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (!isCorrect && question.correctOption != null) ...[
              const SizedBox(height: 4),
              Text(
                'Correct answer: ${_optionLabel(question.correctOption)}',
                style: TextStyle(color: successColor, fontSize: 13, height: 1.4),
              ),
            ],
            if (question.explanation != null &&
                question.explanation!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(question.explanation!, style: detailStyle),
            ],
            if (explanations != null && explanations.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...explanations.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${e.key}: ${e.value}', style: detailStyle),
                ),
              ),
            ],
            if (question.difficulty != null ||
                question.competencyTag != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (question.competencyTag != null)
                    _Chip(label: question.competencyTag!),
                  if (question.difficulty != null)
                    _Chip(label: _capitalize(question.difficulty!)),
                ],
              ),
            ],
            if (references.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'References',
                style: TextStyle(
                  color: onSurfaceColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              ...references.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(line, style: detailStyle),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;

  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: actionHighlight.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: actionHighlight.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(color: actionHighlight, fontSize: 11),
      ),
    );
  }
}