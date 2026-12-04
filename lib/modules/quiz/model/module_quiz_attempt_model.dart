/// Models for the attempt-based module quiz (structured courses).
///
/// Source: AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 4:
///   POST courses/{slug}/modules/{moduleIndex}/quiz/attempts  (start or resume)
///   GET  courses/{slug}/modules/{moduleIndex}/quiz/attempts  (my attempts)
///   GET  module-quiz/attempts/{id}                           (attempt detail)
///   POST module-quiz/attempts/{id}/submit                    (submit answers)
///
/// Every field that the doc shows as null, or that only exists in some
/// responses, is nullable here so a server change does not crash parsing.

Map<String, String>? _stringMap(dynamic raw) {
  if (raw is! Map) return null;
  return raw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
}

int? _asInt(dynamic v) => v is num ? v.toInt() : null;

double? _asDouble(dynamic v) => v is num ? v.toDouble() : null;

/// A reference shown with a question result: [{title, source, section}].
/// Currently an empty list on the server.
class QuizReference {
  final String? title;
  final String? source;
  final String? section;

  const QuizReference({this.title, this.source, this.section});

  factory QuizReference.fromJson(Map<String, dynamic> json) {
    return QuizReference(
      title: json['title'] as String?,
      source: json['source'] as String?,
      section: json['section'] as String?,
    );
  }
}

/// One question of an attempt.
///
/// While the attempt is in progress only [questionId], [number], [question]
/// and [options] are present. The remaining fields appear after submission.
class ModuleQuizAttemptQuestion {
  final int questionId;
  final int number;
  final String question;

  /// Option letter -> option text, in the order the server sent them.
  final Map<String, String> options;

  // After submission only:
  final String? selectedOption;
  final String? correctOption;
  final bool? isCorrect;
  final String? explanation;

  /// Option letter -> why it is right or wrong. Null until the server
  /// fills it in.
  final Map<String, String>? optionExplanations;
  final String? competencyTag;

  /// 'easy' | 'medium' | 'hard' (scale not confirmed). Null for now.
  final String? difficulty;
  final List<QuizReference> references;

  const ModuleQuizAttemptQuestion({
    required this.questionId,
    required this.number,
    required this.question,
    required this.options,
    this.selectedOption,
    this.correctOption,
    this.isCorrect,
    this.explanation,
    this.optionExplanations,
    this.competencyTag,
    this.difficulty,
    this.references = const [],
  });

  factory ModuleQuizAttemptQuestion.fromJson(Map<String, dynamic> json) {
    return ModuleQuizAttemptQuestion(
      questionId: (json['question_id'] as num).toInt(),
      number: (json['number'] as num).toInt(),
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

/// The learner's standing for the module (present after a submit).
class ModuleProgressInfo {
  final bool passed;
  final double? bestScore;
  final int attempts;
  final String? completedAt;
  final String? lastAttemptedAt;

  const ModuleProgressInfo({
    required this.passed,
    required this.bestScore,
    required this.attempts,
    required this.completedAt,
    required this.lastAttemptedAt,
  });

  factory ModuleProgressInfo.fromJson(Map<String, dynamic> json) {
    return ModuleProgressInfo(
      passed: json['passed'] as bool? ?? false,
      bestScore: _asDouble(json['best_score']),
      attempts: _asInt(json['attempts']) ?? 0,
      completedAt: json['completed_at'] as String?,
      lastAttemptedAt: json['last_attempted_at'] as String?,
    );
  }
}

/// The next module after this one. Null on the last module.
/// Note: the API sends `lesson_url`, the old quiz flow used `url`.
class AttemptNextModule {
  final int moduleIndex;
  final bool unlocked;
  final String? lessonUrl;

  const AttemptNextModule({
    required this.moduleIndex,
    required this.unlocked,
    required this.lessonUrl,
  });

  factory AttemptNextModule.fromJson(Map<String, dynamic> json) {
    return AttemptNextModule(
      moduleIndex: (json['module_index'] as num).toInt(),
      unlocked: json['unlocked'] as bool? ?? false,
      lessonUrl: json['lesson_url'] as String?,
    );
  }
}

/// A module quiz attempt (the `data` object of every endpoint above).
class ModuleQuizAttempt {
  final int id;
  final String courseSlug;
  final String courseName;
  final int moduleIndex;
  final String moduleTitle;

  /// 'in_progress' or 'completed'.
  final String status;
  final int totalQuestions;
  final int passMark;

  // Null until the attempt is submitted.
  final double? score;
  final int? correctCount;
  final bool? passed;

  final String? startedAt;
  final String? completedAt;

  /// Start response only: how many questions the module bank holds.
  final int? bankSize;

  /// Detail and submit responses only.
  final ModuleProgressInfo? moduleProgress;
  final AttemptNextModule? nextModule;

  /// Empty in the "my attempts" list.
  final List<ModuleQuizAttemptQuestion> questions;

  /// Start response only. Contains a leading /api, so do not use it as a
  /// Dio path.
  final String? submitUrl;

  const ModuleQuizAttempt({
    required this.id,
    required this.courseSlug,
    required this.courseName,
    required this.moduleIndex,
    required this.moduleTitle,
    required this.status,
    required this.totalQuestions,
    required this.passMark,
    required this.score,
    required this.correctCount,
    required this.passed,
    required this.startedAt,
    required this.completedAt,
    required this.bankSize,
    required this.moduleProgress,
    required this.nextModule,
    required this.questions,
    required this.submitUrl,
  });

  bool get isCompleted => status == 'completed';

  factory ModuleQuizAttempt.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] as Map?)?.cast<String, dynamic>() ?? {};

    return ModuleQuizAttempt(
      id: (json['id'] as num).toInt(),
      courseSlug: course['slug'] as String? ?? '',
      courseName: course['name'] as String? ?? '',
      moduleIndex: (json['module_index'] as num).toInt(),
      moduleTitle: json['module_title'] as String? ?? '',
      status: json['status'] as String? ?? 'in_progress',
      totalQuestions: _asInt(json['total_questions']) ?? 0,
      passMark: _asInt(json['pass_mark']) ?? 0,
      score: _asDouble(json['score']),
      correctCount: _asInt(json['correct_count']),
      passed: json['passed'] as bool?,
      startedAt: json['started_at'] as String?,
      completedAt: json['completed_at'] as String?,
      bankSize: _asInt(json['bank_size']),
      moduleProgress: json['module_progress'] is Map
          ? ModuleProgressInfo.fromJson(
              Map<String, dynamic>.from(json['module_progress'] as Map))
          : null,
      nextModule: json['next_module'] is Map
          ? AttemptNextModule.fromJson(
              Map<String, dynamic>.from(json['next_module'] as Map))
          : null,
      questions: (json['questions'] as List? ?? const [])
          .whereType<Map>()
          .map((q) => ModuleQuizAttemptQuestion.fromJson(
              Map<String, dynamic>.from(q)))
          .toList(),
      submitUrl: json['submit_url'] as String?,
    );
  }
}

/// The full response of start / detail / submit:
/// `{success, resumed?, already_completed?, ignored_question_ids?, data}`.
class ModuleQuizAttemptResponse {
  /// True when start returned an attempt that was already open.
  final bool resumed;

  /// True when submit was called on an attempt that was already completed.
  final bool alreadyCompleted;

  /// Question ids in the submitted answers that are not part of this attempt.
  final List<int> ignoredQuestionIds;
  final ModuleQuizAttempt attempt;

  const ModuleQuizAttemptResponse({
    required this.resumed,
    required this.alreadyCompleted,
    required this.ignoredQuestionIds,
    required this.attempt,
  });

  factory ModuleQuizAttemptResponse.fromJson(Map<String, dynamic> json) {
    return ModuleQuizAttemptResponse(
      resumed: json['resumed'] as bool? ?? false,
      alreadyCompleted: json['already_completed'] as bool? ?? false,
      ignoredQuestionIds: (json['ignored_question_ids'] as List? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .toList(),
      attempt: ModuleQuizAttempt.fromJson(
          Map<String, dynamic>.from(json['data'] as Map)),
    );
  }
}