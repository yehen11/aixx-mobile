import 'package:dio/dio.dart';

import '../apis/i_curriculum_api.dart';

/// Thin pass-through to the API, like CertificateRepository.
/// Returns raw dio Responses; the providers parse them.
class CurriculumRepository {
  final ICurriculumApi _api;

  CurriculumRepository(this._api);

  Future<Response> getCurriculum(String slug, {String? lang}) {
    return _api.getCurriculum(slug, lang: lang);
  }

  Future<Response> getLesson(String slug, int moduleIndex, {String? lang}) {
    return _api.getLesson(slug, moduleIndex, lang: lang);
  }

  Future<Response> getKnowledgeChecks(String slug, int moduleIndex) {
    return _api.getKnowledgeChecks(slug, moduleIndex);
  }

  Future<Response> answerKnowledgeCheck(
    String slug,
    int moduleIndex,
    int checkId,
    String answer,
  ) {
    return _api.answerKnowledgeCheck(slug, moduleIndex, checkId, answer);
  }

  Future<Response> completeStep(String slug, int moduleIndex, String step) {
    return _api.completeStep(slug, moduleIndex, step);
  }

  Future<Response> acknowledge(String slug) {
    return _api.acknowledge(slug);
  }

    Future<Response> getNextSteps({String? course}) {
    return _api.getNextSteps(course: course);
  }
}