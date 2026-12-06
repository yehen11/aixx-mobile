import 'package:dio/dio.dart';

/// Study roadmap API, per AIXX-Mobile-API-Complete-List.docx (3 Dec 2026),
/// section 10.
///
/// Paths are relative to the base URL, which already ends in /api, so they
/// never start with /api. Every method returns the raw dio Response; the
/// provider parses it with the models in roadmap_model.dart.
///
/// Auth: getDestinations is public. The other four need a learner token,
/// which ApiClient adds.
///
/// The doc has no error samples for these endpoints, and it does not say what
/// GET roadmap returns when the learner has no roadmap yet. Read `message`
/// from an error body when it exists.
abstract class IRoadmapApi {
  /// GET /roadmap/destinations  (public)
  /// {success, count, data: [{id, name, slug, description, courses_count,
  /// modules_count, estimated_hours}]}
  Future<Response> getDestinations();

  /// GET /roadmap
  /// The learner's roadmap: {success, data: {destination, load, progress,
  /// steps, ...}}.
  Future<Response> getRoadmap();

  /// POST /roadmap
  /// Body: `{"destination": "<name or search text>", "hours_per_week": <n>}`
  /// `destination` is text matched to a destination (the sample uses
  /// "load control"), not an id. Answers 201 with the new roadmap.
  Future<Response> createRoadmap(String destination, num hoursPerWeek);

  /// PATCH /roadmap/load
  /// Body: `{"hours_per_week": <n>}`
  /// Returns the roadmap with the new load.
  Future<Response> updateLoad(num hoursPerWeek);

  /// DELETE /roadmap
  /// Answers {success: true, message: "Roadmap removed."}
  Future<Response> deleteRoadmap();
}