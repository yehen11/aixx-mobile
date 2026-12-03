import 'package:dio/dio.dart';

import '../../../../services/core/api_client.dart';
import 'i_curriculum_api.dart';

/// Real implementation. Paths are relative to the base URL (which ends in
/// /api), so they never start with /api.
class CurriculumApi implements ICurriculumApi {
  Map<String, dynamic>? _lang(String? lang) =>
      (lang == null || lang.isEmpty) ? null : {'lang': lang};

  @override
  Future<Response> getCurriculum(String slug, {String? lang}) {
    return ApiClient.dio.get(
      '/courses/$slug/curriculum',
      queryParameters: _lang(lang),
    );
  }

  @override
  Future<Response> getLesson(String slug, int moduleIndex, {String? lang}) {
    return ApiClient.dio.get(
      '/courses/$slug/modules/$moduleIndex/lesson',
      queryParameters: _lang(lang),
    );
  }

  @override
  Future<Response> getKnowledgeChecks(String slug, int moduleIndex) {
    return ApiClient.dio.get(
      '/courses/$slug/modules/$moduleIndex/knowledge-checks',
    );
  }

  @override
  Future<Response> answerKnowledgeCheck(
    String slug,
    int moduleIndex,
    int checkId,
    String answer,
  ) {
    return ApiClient.dio.post(
      '/courses/$slug/modules/$moduleIndex/knowledge-checks/$checkId/answer',
      data: {'answer': answer},
    );
  }

  @override
  Future<Response> completeStep(String slug, int moduleIndex, String step) {
    return ApiClient.dio.post(
      '/courses/$slug/modules/$moduleIndex/steps/$step/complete',
    );
  }

  @override
  Future<Response> acknowledge(String slug) {
    return ApiClient.dio.post(
      '/courses/$slug/acknowledge',
      data: {'accepted': true},
    );
  }

    @override
  Future<Response> getNextSteps({String? course}) {
    return ApiClient.dio.get(
      '/me/next-steps',
      queryParameters:
          (course == null || course.isEmpty) ? null : {'course': course},
    );
  }
}