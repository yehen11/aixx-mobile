import 'package:dio/dio.dart';

import '../apis/i_competency_api.dart';



/// Thin pass-through to the API, like CurriculumRepository.
/// Returns the raw dio Response; the provider parses it.
class CompetencyRepository {
  final ICompetencyApi _api;

  CompetencyRepository(this._api);

  Future<Response> getProfile() {
    return _api.getProfile();
  }
}