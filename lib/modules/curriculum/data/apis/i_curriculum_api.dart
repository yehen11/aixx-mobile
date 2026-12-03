import 'package:dio/dio.dart';

/// Structured curriculum API (Load Control Phase 1: study flow), per
/// Load-Control-Mobile-API-Samples.docx.
///
/// All paths are relative to the base URL, which already ends in /api, so
/// they never start with /api. Every method returns the raw dio Response;
/// the provider parses it.
///
/// Responses are shaped {success, data}. Errors are {success:false, message}.
///
/// The three GETs below return the learner's progress when a token is sent.
/// ApiClient adds the Bearer token automatically.
///
/// Older courses answer 404 ("No structured curriculum for this course.") on
/// these endpoints. Call getCurriculum first and fall back to the current
/// flow on 404.
///
/// The /terminology, /scenarios and /summary endpoints are not used: the
/// lesson response already contains the same data.
abstract class ICurriculumApi {
  /// GET /courses/{slug}/curriculum  (auth optional, query: lang optional)
  Future<Response> getCurriculum(String slug, {String? lang});

  /// GET /courses/{slug}/modules/{i}/lesson  (auth optional, query: lang optional)
  /// 404 "No structured lesson for this module." for a non-structured module.
  Future<Response> getLesson(String slug, int moduleIndex, {String? lang});

  /// GET /courses/{slug}/modules/{i}/knowledge-checks  (auth optional)
  Future<Response> getKnowledgeChecks(String slug, int moduleIndex);

  /// POST /courses/{slug}/modules/{i}/knowledge-checks/{id}/answer  (auth required)
  /// Body: {"answer": "<free text, max 2000>"}
  /// 404 "Knowledge check not found."
  Future<Response> answerKnowledgeCheck(
    String slug,
    int moduleIndex,
    int checkId,
    String answer,
  );

  /// POST /courses/{slug}/modules/{i}/steps/{step}/complete  (auth required, no body)
  /// step is one of learn, check, scenario, review. Never 'assess': it
  /// completes itself when the module quiz is passed.
  /// 422 with a message if the step is unknown, is 'assess', or the
  /// knowledge checks are not all answered yet.
  Future<Response> completeStep(String slug, int moduleIndex, String step);

  /// POST /courses/{slug}/acknowledge  (auth required)
  /// Body: {"accepted": true}
  Future<Response> acknowledge(String slug);

  Future<Response> getNextSteps({String? course});
}