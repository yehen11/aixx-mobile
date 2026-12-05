import 'package:dio/dio.dart';

import '../../../../services/core/api_client.dart';
import 'i_roadmap_api.dart';

/// Real implementation. Paths are relative to the base URL (which ends in
/// /api), so they never start with /api.
class RoadmapApi implements IRoadmapApi {
  @override
  Future<Response> getDestinations() {
    return ApiClient.dio.get('/roadmap/destinations');
  }

  @override
  Future<Response> getRoadmap() {
    return ApiClient.dio.get('/roadmap');
  }

  @override
  Future<Response> createRoadmap(String destination, num hoursPerWeek) {
    return ApiClient.dio.post(
      '/roadmap',
      data: {
        'destination': destination,
        'hours_per_week': hoursPerWeek,
      },
    );
  }

  @override
  Future<Response> updateLoad(num hoursPerWeek) {
    return ApiClient.dio.patch(
      '/roadmap/load',
      data: {'hours_per_week': hoursPerWeek},
    );
  }

  @override
  Future<Response> deleteRoadmap() {
    return ApiClient.dio.delete('/roadmap');
  }
}