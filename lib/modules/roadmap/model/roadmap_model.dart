/// Models for the study roadmap (destination + weekly hours).
///
/// Source: AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 10:
///   GET    roadmap/destinations  (public)
///   GET    roadmap               (my roadmap)
///   POST   roadmap               {destination, hours_per_week}
///   PATCH  roadmap/load          {hours_per_week}
///   DELETE roadmap
///
/// Every sample in the doc shows a roadmap that is already 100% complete:
/// `next` is null, and `week` and `due_date` are null on every module. So the
/// shape of `next`, the module statuses other than "completed", and the
/// week and due_date values of a roadmap in progress are NOT known. This
/// model therefore:
/// - keeps module `status` as a plain string (only "completed" is known),
/// - keeps `week` and `due_date` nullable,
/// - does not parse `next` at all: use [StudyRoadmap.nextModule], which finds
///   the first module that is not completed.

int? _asInt(dynamic v) => v is num ? v.toInt() : null;

double? _asDouble(dynamic v) => v is num ? v.toDouble() : null;

/// A roadmap destination (a goal such as "Aircraft Load Control").
/// The destination inside a roadmap has no counts, so they are nullable.
class RoadmapDestination {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final int? coursesCount;
  final int? modulesCount;
  final int? estimatedHours;

  const RoadmapDestination({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.coursesCount,
    required this.modulesCount,
    required this.estimatedHours,
  });

  factory RoadmapDestination.fromJson(Map<String, dynamic> json) {
    return RoadmapDestination(
      id: _asInt(json['id']) ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      description: json['description'] as String?,
      coursesCount: _asInt(json['courses_count']),
      modulesCount: _asInt(json['modules_count']),
      estimatedHours: _asInt(json['estimated_hours']),
    );
  }
}

/// The weekly study load.
class RoadmapLoad {
  final double hoursPerWeek;
  final double moduleHours;
  final double modulesPerWeek;

  const RoadmapLoad({
    required this.hoursPerWeek,
    required this.moduleHours,
    required this.modulesPerWeek,
  });

  factory RoadmapLoad.fromJson(Map<String, dynamic> json) {
    return RoadmapLoad(
      hoursPerWeek: _asDouble(json['hours_per_week']) ?? 0,
      moduleHours: _asDouble(json['module_hours']) ?? 0,
      modulesPerWeek: _asDouble(json['modules_per_week']) ?? 0,
    );
  }
}

class RoadmapProgress {
  final int totalModules;
  final int completedModules;
  final double percent;
  final int overdueModules;
  final bool onTrack;

  const RoadmapProgress({
    required this.totalModules,
    required this.completedModules,
    required this.percent,
    required this.overdueModules,
    required this.onTrack,
  });

  factory RoadmapProgress.fromJson(Map<String, dynamic> json) {
    return RoadmapProgress(
      totalModules: _asInt(json['total_modules']) ?? 0,
      completedModules: _asInt(json['completed_modules']) ?? 0,
      percent: _asDouble(json['percent']) ?? 0,
      overdueModules: _asInt(json['overdue_modules']) ?? 0,
      onTrack: json['on_track'] as bool? ?? true,
    );
  }
}

/// One module in a roadmap step.
class RoadmapModule {
  final int moduleIndex;
  final String title;

  /// As sent by the server. "completed" is the only value in the doc.
  final String status;

  /// Planned week number and due date. Null in the doc samples (all
  /// completed), so their format for pending modules is unknown. The due
  /// date is kept as the string the server sent.
  final int? week;
  final String? dueDate;
  final double? bestScore;
  final String? completedAt;

  const RoadmapModule({
    required this.moduleIndex,
    required this.title,
    required this.status,
    required this.week,
    required this.dueDate,
    required this.bestScore,
    required this.completedAt,
  });

  bool get isCompleted => status == 'completed';

  factory RoadmapModule.fromJson(Map<String, dynamic> json) {
    return RoadmapModule(
      moduleIndex: _asInt(json['module_index']) ?? 0,
      title: json['title'] as String? ?? '',
      status: json['status'] as String? ?? '',
      week: _asInt(json['week']),
      dueDate: json['due_date'] as String?,
      bestScore: _asDouble(json['best_score']),
      completedAt: json['completed_at'] as String?,
    );
  }
}

/// One course of the roadmap, in order.
class RoadmapStep {
  final int step;
  final int courseId;
  final String courseSlug;
  final String courseName;

  /// As sent by the server. "completed" is the only value in the doc.
  final String status;
  final int completedModules;
  final int totalModules;
  final List<RoadmapModule> modules;

  const RoadmapStep({
    required this.step,
    required this.courseId,
    required this.courseSlug,
    required this.courseName,
    required this.status,
    required this.completedModules,
    required this.totalModules,
    required this.modules,
  });

  factory RoadmapStep.fromJson(Map<String, dynamic> json) {
    final course = (json['course'] as Map?)?.cast<String, dynamic>() ?? {};

    return RoadmapStep(
      step: _asInt(json['step']) ?? 0,
      courseId: _asInt(course['id']) ?? 0,
      courseSlug: course['slug'] as String? ?? '',
      courseName: course['name'] as String? ?? '',
      status: json['status'] as String? ?? '',
      completedModules: _asInt(json['completed_modules']) ?? 0,
      totalModules: _asInt(json['total_modules']) ?? 0,
      // The doc sample contains the text "... 10 more" inside the list;
      // whereType<Map> skips anything that is not an object.
      modules: (json['modules'] as List? ?? const [])
          .whereType<Map>()
          .map((m) => RoadmapModule.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

/// The learner's roadmap: `data` of GET roadmap, POST roadmap and
/// PATCH roadmap/load.
class StudyRoadmap {
  final RoadmapDestination destination;

  /// What the learner typed or picked when creating the roadmap.
  final String? destinationQuery;
  final RoadmapLoad load;
  final String? startDate;
  final int totalWeeks;
  final String? estimatedCompletionDate;
  final RoadmapProgress progress;
  final List<RoadmapStep> steps;

  const StudyRoadmap({
    required this.destination,
    required this.destinationQuery,
    required this.load,
    required this.startDate,
    required this.totalWeeks,
    required this.estimatedCompletionDate,
    required this.progress,
    required this.steps,
  });

  /// The first module that is not completed, with the step it belongs to.
  /// Null when everything is completed. This replaces the server's `next`
  /// field, whose shape is not in the doc.
  ({RoadmapStep step, RoadmapModule module})? get nextModule {
    for (final step in steps) {
      for (final module in step.modules) {
        if (!module.isCompleted) return (step: step, module: module);
      }
    }
    return null;
  }

  factory StudyRoadmap.fromJson(Map<String, dynamic> json) {
    return StudyRoadmap(
      destination: RoadmapDestination.fromJson(
        Map<String, dynamic>.from(json['destination'] as Map? ?? const {}),
      ),
      destinationQuery: json['destination_query'] as String?,
      load: RoadmapLoad.fromJson(
        Map<String, dynamic>.from(json['load'] as Map? ?? const {}),
      ),
      startDate: json['start_date'] as String?,
      totalWeeks: _asInt(json['total_weeks']) ?? 0,
      estimatedCompletionDate: json['estimated_completion_date'] as String?,
      progress: RoadmapProgress.fromJson(
        Map<String, dynamic>.from(json['progress'] as Map? ?? const {}),
      ),
      steps: (json['steps'] as List? ?? const [])
          .whereType<Map>()
          .map((s) => RoadmapStep.fromJson(Map<String, dynamic>.from(s)))
          .toList(),
    );
  }
}