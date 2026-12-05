import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../modules/competency/data/apis/competency_api.dart';
import '../../modules/competency/data/apis/i_competency_api.dart';
import '../../modules/competency/data/apis/mock_competency_api.dart';
import '../../modules/competency/data/repositories/competency_repository.dart';
import '../../modules/competency/model/competency_profile_model.dart';

final competencyApiProvider = Provider<ICompetencyApi>((ref) {
  if (useTestMode) {
    return MockCompetencyApi();
  }

  return CompetencyApi();
});

final competencyRepositoryProvider = Provider<CompetencyRepository>((ref) {
  return CompetencyRepository(ref.read(competencyApiProvider));
});

/// The learner's competency profile: one entry per course. An empty list
/// means nothing has been assessed yet.
///
/// The provider is autoDispose, so it loads fresh each time the screen
/// opens and never shows results from before a new quiz or exam. Errors are
/// thrown; show them with curriculumErrorMessage(error).
final competencyProfileProvider =
    FutureProvider.autoDispose<List<CourseCompetencyProfile>>((ref) async {
  final response = await ref.read(competencyRepositoryProvider).getProfile();

  final body = response.data as Map<String, dynamic>;
  final items = body['data'] as List? ?? const [];

  return items
      .whereType<Map>()
      .map((item) =>
          CourseCompetencyProfile.fromJson(Map<String, dynamic>.from(item)))
      .toList();
});