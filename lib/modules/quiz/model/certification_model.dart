import 'module_quiz_attempt_model.dart' show QuizReference;

/// Models for the structured certification assessment.
///
/// Source: AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 6:
///   GET  courses/{slug}/assessment/blueprint
///   POST courses/{slug}/certification/attempts
///   GET  certification/attempts
///   GET  certification/attempts/{id}
///   POST certification/attempts/{id}/answers
///   POST certification/attempts/{id}/complete
///
/// Fields the doc shows as null, or that exist only in some responses, are
/// nullable so a server change does not crash parsing.

Map<String, String>? _stringMap(dynamic raw) {
  if (raw is! Map) return null;
  return raw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
}

int? _asInt(dynamic v) => v is num ? v.toInt() : null;

double? _asDouble(dynamic v) => v is num ? v.toDouble() : null;

/// Values of `eligibility.blocked_reason` seen so far. `modules_incomplete` is
/// in the doc; `attempt_limit_reached` is from Theebiga's chat. Treat any other
/// value as an unknown reason and show a generic message.
class CertificationBlockedReason {
  CertificationBlockedReason._();

  static const String modulesIncomplete = 'modules_incomplete';
  static const String attemptLimitReached = 'attempt_limit_reached';
}

/// One topic row of the blueprint. For Level 1 the topics group by module, so
/// [moduleIndex] is set and the competency fields are null. Later the exam
/// groups by competency: [moduleIndex] becomes null and [competencyTag] is set.
class CertificationTopic {
  final int? moduleIndex;
  final String? competencyTag;
  final String? competencyArea;
  final String topic;
  final int min;
  final int max;
  final int poolSize;

  const CertificationTopic({
    required this.moduleIndex,
    required this.competencyTag,
    required this.competencyArea,
    required this.topic,
    required this.min,
    required this.max,
    required this.poolSize,
  });

  factory CertificationTopic.fromJson(Map<String, dynamic> json) {
    return CertificationTopic(
      moduleIndex: _asInt(json['module_index']),
      competencyTag: json['competency_tag'] as String?,
      competencyArea: json['competency_area'] as String?,
      topic: json['topic'] as String? ?? '',
      min: _asInt(json['min']) ?? 0,
      max: _asInt(json['max']) ?? 0,
      poolSize: _asInt(json['pool_size']) ?? 0,
    );
  }
}

/// `data.eligibility` of the blueprint: whether the learner can start now.
class CertificationEligibility {
  final bool acknowledged;
  final int modulesCompleted;
  final int modulesTotal;
  final bool alreadyCertified;
  final int? inProgressAttemptId;
  final int? attemptsUsed;
  final int? attemptsAllowed;
  final int? attemptsRemaining;
  final bool canStart;

  /// See [CertificationBlockedReason]. Null when [canStart] is true.
  final String? blockedReason;

  const CertificationEligibility({
    required this.acknowledged,
    required this.modulesCompleted,
    required this.modulesTotal,
    required this.alreadyCertified,
    required this.inProgressAttemptId,
    required this.attemptsUsed,
    required this.attemptsAllowed,
    required this.attemptsRemaining,
    required this.canStart,
    required this.blockedReason,
  });

  factory CertificationEligibility.fromJson(Map<String, dynamic> json) {
    return CertificationEligibility(
      acknowledged: json['acknowledged'] as bool? ?? false,
      modulesCompleted: _asInt(json['modules_completed']) ?? 0,
      modulesTotal: _asInt(json['modules_total']) ?? 0,
      alreadyCertified: json['already_certified'] as bool? ?? false,
      inProgressAttemptId: _asInt(json['in_progress_attempt_id']),
      attemptsUsed: _asInt(json['attempts_used']),
      attemptsAllowed: _asInt(json['attempts_allowed']),
      attemptsRemaining: _asInt(json['attempts_remaining']),
      canStart: json['can_start'] as bool? ?? false,
      blockedReason: json['blocked_reason'] as String?,
    );
  }
}

/// `data` of GET courses/{slug}/assessment/blueprint.
class CertificationBlueprint {
  final String courseSlug;
  final String courseName;
  final int totalQuestions;
  final int passMark;

  /// Admin-configurable attempt limit (default 3). Null if the server does not
  /// send it.
  final int? maxAttempts;

  /// For example 'module_bank' now; a separate final bank later.
  final String? questionSource;

  /// 'module' now; 'competency' later.
  final String? groupBy;
  final List<CertificationTopic> topics;
  final List<String> rules;
  final bool requiresAcknowledgement;
  final CertificationEligibility eligibility;

  const CertificationBlueprint({
    required this.courseSlug,
    required this.courseName,
    required this.totalQuestions,
    required this.passMark,
    required this.maxAttempts,
    required this.questionSource,
    required this.groupBy,
    required this.topics,
    required this.rules,
    required this.requiresAcknowledgement,
    required this.eligibility,
  });

  factory CertificationBlueprint.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] as Map?)?.cast<String, dynamic>() ?? {};

    return CertificationBlueprint(
      courseSlug: course['slug'] as String? ?? '',
      courseName: course['name'] as String? ?? '',
      totalQuestions: _asInt(json['total_questions']) ?? 0,
      passMark: _asInt(json['pass_mark']) ?? 0,
      maxAttempts: _asInt(json['max_attempts']),
      questionSource: json['question_source'] as String?,
      groupBy: json['group_by'] as String?,
      topics: (json['topics'] as List? ?? const [])
          .whereType<Map>()
          .map((t) =>
              CertificationTopic.fromJson(Map<String, dynamic>.from(t)))
          .toList(),
      rules: (json['rules'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      requiresAcknowledgement:
          json['requires_acknowledgement'] as bool? ?? false,
      eligibility: CertificationEligibility.fromJson(
        Map<String, dynamic>.from(json['eligibility'] as Map? ?? const {}),
      ),
    );
  }
}

/// One question of a certification attempt.
///
/// While the attempt is in progress: [questionId], [number], [question],
/// [options] and [selectedOption] (null until answered; filled when the
/// attempt is resumed). After completion the result fields are set as well.
class CertificationQuestion {
  final int questionId;
  final int number;

  /// Detail and complete responses only. Null once the exam groups by
  /// competency.
  final int? moduleIndex;
  final String question;

  /// Option letter -> option text, in the order the server sent them.
  final Map<String, String> options;
  final String? selectedOption;

  // After completion only:
  final String? correctOption;
  final bool? isCorrect;
  final String? explanation;
  final Map<String, String>? optionExplanations;
  final String? competencyTag;

  /// 'easy' | 'medium' | 'hard' (scale not confirmed). Null for now.
  final String? difficulty;
  final List<QuizReference> references;

  const CertificationQuestion({
    required this.questionId,
    required this.number,
    required this.moduleIndex,
    required this.question,
    required this.options,
    required this.selectedOption,
    this.correctOption,
    this.isCorrect,
    this.explanation,
    this.optionExplanations,
    this.competencyTag,
    this.difficulty,
    this.references = const [],
  });

  factory CertificationQuestion.fromJson(Map<String, dynamic> json) {
    return CertificationQuestion(
      questionId: (json['question_id'] as num).toInt(),
      number: (json['number'] as num).toInt(),
      moduleIndex: _asInt(json['module_index']),
      question: json['question'] as String,
      options: _stringMap(json['options']) ?? const {},
      selectedOption: json['selected_option'] as String?,
      correctOption: json['correct_option'] as String?,
      isCorrect: json['is_correct'] as bool?,
      explanation: json['explanation'] as String?,
      optionExplanations: _stringMap(json['option_explanations']),
      competencyTag: json['competency_tag'] as String?,
      difficulty: json['difficulty'] as String?,
      references: (json['references'] as List? ?? const [])
          .whereType<Map>()
          .map((r) => QuizReference.fromJson(Map<String, dynamic>.from(r)))
          .toList(),
    );
  }
}

/// One row of `topic_results`: how the learner did per module or competency.
class CertificationTopicResult {
  final int? moduleIndex;
  final String? competencyTag;
  final String? competencyArea;
  final String topic;
  final int correct;
  final int total;
  final double percent;

  const CertificationTopicResult({
    required this.moduleIndex,
    required this.competencyTag,
    required this.competencyArea,
    required this.topic,
    required this.correct,
    required this.total,
    required this.percent,
  });

  factory CertificationTopicResult.fromJson(Map<String, dynamic> json) {
    return CertificationTopicResult(
      moduleIndex: _asInt(json['module_index']),
      competencyTag: json['competency_tag'] as String?,
      competencyArea: json['competency_area'] as String?,
      topic: json['topic'] as String? ?? '',
      correct: _asInt(json['correct']) ?? 0,
      total: _asInt(json['total']) ?? 0,
      percent: _asDouble(json['percent']) ?? 0,
    );
  }
}

/// The `certificate` object returned with a passed attempt.
class CertificationCertificate {
  final int id;
  final String token;
  final String? issuedAt;
  final String? verifyUrl;
  final String? verifyApiUrl;

  const CertificationCertificate({
    required this.id,
    required this.token,
    required this.issuedAt,
    required this.verifyUrl,
    required this.verifyApiUrl,
  });

  factory CertificationCertificate.fromJson(Map<String, dynamic> json) {
    return CertificationCertificate(
      id: (json['id'] as num).toInt(),
      token: json['certificate_token'] as String? ?? '',
      issuedAt: json['issued_at'] as String?,
      verifyUrl: json['verify_url'] as String?,
      verifyApiUrl: json['verify_api_url'] as String?,
    );
  }
}

/// A certification attempt (the `data` object of start, detail and complete,
/// and each item of the "my attempts" list, which has no questions).
class CertificationAttempt {
  final int id;
  final String courseSlug;
  final String courseName;

  /// 'in_progress' or 'completed'.
  final String status;
  final double? score;
  final bool? passed;
  final int totalQuestions;
  final int? correctCount;
  final String? startedAt;
  final String? completedAt;

  /// Start response only (0 on a new attempt).
  final int? answeredCount;

  /// Detail and complete responses only.
  final int? passMark;
  final List<CertificationTopicResult> topicResults;
  final CertificationCertificate? certificate;

  /// Empty in the "my attempts" list.
  final List<CertificationQuestion> questions;

  /// Start response only. They contain a leading /api, so do not use them as
  /// Dio paths.
  final String? answersUrl;
  final String? completeUrl;

  const CertificationAttempt({
    required this.id,
    required this.courseSlug,
    required this.courseName,
    required this.status,
    required this.score,
    required this.passed,
    required this.totalQuestions,
    required this.correctCount,
    required this.startedAt,
    required this.completedAt,
    required this.answeredCount,
    required this.passMark,
    required this.topicResults,
    required this.certificate,
    required this.questions,
    required this.answersUrl,
    required this.completeUrl,
  });

  bool get isCompleted => status == 'completed';

  factory CertificationAttempt.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] as Map?)?.cast<String, dynamic>() ?? {};

    return CertificationAttempt(
      id: (json['id'] as num).toInt(),
      courseSlug: course['slug'] as String? ?? '',
      courseName: course['name'] as String? ?? '',
      status: json['status'] as String? ?? 'in_progress',
      score: _asDouble(json['score']),
      passed: json['passed'] as bool?,
      totalQuestions: _asInt(json['total_questions']) ?? 0,
      correctCount: _asInt(json['correct_count']),
      startedAt: json['started_at'] as String?,
      completedAt: json['completed_at'] as String?,
      answeredCount: _asInt(json['answered_count']),
      passMark: _asInt(json['pass_mark']),
      topicResults: (json['topic_results'] as List? ?? const [])
          .whereType<Map>()
          .map((t) => CertificationTopicResult.fromJson(
              Map<String, dynamic>.from(t)))
          .toList(),
      certificate: json['certificate'] is Map
          ? CertificationCertificate.fromJson(
              Map<String, dynamic>.from(json['certificate'] as Map))
          : null,
      questions: (json['questions'] as List? ?? const [])
          .whereType<Map>()
          .map((q) =>
              CertificationQuestion.fromJson(Map<String, dynamic>.from(q)))
          .toList(),
      answersUrl: json['answers_url'] as String?,
      completeUrl: json['complete_url'] as String?,
    );
  }
}

/// Full response of start / detail / complete:
/// `{success, resumed?, already_completed?, data}`.
class CertificationAttemptResponse {
  /// True when start returned an attempt that was already open.
  final bool resumed;

  /// True when complete was called on an attempt that was already completed.
  final bool alreadyCompleted;
  final CertificationAttempt attempt;

  const CertificationAttemptResponse({
    required this.resumed,
    required this.alreadyCompleted,
    required this.attempt,
  });

  factory CertificationAttemptResponse.fromJson(Map<String, dynamic> json) {
    return CertificationAttemptResponse(
      resumed: json['resumed'] as bool? ?? false,
      alreadyCompleted: json['already_completed'] as bool? ?? false,
      attempt: CertificationAttempt.fromJson(
        Map<String, dynamic>.from(json['data'] as Map),
      ),
    );
  }
}

/// `data` of POST certification/attempts/{id}/answers.
class CertificationAnswerSaveResult {
  final int attemptId;
  final int answeredCount;
  final int totalQuestions;

  /// Question ids in the request that are not part of this attempt.
  final List<int> ignoredQuestionIds;

  const CertificationAnswerSaveResult({
    required this.attemptId,
    required this.answeredCount,
    required this.totalQuestions,
    required this.ignoredQuestionIds,
  });

  factory CertificationAnswerSaveResult.fromJson(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json['data'] as Map);

    return CertificationAnswerSaveResult(
      attemptId: (data['attempt_id'] as num).toInt(),
      answeredCount: _asInt(data['answered_count']) ?? 0,
      totalQuestions: _asInt(data['total_questions']) ?? 0,
      ignoredQuestionIds: (data['ignored_question_ids'] as List? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(),
    );
  }
}