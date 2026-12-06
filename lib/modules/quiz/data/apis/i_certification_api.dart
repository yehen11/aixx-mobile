import 'package:dio/dio.dart';

/// Structured certification assessment API, per
/// AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 6.
///
/// All paths are relative to the base URL, which already ends in /api, so
/// they never start with /api. (The `answers_url` and `complete_url` fields
/// in responses do start with /api: do not use them as Dio paths.) Every
/// method returns the raw dio Response; the provider parses it with the
/// models in certification_model.dart.
///
/// All endpoints need a learner token. ApiClient adds it.
///
/// The doc shows no error samples for start, so a failed start (for example
/// modules not complete, already certified, or no attempts left) must be
/// handled defensively: read `code` and `message` from the error body when
/// they exist. Errors elsewhere in the API look like
/// {success:false, message}.
///
/// The old final assessment (POST /assessment/attempts, see IQuizApi) is
/// still used by courses without a structured curriculum.
abstract class ICertificationApi {
  /// GET /courses/{slug}/assessment/blueprint
  /// Pass mark, total questions, topics, rules and `eligibility`
  /// (`can_start`, `blocked_reason`, attempt counts, module counts).
  Future<Response> getBlueprint(String slug);

  /// POST /courses/{slug}/certification/attempts  (no body)
  /// Starts an attempt, or returns the open one with `resumed: true`.
  Future<Response> startAttempt(String slug);

  /// GET /certification/attempts
  /// The learner's certification attempts. Items have no questions.
  Future<Response> getAttempts();

  /// GET /certification/attempts/{id}
  /// One attempt, with questions. In progress, each question carries the
  /// learner's `selected_option` so the exam can resume. After completion it
  /// also carries the results and explanations.
  Future<Response> getAttempt(int attemptId);

  /// POST /certification/attempts/{id}/answers
  /// Body: `{"answers": {"<question_id>": "<option letter>", ...}}`
  /// Saves one or more answers (the keys are question ids, inferred from the
  /// doc sample, to be confirmed on the dev server). Answering again
  /// replaces the earlier answer. Returns `answered_count`.
  Future<Response> saveAnswers(int attemptId, Map<int, String> answers);

  /// POST /certification/attempts/{id}/complete  (no body)
  /// Grades the attempt. Unanswered questions count as wrong. Returns the
  /// score, `passed`, `topic_results` and, on a pass, the `certificate`.
  /// Calling it on a completed attempt answers `already_completed: true`.
  Future<Response> completeAttempt(int attemptId);
}