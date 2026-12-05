/// Models for the learner's competency profile.
///
/// Source: AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 11:
///   GET me/competency-profile  ->  {success, count, data: [ one per course ]}
///
/// The doc sample only shows the status "strength" and an empty
/// development_areas list, so the other status values and the shape of
/// development_areas items are not known. Both are parsed defensively: the
/// status stays a plain string, and development_areas accepts plain strings
/// or objects with an `area` name.

int? _asInt(dynamic v) => v is num ? v.toInt() : null;

double? _asDouble(dynamic v) => v is num ? v.toDouble() : null;

/// A list of area names. Items may be strings, or objects with an `area` key.
List<String> _areaNames(dynamic raw) {
  if (raw is! List) return const [];

  final names = <String>[];
  for (final item in raw) {
    if (item is String) {
      names.add(item);
    } else if (item is Map && item['area'] is String) {
      names.add(item['area'] as String);
    }
  }
  return names;
}

/// One competency area of a course, for example "Role Awareness".
class CompetencyArea {
  final String area;
  final String? description;

  /// Null when the area has not been assessed yet (assumed; the sample only
  /// shows scores).
  final double? score;

  /// As sent by the server. The sample shows "strength".
  final String status;

  /// How many answered questions this score is based on.
  final int evidenceCount;

  const CompetencyArea({
    required this.area,
    required this.description,
    required this.score,
    required this.status,
    required this.evidenceCount,
  });

  factory CompetencyArea.fromJson(Map<String, dynamic> json) {
    return CompetencyArea(
      area: json['area'] as String? ?? '',
      description: json['description'] as String?,
      score: _asDouble(json['score']),
      status: json['status'] as String? ?? '',
      evidenceCount: _asInt(json['evidence_count']) ?? 0,
    );
  }
}

/// The competency profile of one course.
class CourseCompetencyProfile {
  final int courseId;
  final String courseSlug;
  final String courseName;

  /// Null before anything is assessed (assumed).
  final double? overallScore;
  final int assessedAreas;
  final int totalAreas;

  /// Names of the areas the server marks as strengths.
  final List<String> strengths;

  /// Names of the areas that need more learning.
  final List<String> developmentAreas;
  final List<CompetencyArea> areas;

  const CourseCompetencyProfile({
    required this.courseId,
    required this.courseSlug,
    required this.courseName,
    required this.overallScore,
    required this.assessedAreas,
    required this.totalAreas,
    required this.strengths,
    required this.developmentAreas,
    required this.areas,
  });

  factory CourseCompetencyProfile.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] as Map?)?.cast<String, dynamic>() ?? {};

    return CourseCompetencyProfile(
      courseId: _asInt(course['id']) ?? 0,
      courseSlug: course['slug'] as String? ?? '',
      courseName: course['name'] as String? ?? '',
      overallScore: _asDouble(json['overall_score']),
      assessedAreas: _asInt(json['assessed_areas']) ?? 0,
      totalAreas: _asInt(json['total_areas']) ?? 0,
      strengths: _areaNames(json['strengths']),
      developmentAreas: _areaNames(json['development_areas']),
      areas: (json['areas'] as List? ?? const [])
          .whereType<Map>()
          .map((a) => CompetencyArea.fromJson(Map<String, dynamic>.from(a)))
          .toList(),
    );
  }
}