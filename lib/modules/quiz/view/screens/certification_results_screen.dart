import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../themes/utils.dart';
import '../../model/certification_model.dart';
import '../../model/module_quiz_attempt_model.dart' show QuizReference;

/// Results of a completed certification attempt.
///
/// Route extra: CertificationAttemptResponse (the graded attempt from
/// CertificationAttemptNotifier.complete).
///
/// Shows the score and pass or fail, the result per topic (`topic_results`),
/// the certificate when passed, and each question with the learner's answer,
/// the correct answer and the explanation. option_explanations, difficulty and
/// references are shown only when the server sends them (null/empty today).
class CertificationResultsScreen extends StatelessWidget {
  final CertificationAttemptResponse response;

  const CertificationResultsScreen({super.key, required this.response});

  CertificationAttempt get _attempt => response.attempt;

  void _backToHub(BuildContext context) => context.go(AppRoutes.dashboard);

  void _backToExamDetails(BuildContext context) {
    context.pushReplacement(
      AppRoutes.certificationIntro,
      extra: _attempt.courseSlug,
    );
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    final passed = attempt.passed ?? false;
    final resultColor = passed ? successColor : errorColor;
    final score = attempt.score?.round() ?? 0;
    final correct = attempt.correctCount ?? 0;
    final certificate = attempt.certificate;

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
                  passed ? 'You passed the exam' : 'Not passed this time',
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
                  'You scored $correct out of ${attempt.totalQuestions}.'
                  '${attempt.passMark == null ? '' : ' Pass mark: ${attempt.passMark}%.'}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedTextColor, fontSize: 15),
                ),
              ),
              if (response.alreadyCompleted) ...[
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'This attempt was already completed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedTextColor, fontSize: 12),
                  ),
                ),
              ],
              if (passed && certificate != null) ...[
                const SizedBox(height: 24),
                _CertificateCard(
                  certificate: certificate,
                  onView: () => context.push(
                    AppRoutes.certificateDetail,
                    extra: certificate.id,
                  ),
                ),
              ],
              if (attempt.topicResults.isNotEmpty) ...[
                const SizedBox(height: 28),
                _SectionTitle('Results by topic'),
                const SizedBox(height: 12),
                ...attempt.topicResults.map((t) => _TopicResultRow(result: t)),
              ],
              if (attempt.questions.isNotEmpty) ...[
                const SizedBox(height: 28),
                _SectionTitle('Review your answers'),
                const SizedBox(height: 12),
                ...attempt.questions.map((q) => _QuestionReview(question: q)),
              ],
              const SizedBox(height: 28),
              if (!passed) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _backToExamDetails(context),
                    style: buttonStyle,
                    child: const Text(
                      'Back to exam details',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: () => _backToHub(context),
                    child: Text(
                      'Back to Hub',
                      style: TextStyle(color: mutedTextColor),
                    ),
                  ),
                ),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _backToHub(context),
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

class _CertificateCard extends StatelessWidget {
  final CertificationCertificate certificate;
  final VoidCallback onView;

  const _CertificateCard({required this.certificate, required this.onView});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: successColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: successColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified, color: successColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your certificate has been issued.',
              style: TextStyle(
                color: onSurfaceColor,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onView,
            child: Text('View', style: TextStyle(color: actionHighlight)),
          ),
        ],
      ),
    );
  }
}

/// One row of `topic_results`: the topic, correct / total and a bar.
class _TopicResultRow extends StatelessWidget {
  final CertificationTopicResult result;

  const _TopicResultRow({required this.result});

  @override
  Widget build(BuildContext context) {
    final fraction = (result.percent / 100).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result.competencyArea ?? result.topic,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${result.correct}/${result.total} · ${result.percent.round()}%',
                style: TextStyle(color: mutedTextColor, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: surfaceCards,
              valueColor: AlwaysStoppedAnimation(actionHighlight),
            ),
          ),
        ],
      ),
    );
  }
}

/// One reviewed question. Wrong answers start expanded.
class _QuestionReview extends StatelessWidget {
  final CertificationQuestion question;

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
              style: TextStyle(color: color, fontSize: 13, height: 1.4),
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