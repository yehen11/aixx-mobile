import 'package:dio/dio.dart';

import '../../../quiz/data/apis/mock_module_quiz_attempt_api.dart';
import 'i_roadmap_api.dart';

/// Mock of the study roadmap API. Shapes follow
/// AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 10.
///
/// The doc samples only show a roadmap that is 100% complete. These parts are
/// MY GUESSES until Theebiga confirms them:
/// - GET roadmap with no roadmap answers 404 {success:false, message}.
/// - Module status "pending" and step status "in_progress".
/// - `week` is the planned week number and `due_date` is "YYYY-MM-DD" for
///   modules that are not completed.
/// - POST roadmap replaces an existing roadmap, and an unknown destination
///   or hours <= 0 answers 422.
///
/// Behaviour you can test:
/// - Two destinations (as in the doc). `destination` is matched by text: the
///   name or slug contains it, or it contains the name (case-insensitive).
/// - The roadmap has 12 modules. Modules 1 and 2 count as completed once you
///   pass their quizzes in MockModuleQuizAttemptApi; the rest are pending.
/// - modules_per_week = hours_per_week / 4 (the doc shows 6 hours -> 1.5).
/// - Changing the hours updates the load, the weeks and the due dates.
/// - Progress is kept in memory while the app runs. Call
///   MockRoadmapApi.reset() or restart the app to start clean.
class MockRoadmapApi implements IRoadmapApi {
  static const int _moduleTotal = 12;
  static const double _moduleHours = 4;

  static const List<Map<String, dynamic>> _destinations = [
    {
      'id': 1,
      'name': 'Aircraft Load Control',
      'slug': 'aircraft-load-control',
      'description':
          'Aircraft load control professional development pathway: load controller, weight and balance, ground operations.',
      'courses_count': 1,
      'modules_count': 12,
      'estimated_hours': 48,
    },
    {
      'id': 2,
      'name': 'Aviation Operations',
      'slug': 'aviation-operations',
      'description': 'Airport and airline operations pathway',
      'courses_count': 1,
      'modules_count': 12,
      'estimated_hours': 48,
    },
  ];

  static const Map<int, String> _titles = {
    1: 'The Load Control Role and the Airport/Airline Ecosystem',
    2: 'Foundations of Flight, Mass and Balance',
  };

  // ---------------------------------------------------------------------------
  // In-memory learner state
  // ---------------------------------------------------------------------------
  static Map<String, dynamic>? _destination;
  static String? _query;
  static double _hoursPerWeek = 0;
  static DateTime? _startDate;

  static void reset() {
    _destination = null;
    _query = null;
    _hoursPerWeek = 0;
    _startDate = null;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  Future<void> _delay([int ms = 350]) =>
      Future.delayed(Duration(milliseconds: ms));

  Response _ok(String path, Map<String, dynamic> body, [int status = 200]) =>
      Response(
        requestOptions: RequestOptions(path: path),
        statusCode: status,
        data: body,
      );

  DioException _fail(String path, int status, String message) {
    final options = RequestOptions(path: path);
    return DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: {'success': false, 'message': message},
      ),
    );
  }

  String _date(DateTime d) => d.toIso8601String().substring(0, 10);

  Map<String, dynamic>? _match(String text) {
    final query = text.trim().toLowerCase();
    if (query.isEmpty) return null;

    for (final d in _destinations) {
      final name = (d['name'] as String).toLowerCase();
      final slug = (d['slug'] as String).toLowerCase();
      if (name.contains(query) || slug.contains(query) || query.contains(name)) {
        return d;
      }
    }
    return null;
  }

  Map<String, dynamic> _roadmapJson() {
    final destination = _destination!;
    final start = _startDate!;
    final modulesPerWeek = _hoursPerWeek / _moduleHours;

    final completed = <int>{
      for (var i = 1; i <= 2; i++)
        if (MockModuleQuizAttemptApi.isModulePassed(i)) i,
    };
    final pendingCount = _moduleTotal - completed.length;

    final totalWeeks =
        pendingCount == 0 ? 0 : (pendingCount / modulesPerWeek).ceil();

    var pendingPosition = 0;
    final modules = <Map<String, dynamic>>[];

    for (var i = 1; i <= _moduleTotal; i++) {
      final title = _titles[i] ?? 'Mock module $i';

      if (completed.contains(i)) {
        modules.add({
          'module_index': i,
          'title': title,
          'status': 'completed',
          'week': null,
          'due_date': null,
          'best_score': 83,
          'completed_at': DateTime.now().toUtc().toIso8601String(),
        });
      } else {
        pendingPosition++;
        final week = (pendingPosition / modulesPerWeek).ceil();
        modules.add({
          'module_index': i,
          'title': title,
          'status': 'pending',
          'week': week,
          'due_date': _date(start.add(Duration(days: week * 7))),
          'best_score': null,
          'completed_at': null,
        });
      }
    }

    return {
      'destination': {
        'id': destination['id'],
        'name': destination['name'],
        'slug': destination['slug'],
        'description': destination['description'],
      },
      'destination_query': _query,
      'load': {
        'hours_per_week': _hoursPerWeek,
        'module_hours': _moduleHours,
        'modules_per_week': modulesPerWeek,
      },
      'start_date': _date(start),
      'total_weeks': totalWeeks,
      'estimated_completion_date': pendingCount == 0
          ? null
          : _date(start.add(Duration(days: totalWeeks * 7))),
      'progress': {
        'total_modules': _moduleTotal,
        'completed_modules': completed.length,
        'percent': (completed.length * 100 / _moduleTotal).round(),
        'overdue_modules': 0,
        'on_track': true,
      },
      'next': null,
      'steps': [
        {
          'step': 1,
          'course': {
            'id': 1,
            'name': 'Level 1 Certificate in Aircraft Load Control Fundamentals',
            'slug': 'aircraft-load-control-level-1',
          },
          'status': pendingCount == 0 ? 'completed' : 'in_progress',
          'completed_modules': completed.length,
          'total_modules': _moduleTotal,
          'modules': modules,
        },
      ],
    };
  }

  void _requireRoadmap(String path) {
    if (_destination == null) {
      throw _fail(path, 404, 'You have no roadmap yet.');
    }
  }

  // ---------------------------------------------------------------------------
  // API
  // ---------------------------------------------------------------------------
  @override
  Future<Response> getDestinations() async {
    await _delay();

    return _ok('/roadmap/destinations', {
      'success': true,
      'count': _destinations.length,
      'data': _destinations,
    });
  }

  @override
  Future<Response> getRoadmap() async {
    await _delay();
    const path = '/roadmap';
    _requireRoadmap(path);

    return _ok(path, {'success': true, 'data': _roadmapJson()});
  }

  @override
  Future<Response> createRoadmap(String destination, num hoursPerWeek) async {
    await _delay(500);
    const path = '/roadmap';

    final match = _match(destination);
    if (match == null) {
      throw _fail(path, 422, 'No matching destination was found.');
    }
    if (hoursPerWeek <= 0) {
      throw _fail(path, 422, 'Hours per week must be more than 0.');
    }

    _destination = match;
    _query = destination;
    _hoursPerWeek = hoursPerWeek.toDouble();
    _startDate = DateTime.now();

    return _ok(path, {'success': true, 'data': _roadmapJson()}, 201);
  }

  @override
  Future<Response> updateLoad(num hoursPerWeek) async {
    await _delay();
    const path = '/roadmap/load';
    _requireRoadmap(path);

    if (hoursPerWeek <= 0) {
      throw _fail(path, 422, 'Hours per week must be more than 0.');
    }

    _hoursPerWeek = hoursPerWeek.toDouble();

    return _ok(path, {'success': true, 'data': _roadmapJson()});
  }

  @override
  Future<Response> deleteRoadmap() async {
    await _delay();
    const path = '/roadmap';
    _requireRoadmap(path);

    reset();

    return _ok(path, {'success': true, 'message': 'Roadmap removed.'});
  }
}