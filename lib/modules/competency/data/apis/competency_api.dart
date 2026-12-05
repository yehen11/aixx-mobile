import 'package:dio/dio.dart';

import '../../../../services/core/api_client.dart';
import 'i_competency_api.dart';

/// Real implementation. Paths are relative to the base URL (which ends in
/// /api), so they never start with /api.
class CompetencyApi implements ICompetencyApi {
  @override
  Future<Response> getProfile() {
    return ApiClient.dio.get('/me/competency-profile');
  }
}