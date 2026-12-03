// GET /me/next-steps  (auth required; optional ?course={slug})
// Keys follow Load-Control-Mobile-API-Samples.docx exactly.
//
// Response: { success, count, data: [ ...items ], reminder }
// Without ?course it returns every structured course the learner has started.
// The item types are listed in NextStepType. The doc only shows two examples
// (continue_module and revise), so every field except type is read defensively.
// The `url` field of an item starts with /api, so it is deliberately not used:
// the app navigates with the course slug and module number instead.

class NextStepType {
  static const String continueModule = 'continue_module';
  static const String certification = 'certification';
  static const String revise = 'revise';
  static const String nextLevel = 'next_level';
  static const String nextLevelComingSoon = 'next_level_coming_soon';
  static const String pathwayComplete = 'pathway_complete';
  static const String startCourse = 'start_course';
}

class NextStepModel {
  final String type;
  final String title;
  final String courseName;
  final String courseSlug;

  /// continue_module: the module to continue.
  final int? moduleIndex;

  /// revise: the modules that cover the weak competency area.
  final List<int> moduleIndexes;

  /// revise: the competency area to revise.
  final String? competencyArea;

  const NextStepModel({
    required this.type,
    required this.title,
    required this.courseName,
    required this.courseSlug,
    this.moduleIndex,
    this.moduleIndexes = const [],
    this.competencyArea,
  });

  /// The module to open when the learner taps the card, if there is one.
  int? get targetModule {
    if (moduleIndex != null) return moduleIndex;
    if (moduleIndexes.isNotEmpty) return moduleIndexes.first;
    return null;
  }

  /// Cards of these types have nothing to open yet.
  bool get isInformational =>
      type == NextStepType.nextLevelComingSoon ||
      type == NextStepType.pathwayComplete;

  factory NextStepModel.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] ?? const {}) as Map<String, dynamic>;

    return NextStepModel(
      type: (json['type'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      courseName: (course['name'] ?? '') as String,
      courseSlug: (course['slug'] ?? '') as String,
      moduleIndex: (json['module_index'] as num?)?.toInt(),
      moduleIndexes: (json['module_indexes'] as List? ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      competencyArea: json['competency_area'] as String?,
    );
  }
}

class NextStepsModel {
  final List<NextStepModel> items;

  /// Operational disclaimer sent by the API. Always show it with the list.
  final String reminder;

  const NextStepsModel({required this.items, required this.reminder});

  /// Works on the WHOLE response body (not only `data`), because `reminder`
  /// sits next to `data`.
  factory NextStepsModel.fromJson(Map<String, dynamic> json) {
    return NextStepsModel(
      items: (json['data'] as List? ?? const [])
          .map((e) => NextStepModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      reminder: (json['reminder'] ?? '') as String,
    );
  }
}