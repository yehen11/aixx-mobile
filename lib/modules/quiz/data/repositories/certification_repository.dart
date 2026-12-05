import 'package:dio/dio.dart';

import '../apis/i_certification_api.dart';

/// Thin pass-through to the API, like CurriculumRepository.
/// Returns raw dio Responses; the providers parse them.
class CertificationRepository {
  final ICertificationApi _api;

  CertificationRepository(this._api);

  Future<Response> getBlueprint(String slug) {
    return _api.getBlueprint(slug);
  }

  Future<Response> startAttempt(String slug) {
    return _api.startAttempt(slug);
  }

  Future<Response> getAttempts() {
    return _api.getAttempts();
  }

  Future<Response> getAttempt(int attemptId) {
    return _api.getAttempt(attemptId);
  }

  Future<Response> saveAnswers(int attemptId, Map<int, String> answers) {
    return _api.saveAnswers(attemptId, answers);
  }

  Future<Response> completeAttempt(int attemptId) {
    return _api.completeAttempt(attemptId);
  }
}