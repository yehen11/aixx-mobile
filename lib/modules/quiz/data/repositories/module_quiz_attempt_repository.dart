import 'package:dio/dio.dart';

import '../apis/i_module_quiz_attempt_api.dart';

/// Thin pass-through to the API, like CurriculumRepository.
/// Returns raw dio Responses; the providers parse them.
class ModuleQuizAttemptRepository {
  final IModuleQuizAttemptApi _api;

  ModuleQuizAttemptRepository(this._api);

  Future<Response> startAttempt(String slug, int moduleIndex) {
    return _api.startAttempt(slug, moduleIndex);
  }

  Future<Response> getAttempts(String slug, int moduleIndex) {
    return _api.getAttempts(slug, moduleIndex);
  }

  Future<Response> getAttempt(int attemptId) {
    return _api.getAttempt(attemptId);
  }

  Future<Response> submitAttempt(int attemptId, Map<int, String> answers) {
    return _api.submitAttempt(attemptId, answers);
  }
}