/// GET /courses/{slug}/curriculum
/// Keys follow Load-Control-Mobile-API-Samples.docx exactly.
/// passed / best_score on a module are null when no token is sent.

class CurriculumPathwayModel {
  final String slug;
  final String name;
  final int level;
  final String levelName;

  const CurriculumPathwayModel({
    required this.slug,
    required this.name,
    required this.level,
    required this.levelName,
  });

  factory CurriculumPathwayModel.fromJson(Map<String, dynamic> json) {
    return CurriculumPathwayModel(
      slug: (json['slug'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      level: (json['level'] as num?)?.toInt() ?? 0,
      levelName: (json['level_name'] ?? '') as String,
    );
  }
}

class CompetencyAreaModel {
  final String area;
  final String description;

  const CompetencyAreaModel({required this.area, required this.description});

  factory CompetencyAreaModel.fromJson(Map<String, dynamic> json) {
    return CompetencyAreaModel(
      area: (json['area'] ?? '') as String,
      description: (json['description'] ?? '') as String,
    );
  }
}

class CurriculumAcknowledgementModel {
  final bool required;
  final bool acknowledged;
  final DateTime? acknowledgedAt;

  const CurriculumAcknowledgementModel({
    required this.required,
    required this.acknowledged,
    this.acknowledgedAt,
  });

  /// True when the learner still has to accept the training boundary
  /// before certification (and the app should show the acknowledgement screen).
  bool get needsAcknowledgement => required && !acknowledged;

  factory CurriculumAcknowledgementModel.fromJson(Map<String, dynamic> json) {
    return CurriculumAcknowledgementModel(
      required: (json['required'] ?? false) as bool,
      acknowledged: (json['acknowledged'] ?? false) as bool,
      acknowledgedAt: DateTime.tryParse(
        (json['acknowledged_at'] ?? '') as String,
      )?.toLocal(),
    );
  }
}

class CurriculumModuleModel {
  final int moduleIndex;
  final String title;
  final String studyTime;
  final String competencyArea;
  final List<String> objectives;

  /// Null when no token is sent.
  final bool? passed;

  /// Null when not attempted yet or no token is sent.
  final double? bestScore;

  const CurriculumModuleModel({
    required this.moduleIndex,
    required this.title,
    required this.studyTime,
    required this.competencyArea,
    required this.objectives,
    this.passed,
    this.bestScore,
  });

  bool get isPassed => passed == true;

  factory CurriculumModuleModel.fromJson(Map<String, dynamic> json) {
    return CurriculumModuleModel(
      moduleIndex: (json['module_index'] as num).toInt(),
      title: (json['title'] ?? '') as String,
      studyTime: (json['study_time'] ?? '') as String,
      competencyArea: (json['competency_area'] ?? '') as String,
      objectives: (json['objectives'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      passed: json['passed'] as bool?,
      bestScore: (json['best_score'] as num?)?.toDouble(),
    );
  }
}

class CurriculumModel {
  final int courseId;
  final String courseName;
  final String courseSlug;
  final String duration;
  final String lang;
  final CurriculumPathwayModel? pathway;
  final String targetLearner;
  final String delivery;
  final List<String> outcomes;
  final List<CompetencyAreaModel> competencyAreas;

  /// Short disclaimer. Always show it; the text comes from the API.
  final String boundaryStatement;
  final String safetyBoundary;
  final String version;
  final DateTime? effectiveDate;
  final CurriculumAcknowledgementModel acknowledgement;
  final List<CurriculumModuleModel> modules;

  const CurriculumModel({
    required this.courseId,
    required this.courseName,
    required this.courseSlug,
    required this.duration,
    required this.lang,
    required this.pathway,
    required this.targetLearner,
    required this.delivery,
    required this.outcomes,
    required this.competencyAreas,
    required this.boundaryStatement,
    required this.safetyBoundary,
    required this.version,
    required this.effectiveDate,
    required this.acknowledgement,
    required this.modules,
  });

  /// Number of modules the learner has passed. Never hard-code 12:
  /// use modules.length as the total.
  int get passedCount => modules.where((m) => m.isPassed).length;

  CurriculumModuleModel? moduleByIndex(int index) {
    for (final m in modules) {
      if (m.moduleIndex == index) return m;
    }
    return null;
  }

  /// Works on the unwrapped `data` object of the curriculum response.
  factory CurriculumModel.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] ?? const {}) as Map<String, dynamic>;
    final pathwayJson = json['pathway'] as Map<String, dynamic>?;
    final ackJson = (json['acknowledgement'] ?? const {}) as Map<String, dynamic>;

    return CurriculumModel(
      courseId: (course['id'] as num?)?.toInt() ?? 0,
      courseName: (course['name'] ?? '') as String,
      courseSlug: (course['slug'] ?? '') as String,
      duration: (course['duration'] ?? '') as String,
      lang: (json['lang'] ?? 'en') as String,
      pathway: pathwayJson == null
          ? null
          : CurriculumPathwayModel.fromJson(pathwayJson),
      targetLearner: (json['target_learner'] ?? '') as String,
      delivery: (json['delivery'] ?? '') as String,
      outcomes: (json['outcomes'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      competencyAreas: (json['competency_areas'] as List? ?? const [])
          .map((e) => CompetencyAreaModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      boundaryStatement: (json['boundary_statement'] ?? '') as String,
      safetyBoundary: (json['safety_boundary'] ?? '') as String,
      version: (json['version'] ?? '') as String,
      effectiveDate:
          DateTime.tryParse((json['effective_date'] ?? '') as String),
      acknowledgement: CurriculumAcknowledgementModel.fromJson(ackJson),
      modules: (json['modules'] as List? ?? const [])
          .map((e) => CurriculumModuleModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}