import 'package:dio/dio.dart';

import '../../../../services/core/api_client.dart';
import 'i_module_quiz_attempt_api.dart';

/// Real implementation. Paths are relative to the base URL (which ends in
/// /api), so they never start with /api.
class ModuleQuizAttemptApi implements IModuleQuizAttemptApi {
  @override
  Future<Response> startAttempt(String slug, int moduleIndex) {
    return ApiClient.dio.post(
      '/courses/$slug/modules/$moduleIndex/quiz/attempts',
    );
  }

  @override
  Future<Response> getAttempts(String slug, int moduleIndex) {
    return ApiClient.dio.get(
      '/courses/$slug/modules/$moduleIndex/quiz/attempts',
    );
  }

  @override
  Future<Response> getAttempt(int attemptId) {
    return ApiClient.dio.get('/module-quiz/attempts/$attemptId');
  }

  @override
  Future<Response> submitAttempt(int attemptId, Map<int, String> answers) {
    return ApiClient.dio.post(
      '/module-quiz/attempts/$attemptId/submit',
      data: {
        'answers': answers.map((id, option) => MapEntry(id.toString(), option)),
      },
    );
  }
}