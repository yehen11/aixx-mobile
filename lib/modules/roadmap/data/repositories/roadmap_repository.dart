import 'package:dio/dio.dart';

import '../apis/i_roadmap_api.dart';

/// Thin pass-through to the API, like CurriculumRepository.
/// Returns raw dio Responses; the provider parses them.
class RoadmapRepository {
  final IRoadmapApi _api;

  RoadmapRepository(this._api);

  Future<Response> getDestinations() {
    return _api.getDestinations();
  }

  Future<Response> getRoadmap() {
    return _api.getRoadmap();
  }

  Future<Response> createRoadmap(String destination, num hoursPerWeek) {
    return _api.createRoadmap(destination, hoursPerWeek);
  }

  Future<Response> updateLoad(num hoursPerWeek) {
    return _api.updateLoad(hoursPerWeek);
  }

  Future<Response> deleteRoadmap() {
    return _api.deleteRoadmap();
  }
}