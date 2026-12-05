import 'package:dio/dio.dart';

import '../../../../services/core/api_client.dart';
import 'i_certification_api.dart';

/// Real implementation. Paths are relative to the base URL (which ends in
/// /api), so they never start with /api.
class CertificationApi implements ICertificationApi {
  @override
  Future<Response> getBlueprint(String slug) {
    return ApiClient.dio.get('/courses/$slug/assessment/blueprint');
  }

  @override
  Future<Response> startAttempt(String slug) {
    return ApiClient.dio.post('/courses/$slug/certification/attempts');
  }

  @override
  Future<Response> getAttempts() {
    return ApiClient.dio.get('/certification/attempts');
  }

  @override
  Future<Response> getAttempt(int attemptId) {
    return ApiClient.dio.get('/certification/attempts/$attemptId');
  }

  @override
  Future<Response> saveAnswers(int attemptId, Map<int, String> answers) {
    return ApiClient.dio.post(
      '/certification/attempts/$attemptId/answers',
      data: {
        'answers': answers.map((id, option) => MapEntry(id.toString(), option)),
      },
    );
  }

  @override
  Future<Response> completeAttempt(int attemptId) {
    return ApiClient.dio.post('/certification/attempts/$attemptId/complete');
  }
}