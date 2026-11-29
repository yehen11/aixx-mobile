/// Learner progress through one module's steps.
/// Shared by:
///   GET  /courses/{slug}/modules/{i}/lesson            -> data.steps (null without a token)
///   POST /courses/{slug}/modules/{i}/steps/{step}/complete -> data
/// Keys follow Load-Control-Mobile-API-Samples.docx exactly.

/// Step names the backend uses. Only learn, check, scenario and review can be
/// completed from the app. 'assess' completes itself when the module quiz is
/// passed, so never POST it.
class ModuleStep {
  static const String learn = 'learn';
  static const String check = 'check';
  static const String scenario = 'scenario';
  static const String review = 'review';
  static const String assess = 'assess';

  /// Display order of the learner journey.
  static const List<String> order = [learn, check, scenario, review, assess];

  /// Steps the app is allowed to complete with POST .../steps/{step}/complete.
  static const List<String> completableByApp = [learn, check, scenario, review];

  static String label(String step) {
    switch (step) {
      case learn:
        return 'Learn';
      case check:
        return 'Knowledge check';
      case scenario:
        return 'Scenario';
      case review:
        return 'Review';
      case assess:
        return 'Module quiz';
      default:
        return step;
    }
  }
}

class ModuleStepItemModel {
  final String step;
  final bool completed;
  final DateTime? completedAt;

  const ModuleStepItemModel({
    required this.step,
    required this.completed,
    this.completedAt,
  });

  factory ModuleStepItemModel.fromJson(Map<String, dynamic> json) {
    return ModuleStepItemModel(
      step: (json['step'] ?? '') as String,
      completed: (json['completed'] ?? false) as bool,
      completedAt:
          DateTime.tryParse((json['completed_at'] ?? '') as String)?.toLocal(),
    );
  }
}

class ModuleStepsModel {
  final List<ModuleStepItemModel> items;

  /// The step the learner should do next. Use it to guide the order only:
  /// the backend does not block pages. Null/empty is possible once the module
  /// is completed, so always handle it.
  final String? nextStep;
  final bool moduleCompleted;

  const ModuleStepsModel({
    required this.items,
    required this.nextStep,
    required this.moduleCompleted,
  });

  bool isCompleted(String step) {
    for (final i in items) {
      if (i.step == step) return i.completed;
    }
    return false;
  }

  /// Works on the unwrapped `data` object of /steps/{step}/complete and on
  /// lesson `data.steps`.
  factory ModuleStepsModel.fromJson(Map<String, dynamic> json) {
    final rawNext = json['next_step'] as String?;
    return ModuleStepsModel(
      items: (json['items'] as List? ?? const [])
          .map((e) => ModuleStepItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextStep: (rawNext == null || rawNext.isEmpty) ? null : rawNext,
      moduleCompleted: (json['module_completed'] ?? false) as bool,
    );
  }
}