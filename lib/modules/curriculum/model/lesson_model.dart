import 'package:aixx/modules/curriculum/model/module_steps_model.dart';

/// GET /courses/{slug}/modules/{i}/lesson
/// Keys follow Load-Control-Mobile-API-Samples.docx exactly.
///
/// The lesson response already contains the terminology, scenarios and
/// summary of the module, so the app can build the Key terms, Scenarios and
/// Summary screens from this one model (no extra calls needed).

class LessonCardModel {
  final int index;
  final String heading;
  final String body;

  /// 'text' or 'warning' (per the samples doc).
  final String type;

  const LessonCardModel({
    required this.index,
    required this.heading,
    required this.body,
    required this.type,
  });

  bool get isWarning => type == 'warning';

  factory LessonCardModel.fromJson(Map<String, dynamic> json) {
    return LessonCardModel(
      index: (json['index'] as num?)?.toInt() ?? 0,
      heading: (json['heading'] ?? '') as String,
      body: (json['body'] ?? '') as String,
      type: (json['type'] ?? 'text') as String,
    );
  }
}

class LessonScenarioModel {
  final String title;
  final String description;

  /// Can be null: show a placeholder.
  final String? imageUrl;

  const LessonScenarioModel({
    required this.title,
    required this.description,
    this.imageUrl,
  });

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  factory LessonScenarioModel.fromJson(Map<String, dynamic> json) {
    return LessonScenarioModel(
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      imageUrl: json['image_url'] as String?,
    );
  }
}

class LessonModel {
  final String courseSlug;
  final String courseName;
  final int moduleIndex;
  final String title;
  final String lang;
  final String studyTime;
  final String competencyArea;
  final String version;
  final DateTime? effectiveDate;
  final String assessmentApproach;
  final String operationalBoundary;
  final List<String> objectives;
  final List<LessonCardModel> cards;
  final List<String> terminology;
  final List<LessonScenarioModel> scenarios;
  final int knowledgeChecksCount;
  final List<String> summary;

  /// Null when no token is sent.
  final ModuleStepsModel? steps;

  /// Path from the API. It starts with /api, so never use it as a Dio path.
  final String quizUrl;

  /// Null on the first / last module.
  final int? previousModule;
  final int? nextModule;

  const LessonModel({
    required this.courseSlug,
    required this.courseName,
    required this.moduleIndex,
    required this.title,
    required this.lang,
    required this.studyTime,
    required this.competencyArea,
    required this.version,
    required this.effectiveDate,
    required this.assessmentApproach,
    required this.operationalBoundary,
    required this.objectives,
    required this.cards,
    required this.terminology,
    required this.scenarios,
    required this.knowledgeChecksCount,
    required this.summary,
    required this.steps,
    required this.quizUrl,
    required this.previousModule,
    required this.nextModule,
  });

  /// Returns a copy with new steps, e.g. after POST .../steps/{step}/complete.
  LessonModel withSteps(ModuleStepsModel newSteps) {
    return LessonModel(
      courseSlug: courseSlug,
      courseName: courseName,
      moduleIndex: moduleIndex,
      title: title,
      lang: lang,
      studyTime: studyTime,
      competencyArea: competencyArea,
      version: version,
      effectiveDate: effectiveDate,
      assessmentApproach: assessmentApproach,
      operationalBoundary: operationalBoundary,
      objectives: objectives,
      cards: cards,
      terminology: terminology,
      scenarios: scenarios,
      knowledgeChecksCount: knowledgeChecksCount,
      summary: summary,
      steps: newSteps,
      quizUrl: quizUrl,
      previousModule: previousModule,
      nextModule: nextModule,
    );
  }

  /// Works on the unwrapped `data` object of the lesson response.
  factory LessonModel.fromJson(Map<String, dynamic> json) {
    final stepsJson = json['steps'] as Map<String, dynamic>?;

    return LessonModel(
      courseSlug: (json['course_slug'] ?? '') as String,
      courseName: (json['course_name'] ?? '') as String,
      moduleIndex: (json['module_index'] as num).toInt(),
      title: (json['title'] ?? '') as String,
      lang: (json['lang'] ?? 'en') as String,
      studyTime: (json['study_time'] ?? '') as String,
      competencyArea: (json['competency_area'] ?? '') as String,
      version: (json['version'] ?? '') as String,
      effectiveDate:
          DateTime.tryParse((json['effective_date'] ?? '') as String),
      assessmentApproach: (json['assessment_approach'] ?? '') as String,
      operationalBoundary: (json['operational_boundary'] ?? '') as String,
      objectives: (json['objectives'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      cards: (json['cards'] as List? ?? const [])
          .map((e) => LessonCardModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      terminology: (json['terminology'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      scenarios: (json['scenarios'] as List? ?? const [])
          .map((e) => LessonScenarioModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      knowledgeChecksCount:
          (json['knowledge_checks_count'] as num?)?.toInt() ?? 0,
      summary: (json['summary'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      steps: stepsJson == null ? null : ModuleStepsModel.fromJson(stepsJson),
      quizUrl: (json['quiz_url'] ?? '') as String,
      previousModule: (json['previous_module'] as num?)?.toInt(),
      nextModule: (json['next_module'] as num?)?.toInt(),
    );
  }
}