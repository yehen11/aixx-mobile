import 'package:dio/dio.dart';

import 'i_curriculum_api.dart';

/// Mock of the structured curriculum API. Shapes follow
/// Load-Control-Mobile-API-Samples.docx. The text content is MOCK data.
///
/// Behaviour you can test:
/// - Only the slug 'aircraft-load-control-level-1' is "structured". Any other
///   slug answers 404 "No structured curriculum for this course." so you can
///   test the fallback to the old flow.
/// - The curriculum lists 3 modules. Modules 1 and 2 have a lesson. Module 3
///   answers 404 "No structured lesson for this module."
/// - Progress is kept in memory while the app runs (acknowledgement, answers,
///   completed steps). Call MockCurriculumApi.reset() or restart the app to
///   start clean.
/// - The 'check' step answers 422 until every knowledge check is answered,
///   'assess' answers 422 (it completes by passing the module quiz, which
///   this mock does not simulate), and next_step moves forward as steps are
///   completed.
///
/// Error message texts for the validation cases (empty or too long answer,
/// unknown module) are assumed: don't depend on them in the UI.
class MockCurriculumApi implements ICurriculumApi {
  static const String _slug = 'aircraft-load-control-level-1';
  static const String _courseName =
      'Level 1 Certificate in Aircraft Load Control Fundamentals';
  static const String _version = '1.0';
  static const String _effectiveDate = '2026-11-17';
  static const String _boundary =
      'This course is educational and non-aircraft-specific; it does not '
      'qualify or authorise a learner to perform live aircraft load control.';
  static const List<String> _stepOrder = [
    'learn',
    'check',
    'scenario',
    'review',
    'assess',
  ];

  // ---------------------------------------------------------------------------
  // In-memory learner state
  // ---------------------------------------------------------------------------
  static bool _acknowledged = false;
  static String? _acknowledgedAt;
  static final Map<int, String> _answers = {}; // check id -> answer
  static final Map<int, Map<String, String>> _stepDone = {}; // module -> step -> time

  static void reset() {
    _acknowledged = false;
    _acknowledgedAt = null;
    _answers.clear();
    _stepDone.clear();
  }

  // ---------------------------------------------------------------------------
  // Static mock content
  // ---------------------------------------------------------------------------
  static const List<Map<String, dynamic>> _modules = [
    {
      'module_index': 1,
      'title': 'The Load Control Role and the Airport/Airline Ecosystem',
      'study_time':
          'Approximately 1.5-2.5 hours, depending on learner background',
      'competency_area': 'Role Awareness',
      'objectives': [
        'Describe the purpose of load control.',
        'Identify the main airport and airline teams that exchange information with load control.',
      ],
    },
    {
      'module_index': 2,
      'title': 'Foundations of Flight, Mass and Balance',
      'study_time': 'Approximately 2-3 hours',
      'competency_area': 'Mass & Balance Concepts',
      'objectives': [
        'Explain why aircraft mass matters for safe flight.',
        'Describe in simple terms why the distribution of mass matters.',
      ],
    },
    {
      'module_index': 3,
      'title': 'Loading Principles (mock, no lesson)',
      'study_time': 'Approximately 2-3 hours',
      'competency_area': 'Loading Principles',
      'objectives': [
        'Mock module without a structured lesson, to test the 404 case.',
      ],
    },
  ];

  static const Map<int, Map<String, dynamic>> _lessons = {
    1: {
      'cards': [
        {
          'index': 1,
          'heading': 'Why load control exists',
          'body':
              'Aircraft do not depart safely simply because all passengers and bags have arrived. '
                  'Load control brings the information together so the final load picture can be checked before departure.',
          'type': 'text',
        },
        {
          'index': 2,
          'heading': 'Where load control sits in the operation',
          'body':
              'Load control usually sits between several functions: passenger services, baggage, cargo, ramp, '
                  'operations and flight crew. Each one provides part of the information.',
          'type': 'text',
        },
        {
          'index': 3,
          'heading': 'Operational boundary',
          'body':
              'No aircraft-specific live calculations or operator-specific procedural authorisation. '
                  'This course is educational and non-aircraft-specific.',
          'type': 'warning',
        },
      ],
      'terminology': [
        'Load control',
        'Ground handling',
        'Turnaround',
        'Flight crew',
        'Ramp',
      ],
      'scenarios': [
        {
          'title': 'Scenario 1',
          'description':
              'Process map showing Passenger Services, Baggage, Cargo, Ramp, Operations and Flight Crew '
                  'feeding or receiving information through a central Load Control node.',
          'image_url': null,
        },
        {
          'title': 'Scenario 2',
          'description':
              'Split-screen scenario: local station load-control desk on the left and a centralised '
                  'remote load-control centre on the right.',
          'image_url': null,
        },
      ],
      'summary': [
        'Aircraft do not depart safely simply because all passengers and bags have arrived.',
        'Load control brings together information from many teams.',
        'Conflicting data must be resolved before the load picture is used.',
      ],
    },
    2: {
      'cards': [
        {
          'index': 1,
          'heading': 'Why mass matters',
          'body':
              'The mass of an aircraft affects how it performs. Knowing the mass is the first step in safe planning.',
          'type': 'text',
        },
        {
          'index': 2,
          'heading': 'Why balance matters',
          'body':
              'Where the mass is placed matters as well as how much there is. This module explains the idea in simple terms.',
          'type': 'text',
        },
        {
          'index': 3,
          'heading': 'Operational boundary',
          'body':
              'No aircraft-specific live calculations or operator-specific procedural authorisation.',
          'type': 'warning',
        },
      ],
      'terminology': ['Mass', 'Balance', 'Centre of gravity'],
      'scenarios': [
        {
          'title': 'Scenario 1',
          'description':
              'A simple diagram comparing a well-balanced load with a load concentrated at one end.',
          'image_url': null,
        },
      ],
      'summary': [
        'Mass affects how an aircraft performs.',
        'The distribution of mass matters as well as the total.',
      ],
    },
  };

  static const Map<int, List<Map<String, dynamic>>> _checkBank = {
    1: [
      {
        'id': 201,
        'number': 1,
        'question': 'Why does load control depend on many other teams?',
        'suggested_answer':
            'Because the final load picture is built from information generated across passenger, baggage, cargo, ramp and operations activities.',
      },
      {
        'id': 202,
        'number': 2,
        'question': 'What should happen if two operational data sources conflict?',
        'suggested_answer':
            'The conflict should be identified and resolved with the responsible team before the information is used.',
      },
      {
        'id': 203,
        'number': 3,
        'question': 'Name one team that sends information to load control.',
        'suggested_answer':
            'For example passenger services, baggage, cargo, ramp or operations.',
      },
    ],
    2: [
      {
        'id': 211,
        'number': 1,
        'question': 'Why does aircraft mass matter?',
        'suggested_answer':
            'Because it affects aircraft performance and safe flight planning.',
      },
      {
        'id': 212,
        'number': 2,
        'question': 'Why does the position of the load matter?',
        'suggested_answer':
            'Because the distribution of mass affects the balance of the aircraft, not only its total mass.',
      },
    ],
  };

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  Future<void> _delay([int ms = 350]) =>
      Future.delayed(Duration(milliseconds: ms));

  Response _ok(String path, Map<String, dynamic> body) => Response(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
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

  void _requireStructuredCourse(String slug, String path) {
    if (slug != _slug) {
      throw _fail(path, 404, 'No structured curriculum for this course.');
    }
  }

  void _requireLesson(String slug, int moduleIndex, String path) {
    _requireStructuredCourse(slug, path);
    if (!_lessons.containsKey(moduleIndex)) {
      throw _fail(path, 404, 'No structured lesson for this module.');
    }
  }

  Map<String, dynamic> _moduleMeta(int moduleIndex) =>
      _modules.firstWhere((m) => m['module_index'] == moduleIndex);

  Map<String, dynamic> _stepsJson(int moduleIndex) {
    final done = _stepDone[moduleIndex] ?? const <String, String>{};
    String? next;
    final items = <Map<String, dynamic>>[];
    for (final step in _stepOrder) {
      final at = done[step];
      items.add({'step': step, 'completed': at != null, 'completed_at': at});
      if (at == null) next ??= step;
    }
    return {'items': items, 'next_step': next, 'module_completed': next == null};
  }

  int _answeredCount(int moduleIndex) {
    final checks = _checkBank[moduleIndex] ?? const [];
    return checks.where((c) => _answers.containsKey(c['id'])).length;
  }

  // ---------------------------------------------------------------------------
  // ICurriculumApi
  // ---------------------------------------------------------------------------
  @override
  Future<Response> getCurriculum(String slug, {String? lang}) async {
    await _delay();
    final path = '/courses/$slug/curriculum';
    _requireStructuredCourse(slug, path);

    return _ok(path, {
      'success': true,
      'data': {
        'course': {
          'id': 14,
          'name': _courseName,
          'slug': _slug,
          'duration': 'Approximately 24-30 hours',
        },
        'lang': 'en',
        'pathway': {
          'slug': 'aircraft-load-control',
          'name': 'Aircraft Load Control Professional Development Pathway',
          'level': 1,
          'level_name': 'Level 1 - Foundation Certificate',
        },
        'target_learner':
            'Aspiring aircraft load-control personnel and airport/airline staff seeking foundation knowledge',
        'delivery':
            'Self-paced digital learning with images, scenarios, knowledge checks and dynamic MCQs',
        'outcomes': [
          'Explain the purpose of aircraft load control and its role in safe operations.',
          'Describe in simple terms why mass and balance matter.',
        ],
        'competency_areas': [
          {
            'area': 'Role Awareness',
            'description': 'Understanding of load control purpose and interfaces',
          },
          {
            'area': 'Mass & Balance Concepts',
            'description':
                'Conceptual understanding of why mass and distribution matter',
          },
          {
            'area': 'Terminology',
            'description': 'Recognition and correct use of controlled language',
          },
        ],
        'boundary_statement': _boundary,
        'safety_boundary':
            'This curriculum is designed for education, professional development and preparation for further approved training.',
        'version': _version,
        'effective_date': _effectiveDate,
        'acknowledgement': {
          'required': true,
          'acknowledged': _acknowledged,
          'acknowledged_at': _acknowledgedAt,
        },
        'modules': [
          for (final m in _modules) {...m, 'passed': false, 'best_score': null},
        ],
      },
    });
  }

  @override
  Future<Response> getLesson(String slug, int moduleIndex, {String? lang}) async {
    await _delay();
    final path = '/courses/$slug/modules/$moduleIndex/lesson';
    _requireLesson(slug, moduleIndex, path);

    final meta = _moduleMeta(moduleIndex);
    final lesson = _lessons[moduleIndex]!;
    final checks = _checkBank[moduleIndex] ?? const [];

    return _ok(path, {
      'success': true,
      'data': {
        'course_slug': _slug,
        'course_name': _courseName,
        'module_index': moduleIndex,
        'title': meta['title'],
        'lang': 'en',
        'study_time': meta['study_time'],
        'competency_area': meta['competency_area'],
        'version': _version,
        'effective_date': _effectiveDate,
        'assessment_approach':
            'Knowledge checks + mapped MCQs + competency update',
        'operational_boundary':
            'No aircraft-specific live calculations or operator-specific procedural authorisation',
        'objectives': meta['objectives'],
        'cards': lesson['cards'],
        'terminology': lesson['terminology'],
        'scenarios': lesson['scenarios'],
        'knowledge_checks_count': checks.length,
        'summary': lesson['summary'],
        'steps': _stepsJson(moduleIndex),
        'quiz_url': '/api/courses/$_slug/modules/$moduleIndex',
        'previous_module': moduleIndex > 1 ? moduleIndex - 1 : null,
        'next_module': moduleIndex < _modules.length ? moduleIndex + 1 : null,
      },
    });
  }

  @override
  Future<Response> getKnowledgeChecks(String slug, int moduleIndex) async {
    await _delay();
    final path = '/courses/$slug/modules/$moduleIndex/knowledge-checks';
    _requireLesson(slug, moduleIndex, path);

    final meta = _moduleMeta(moduleIndex);
    final checks = _checkBank[moduleIndex] ?? const [];

    return _ok(path, {
      'success': true,
      'data': {
        'course_slug': _slug,
        'course_name': _courseName,
        'module_index': moduleIndex,
        'title': meta['title'],
        'lang': 'en',
        'study_time': meta['study_time'],
        'competency_area': meta['competency_area'],
        'version': _version,
        'effective_date': _effectiveDate,
        'answered_count': _answeredCount(moduleIndex),
        'total': checks.length,
        'checks': [
          for (final c in checks)
            {
              'id': c['id'],
              'number': c['number'],
              'question': c['question'],
              'answered': _answers.containsKey(c['id']),
              'your_answer': _answers[c['id']],
              // Only returned after the learner has answered that check.
              'suggested_answer':
                  _answers.containsKey(c['id']) ? c['suggested_answer'] : null,
            },
        ],
      },
    });
  }

  @override
  Future<Response> answerKnowledgeCheck(
    String slug,
    int moduleIndex,
    int checkId,
    String answer,
  ) async {
    await _delay(300);
    final path =
        '/courses/$slug/modules/$moduleIndex/knowledge-checks/$checkId/answer';
    _requireLesson(slug, moduleIndex, path);

    final checks = _checkBank[moduleIndex] ?? const [];
    final matches = checks.where((c) => c['id'] == checkId).toList();
    if (matches.isEmpty) {
      throw _fail(path, 404, 'Knowledge check not found.');
    }

    final text = answer.trim();
    if (text.isEmpty) {
      throw _fail(path, 422, 'The answer field is required.');
    }
    if (text.length > 2000) {
      throw _fail(path, 422, 'The answer must not be greater than 2000 characters.');
    }

    _answers[checkId] = text;
    final answered = _answeredCount(moduleIndex);

    return _ok(path, {
      'success': true,
      'data': {
        'id': checkId,
        'question': matches.first['question'],
        'your_answer': text,
        'suggested_answer': matches.first['suggested_answer'],
        'answered_count': answered,
        'total': checks.length,
        'all_answered': answered >= checks.length,
      },
    });
  }

  @override
  Future<Response> completeStep(String slug, int moduleIndex, String step) async {
    await _delay(300);
    final path = '/courses/$slug/modules/$moduleIndex/steps/$step/complete';
    _requireLesson(slug, moduleIndex, path);

    if (step == 'assess') {
      throw _fail(path, 422, 'The assess step completes when the module quiz is passed.');
    }
    if (!_stepOrder.contains(step)) {
      throw _fail(path, 422,
          'Unknown step. Use one of: learn, check, scenario, review, assess.');
    }
    if (step == 'check') {
      final total = (_checkBank[moduleIndex] ?? const []).length;
      final answered = _answeredCount(moduleIndex);
      if (answered < total) {
        throw _fail(path, 422, 'Answer all knowledge checks first ($answered/$total).');
      }
    }

    _stepDone.putIfAbsent(moduleIndex, () => {})[step] ??=
        DateTime.now().toUtc().toIso8601String();

    return _ok(path, {'success': true, 'data': _stepsJson(moduleIndex)});
  }

  @override
  Future<Response> acknowledge(String slug) async {
    await _delay(300);
    final path = '/courses/$slug/acknowledge';
    _requireStructuredCourse(slug, path);

    _acknowledged = true;
    _acknowledgedAt = DateTime.now().toUtc().toIso8601String();

    return _ok(path, {
      'success': true,
      'message': 'Training boundary acknowledged.',
      'data': {
        'course_slug': _slug,
        'version': _version,
        'acknowledged_at': _acknowledgedAt,
        'boundary_statement': _boundary,
      },
    });
  }

    @override
  Future<Response> getNextSteps({String? course}) async {
    await _delay();
    const path = '/me/next-steps';
    final courseJson = {'id': 14, 'name': _courseName, 'slug': _slug};

    return _ok(path, {
      'success': true,
      'count': 3,
      'data': [
        {
          'type': 'continue_module',
          'title': 'Continue Module 1: ${_modules.first['title']}',
          'course': courseJson,
          'module_index': 1,
          'url': '/api/courses/$_slug/modules/1/lesson',
        },
        {
          'type': 'revise',
          'title': 'Revise Terminology',
          'course': courseJson,
          'competency_area': 'Terminology',
          'module_indexes': [2],
        },
        {
          'type': 'next_level_coming_soon',
          'title': 'Level 2 is coming soon',
          'course': courseJson,
        },
      ],
      'reminder':
          'Course completion builds foundation knowledge only. Live operational '
              'work still requires employer-specific training, approved data, '
              'supervised competency assessment and authorisation.',
    });
  }
}