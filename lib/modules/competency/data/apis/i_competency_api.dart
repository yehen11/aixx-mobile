import 'package:dio/dio.dart';

/// Competency profile API, per AIXX-Mobile-API-Complete-List.docx
/// (3 Dec 2026), section 11.
///
/// Paths are relative to the base URL, which already ends in /api, so they
/// never start with /api. The method returns the raw dio Response; the
/// provider parses it with CourseCompetencyProfile.fromJson.
///
/// Needs a learner token. ApiClient adds it.
abstract class ICompetencyApi {
  /// GET /me/competency-profile
  /// One profile per course: overall score, assessed and total areas,
  /// strengths, development areas and the list of areas.
  /// Response: {success, count, data: [ ... ]}
  Future<Response> getProfile();
}