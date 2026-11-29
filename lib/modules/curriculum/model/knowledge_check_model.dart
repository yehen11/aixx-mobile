/// GET  /courses/{slug}/modules/{i}/knowledge-checks
/// POST /courses/{slug}/modules/{i}/knowledge-checks/{id}/answer
/// Keys follow Load-Control-Mobile-API-Samples.docx exactly.
///
/// Knowledge checks are free text and are NOT scored. After the learner
/// answers, the API returns a suggested_answer to compare with. The step
/// 'check' still returns 422 until every check is answered.

class KnowledgeCheckModel {
  final int id;
  final int number;
  final String question;
  final bool answered;
  final String? yourAnswer;

  /// Only returned after the learner has answered this check.
  final String? suggestedAnswer;

  const KnowledgeCheckModel({
    required this.id,
    required this.number,
    required this.question,
    required this.answered,
    this.yourAnswer,
    this.suggestedAnswer,
  });

  factory KnowledgeCheckModel.fromJson(Map<String, dynamic> json) {
    return KnowledgeCheckModel(
      id: (json['id'] as num).toInt(),
      number: (json['number'] as num?)?.toInt() ?? 0,
      question: (json['question'] ?? '') as String,
      answered: (json['answered'] ?? false) as bool,
      yourAnswer: json['your_answer'] as String?,
      suggestedAnswer: json['suggested_answer'] as String?,
    );
  }

  /// Copy with the learner's answer applied (used after a successful POST).
  KnowledgeCheckModel withAnswer({
    required String yourAnswer,
    required String? suggestedAnswer,
  }) {
    return KnowledgeCheckModel(
      id: id,
      number: number,
      question: question,
      answered: true,
      yourAnswer: yourAnswer,
      suggestedAnswer: suggestedAnswer,
    );
  }
}

class KnowledgeChecksModel {
  final int moduleIndex;
  final String title;
  final int answeredCount;
  final int total;
  final List<KnowledgeCheckModel> checks;

  const KnowledgeChecksModel({
    required this.moduleIndex,
    required this.title,
    required this.answeredCount,
    required this.total,
    required this.checks,
  });

  bool get allAnswered => total > 0 && answeredCount >= total;

  /// Works on the unwrapped `data` object of the knowledge-checks response.
  factory KnowledgeChecksModel.fromJson(Map<String, dynamic> json) {
    return KnowledgeChecksModel(
      moduleIndex: (json['module_index'] as num?)?.toInt() ?? 0,
      title: (json['title'] ?? '') as String,
      answeredCount: (json['answered_count'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      checks: (json['checks'] as List? ?? const [])
          .map((e) => KnowledgeCheckModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Applies the response of the answer POST: updates that check and the
  /// counters, so the screen does not need to reload the whole list.
  KnowledgeChecksModel withAnswerResult(KnowledgeCheckAnswerResult result) {
    return KnowledgeChecksModel(
      moduleIndex: moduleIndex,
      title: title,
      answeredCount: result.answeredCount,
      total: result.total,
      checks: checks
          .map((c) => c.id == result.id
              ? c.withAnswer(
                  yourAnswer: result.yourAnswer,
                  suggestedAnswer: result.suggestedAnswer,
                )
              : c)
          .toList(),
    );
  }
}

/// Response data of POST .../knowledge-checks/{id}/answer
class KnowledgeCheckAnswerResult {
  final int id;
  final String question;
  final String yourAnswer;
  final String? suggestedAnswer;
  final int answeredCount;
  final int total;
  final bool allAnswered;

  const KnowledgeCheckAnswerResult({
    required this.id,
    required this.question,
    required this.yourAnswer,
    required this.suggestedAnswer,
    required this.answeredCount,
    required this.total,
    required this.allAnswered,
  });

  /// Works on the unwrapped `data` object of the answer response.
  factory KnowledgeCheckAnswerResult.fromJson(Map<String, dynamic> json) {
    return KnowledgeCheckAnswerResult(
      id: (json['id'] as num).toInt(),
      question: (json['question'] ?? '') as String,
      yourAnswer: (json['your_answer'] ?? '') as String,
      suggestedAnswer: json['suggested_answer'] as String?,
      answeredCount: (json['answered_count'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      allAnswered: (json['all_answered'] ?? false) as bool,
    );
  }
}