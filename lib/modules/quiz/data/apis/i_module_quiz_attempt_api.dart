import 'package:dio/dio.dart';

/// Attempt-based module quiz API (structured courses), per
/// AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 4.
///
/// All paths are relative to the base URL, which already ends in /api, so
/// they never start with /api. (The `submit_url` field in responses does
/// start with /api: do not use it as a Dio path.) Every method returns the
/// raw dio Response; the provider parses it with
/// ModuleQuizAttemptResponse.fromJson.
///
/// All four endpoints need a learner token. ApiClient adds it.
///
/// The doc shows no error samples for these endpoints. Errors elsewhere in
/// the API look like {success:false, message}, so read `message` if present
/// and do not depend on specific status codes here.
///
/// The old flow (GET courses/{slug}/modules/{i} and POST .../submit-quiz,
/// see IModuleQuizApi) is still used by courses without a structured
/// curriculum.
abstract class IModuleQuizAttemptApi {
  /// POST /courses/{slug}/modules/{moduleIndex}/quiz/attempts  (no body)
  /// Starts an attempt, or returns the open one with `resumed: true`.
  /// The response includes the questions, `total_questions`, `bank_size`,
  /// `pass_mark` and `submit_url`.
  Future<Response> startAttempt(String slug, int moduleIndex);

  /// GET /courses/{slug}/modules/{moduleIndex}/quiz/attempts
  /// The learner's attempts for this module. Items have no questions.
  Future<Response> getAttempts(String slug, int moduleIndex);

  /// GET /module-quiz/attempts/{id}
  /// One attempt, with questions. After submission the questions carry
  /// the selected option, correct option and explanations.
  Future<Response> getAttempt(int attemptId);

  /// POST /module-quiz/attempts/{id}/submit
  /// Body: `{"answers": {"<question_id>": "<option letter>", ...}}`
  /// The keys are question ids (inferred from the doc sample, to be
  /// confirmed on the dev server). Ids that are not part of the attempt
  /// come back in `ignored_question_ids`. Submitting a completed attempt
  /// answers with `already_completed: true`.
  Future<Response> submitAttempt(int attemptId, Map<int, String> answers);
}