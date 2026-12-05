import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../modules/roadmap/data/apis/i_roadmap_api.dart';
import '../../modules/roadmap/data/apis/mock_roadmap_api.dart';
import '../../modules/roadmap/data/apis/roadmap_api.dart';
import '../../modules/roadmap/data/repositories/roadmap_repository.dart';
import '../../modules/roadmap/model/roadmap_model.dart';

final roadmapApiProvider = Provider<IRoadmapApi>((ref) {
  if (useTestMode) {
    return MockRoadmapApi();
  }

  return RoadmapApi();
});

final roadmapRepositoryProvider = Provider<RoadmapRepository>((ref) {
  return RoadmapRepository(ref.read(roadmapApiProvider));
});

/// The goals a learner can pick for a roadmap (GET roadmap/destinations).
final roadmapDestinationsProvider =
    FutureProvider.autoDispose<List<RoadmapDestination>>((ref) async {
  final response = await ref.read(roadmapRepositoryProvider).getDestinations();

  final body = response.data as Map<String, dynamic>;
  final items = body['data'] as List? ?? const [];

  return items
      .whereType<Map>()
      .map((d) => RoadmapDestination.fromJson(Map<String, dynamic>.from(d)))
      .toList();
});

/// Reads `data` of a roadmap response. Null when the response has no roadmap.
StudyRoadmap? _parseRoadmap(Response response) {
  final body = response.data as Map<String, dynamic>;
  final data = body['data'];

  if (data is! Map) return null;

  return StudyRoadmap.fromJson(Map<String, dynamic>.from(data));
}

/// The learner's roadmap, or null when they do not have one yet.
///
/// "No roadmap" is a 404 or `data: null` on GET roadmap. The doc does not say
/// which, so both are treated as "no roadmap". This applies to this one
/// endpoint only; any other error is thrown (show it with
/// curriculumErrorMessage(error)).
///
/// create, changeHours and delete throw on failure and leave the state as it
/// was, so the screen can show the error and the learner keeps what they had.
class RoadmapNotifier extends AutoDisposeAsyncNotifier<StudyRoadmap?> {
  @override
  Future<StudyRoadmap?> build() async {
    try {
      final response = await ref.read(roadmapRepositoryProvider).getRoadmap();
      return _parseRoadmap(response);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// POST roadmap. [destination] is text matched by the server (the doc
  /// example is "load control"); the app sends the picked destination's name.
  Future<StudyRoadmap> create(String destination, num hoursPerWeek) async {
    final response = await ref
        .read(roadmapRepositoryProvider)
        .createRoadmap(destination, hoursPerWeek);

    final roadmap = _parseRoadmap(response);
    if (roadmap == null) {
      throw StateError('The server did not return the new roadmap.');
    }

    state = AsyncData(roadmap);
    return roadmap;
  }

  /// PATCH roadmap/load.
  Future<StudyRoadmap> changeHours(num hoursPerWeek) async {
    final response =
        await ref.read(roadmapRepositoryProvider).updateLoad(hoursPerWeek);

    final roadmap = _parseRoadmap(response);
    if (roadmap == null) {
      throw StateError('The server did not return the updated roadmap.');
    }

    state = AsyncData(roadmap);
    return roadmap;
  }

  /// DELETE roadmap. Afterwards the state is "no roadmap".
  Future<void> delete() async {
    await ref.read(roadmapRepositoryProvider).deleteRoadmap();

    state = const AsyncData(null);
  }
}

final roadmapProvider =
    AsyncNotifierProvider.autoDispose<RoadmapNotifier, StudyRoadmap?>(
  RoadmapNotifier.new,
);