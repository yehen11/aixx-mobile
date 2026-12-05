import 'package:dio/dio.dart';

import 'i_module_quiz_attempt_api.dart';

/// Mock of the attempt-based module quiz API. Shapes follow
/// AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 4.
/// The question text is MOCK data.
///
/// Behaviour you can test:
/// - Only the slug 'aircraft-load-control-level-1' has quizzes. Any other
///   slug answers 404.
/// - Modules 1 and 2 have 6 questions each (pass mark 70, so 5 of 6 passes).
///   Module 3 answers 404 (no quiz), like it has no lesson in the curriculum
///   mock.
/// - Starting while an attempt is open returns the same attempt with
///   `resumed: true` (the mock does not restore earlier selections).
/// - Submitting counts unanswered questions as wrong, lists unknown question
///   ids in `ignored_question_ids`, and answers `already_completed: true`
///   when the attempt was already submitted.
/// - Passing module 1 or 2 returns `next_module` (unlocked); module 3 has no
///   next module. Failing returns the next module as not unlocked.
/// - Progress is kept in memory while the app runs. Call
///   MockModuleQuizAttemptApi.reset() or restart the app to start clean.
///
/// `option_explanations`, `difficulty` and `references` are null/empty, like
/// the server today.
class MockModuleQuizAttemptApi implements IModuleQuizAttemptApi {
  static const String _slug = 'aircraft-load-control-level-1';
  static const String _courseName =
      'Level 1 Certificate in Aircraft Load Control Fundamentals';
  static const int _passMark = 70;
  static const int _moduleCount = 3;

  static const Map<int, String> _moduleTitles = {
    1: 'The Load Control Role and the Airport/Airline Ecosystem',
    2: 'Foundations of Flight, Mass and Balance',
    3: 'Loading Principles (mock, no lesson)',
  };

  // ---------------------------------------------------------------------------
  // In-memory learner state
  // ---------------------------------------------------------------------------
  static int _nextId = 1;
  static final Map<int, Map<String, dynamic>> _attempts = {};
  static final Map<int, Map<String, dynamic>> _progress = {};

  static void reset() {
    _nextId = 1;
    _attempts.clear();
    _progress.clear();
  }

    /// True once the learner has passed the quiz of this module (used by the
  /// certification mock to decide whether the exam can start).
  static bool isModulePassed(int moduleIndex) =>
      _progress[moduleIndex]?['passed'] == true;

  // ---------------------------------------------------------------------------
  // Static mock content
  // ---------------------------------------------------------------------------
  static const Map<int, List<Map<String, dynamic>>> _bank = {
    1: [
      {
        'id': 1,
        'question': 'What is the foundation purpose of aircraft load control? (MOCK)',
        'options': {
          'A': 'To coordinate reliable load information for safe aircraft operation',
          'B': 'To sell additional baggage allowance',
          'C': 'To schedule airport retail staff',
          'D': 'To select the flight route',
        },
        'correct': 'A',
        'explanation':
            'Load control coordinates the information needed for a safe, controlled departure.',
        'tag': 'Role awareness / safety purpose',
      },
      {
        'id': 2,
        'question': 'Why does load control communicate with ramp and baggage teams? (MOCK)',
        'options': {
          'A': 'Each team provides part of the operational load picture',
          'B': 'Load control manages all airport shops',
          'C': 'Load control decides airline fares',
          'D': 'These teams operate the aircraft engines',
        },
        'correct': 'A',
        'explanation':
            'The load picture is assembled from several operational information sources.',
        'tag': 'Stakeholder coordination',
      },
      {
        'id': 3,
        'question': 'Which of these is an input to a load sheet? (MOCK)',
        'options': {
          'A': 'Passenger meal preferences',
          'B': 'Checked baggage and cargo weights',
          'C': 'Gate shop opening hours',
          'D': 'Crew social media accounts',
        },
        'correct': 'B',
        'explanation': 'Baggage and cargo weights feed the load sheet.',
        'tag': 'Documentation',
      },
      {
        'id': 4,
        'question': 'What normally remains necessary after a generic foundation course? (MOCK)',
        'options': {
          'A': 'A retail-service certificate',
          'B': 'Employer-specific operational training and authorisation',
          'C': 'Nothing else',
          'D': 'Only a social-media profile',
        },
        'correct': 'B',
        'explanation':
            'Generic learning does not replace operator-specific competency and authorisation.',
        'tag': 'Qualification boundary',
      },
      {
        'id': 5,
        'question': 'When should a late change to the loading plan be communicated? (MOCK)',
        'options': {
          'A': 'Only after departure',
          'B': 'Never, the plan is fixed',
          'C': 'As soon as it is known, to everyone affected',
          'D': 'Only to the passengers',
        },
        'correct': 'C',
        'explanation': 'Late changes must reach every affected party promptly.',
        'tag': 'Communication',
      },
      {
        'id': 6,
        'question': 'Who normally owns the final operational authorisation? (MOCK)',
        'options': {
          'A': 'The operator under its approved procedures',
          'B': 'The course provider',
          'C': 'Any passenger',
          'D': 'The airport retail manager',
        },
        'correct': 'A',
        'explanation': 'Authorisation sits with the operator and its approved procedures.',
        'tag': 'Qualification boundary',
      },
    ],
    2: [
      {
        'id': 7,
        'question': 'What does the centre of gravity describe? (MOCK)',
        'options': {
          'A': 'The point where the aircraft weight is considered to act',
          'B': 'The aircraft top speed',
          'C': 'The number of seats',
          'D': 'The fuel price',
        },
        'correct': 'A',
        'explanation': 'The centre of gravity is the point through which the weight acts.',
        'tag': 'Weight & Balance',
      },
      {
        'id': 8,
        'question': 'Which force opposes weight in level flight? (MOCK)',
        'options': {
          'A': 'Drag',
          'B': 'Thrust',
          'C': 'Lift',
          'D': 'Friction',
        },
        'correct': 'C',
        'explanation': 'Lift balances weight in steady level flight.',
        'tag': 'Foundations of flight',
      },
      {
        'id': 9,
        'question': 'Why is correct weight data important before departure? (MOCK)',
        'options': {
          'A': 'It only affects ticket prices',
          'B': 'It affects performance and balance calculations',
          'C': 'It is only for passenger comfort',
          'D': 'It is not important',
        },
        'correct': 'B',
        'explanation': 'Weight data feeds the performance and balance calculations.',
        'tag': 'Weight & Balance',
      },
      {
        'id': 10,
        'question': 'What is the effect of an aft-loaded aircraft? (MOCK)',
        'options': {
          'A': 'It always flies faster',
          'B': 'The centre of gravity moves rearward',
          'C': 'Fuel use drops to zero',
          'D': 'Nothing changes',
        },
        'correct': 'B',
        'explanation': 'Loading toward the rear moves the centre of gravity aft.',
        'tag': 'Weight & Balance',
      },
      {
        'id': 11,
        'question': 'Which document records the final loaded weights? (MOCK)',
        'options': {
          'A': 'The load sheet',
          'B': 'The boarding pass',
          'C': 'The duty-free list',
          'D': 'The seat map poster',
        },
        'correct': 'A',
        'explanation': 'The load sheet records the final weights and balance.',
        'tag': 'Documentation',
      },
      {
        'id': 12,
        'question': 'What should you do if a weight figure looks wrong? (MOCK)',
        'options': {
          'A': 'Ignore it',
          'B': 'Round it to a nicer number',
          'C': 'Query it and confirm the source before continuing',
          'D': 'Delete the field',
        },
        'correct': 'C',
        'explanation': 'Doubtful figures are queried and verified at the source.',
        'tag': 'Human factors',
      },
    ],
  };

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

  String _now() => DateTime.now().toUtc().toIso8601String();

  void _requireQuiz(String slug, int moduleIndex, String path) {
    if (slug != _slug) {
      throw _fail(path, 404, 'Course not found.');
    }
    if (!_bank.containsKey(moduleIndex)) {
      throw _fail(path, 404, 'No quiz for this module.');
    }
  }

  Map<String, dynamic> _attemptOrFail(int attemptId, String path) {
    final attempt = _attempts[attemptId];
    if (attempt == null) {
      throw _fail(path, 404, 'Attempt not found.');
    }
    return attempt;
  }

  Map<String, dynamic>? _question(int moduleIndex, int id) {
    for (final q in _bank[moduleIndex] ?? const []) {
      if (q['id'] == id) return q;
    }
    return null;
  }

  Map<String, dynamic> _course() => {
        'id': 1,
        'name': _courseName,
        'slug': _slug,
      };

  Map<String, dynamic> _openQuestion(int moduleIndex, int id, int number) {
    final q = _question(moduleIndex, id)!;
    return {
      'question_id': id,
      'number': number,
      'question': q['question'],
      'options': q['options'],
    };
  }

  Map<String, dynamic> _resultQuestion(
    Map<String, dynamic> attempt,
    int id,
    int number,
  ) {
    final moduleIndex = attempt['module_index'] as int;
    final q = _question(moduleIndex, id)!;
    final answers = attempt['answers'] as Map<int, String>;
    final selected = answers[id];
    return {
      'question_id': id,
      'number': number,
      'question': q['question'],
      'options': q['options'],
      'selected_option': selected,
      'correct_option': q['correct'],
      'is_correct': selected == q['correct'],
      'explanation': q['explanation'],
      'option_explanations': null,
      'competency_tag': q['tag'],
      'difficulty': null,
      'references': <dynamic>[],
    };
  }

  Map<String, dynamic>? _progressJson(int moduleIndex) {
    final p = _progress[moduleIndex];
    if (p == null) return null;
    return {
      'passed': p['passed'],
      'best_score': p['best_score'],
      'attempts': p['attempts'],
      'completed_at': p['completed_at'],
      'last_attempted_at': p['last_attempted_at'],
    };
  }

  Map<String, dynamic>? _nextModuleJson(int moduleIndex, bool unlocked) {
    final next = moduleIndex + 1;
    if (next > _moduleCount) return null;
    return {
      'module_index': next,
      'unlocked': unlocked,
      'lesson_url': '/api/courses/$_slug/modules/$next/lesson',
    };
  }

  /// [withQuestions]: include the question list.
  /// [forStart]: add the start-only fields (bank_size, submit_url).
  Map<String, dynamic> _attemptJson(
    Map<String, dynamic> attempt, {
    required bool withQuestions,
    bool forStart = false,
  }) {
    final moduleIndex = attempt['module_index'] as int;
    final completed = attempt['status'] == 'completed';
    final order = attempt['order'] as List<int>;

    final json = <String, dynamic>{
      'id': attempt['id'],
      'course': _course(),
      'module_index': moduleIndex,
      'module_title': _moduleTitles[moduleIndex],
      'status': attempt['status'],
      'total_questions': order.length,
      'pass_mark': _passMark,
      'score': attempt['score'],
      'correct_count': attempt['correct_count'],
      'passed': attempt['passed'],
      'started_at': attempt['started_at'],
      'completed_at': attempt['completed_at'],
    };

    if (forStart) {
      json['bank_size'] = (_bank[moduleIndex] ?? const []).length;
      json['submit_url'] = '/api/module-quiz/attempts/${attempt['id']}/submit';
    }

    if (completed && withQuestions) {
      json['module_progress'] = _progressJson(moduleIndex);
      json['next_module'] =
          _nextModuleJson(moduleIndex, attempt['passed'] == true);
    }

    if (withQuestions) {
      json['questions'] = [
        for (var i = 0; i < order.length; i++)
          completed
              ? _resultQuestion(attempt, order[i], i + 1)
              : _openQuestion(moduleIndex, order[i], i + 1),
      ];
    }

    return json;
  }

  // ---------------------------------------------------------------------------
  // API
  // ---------------------------------------------------------------------------
  @override
  Future<Response> startAttempt(String slug, int moduleIndex) async {
    await _delay();
    final path = '/courses/$slug/modules/$moduleIndex/quiz/attempts';
    _requireQuiz(slug, moduleIndex, path);

    // Resume an open attempt for this module.
    for (final attempt in _attempts.values) {
      if (attempt['module_index'] == moduleIndex &&
          attempt['status'] == 'in_progress') {
        return _ok(path, {
          'success': true,
          'resumed': true,
          'data': _attemptJson(attempt, withQuestions: true, forStart: true),
        });
      }
    }

    final id = _nextId++;
    final bankIds = [for (final q in _bank[moduleIndex]!) q['id'] as int];

    // Rotate the order so retakes do not always look the same.
    final shift = id % bankIds.length;
    final order = [...bankIds.skip(shift), ...bankIds.take(shift)];

    final attempt = <String, dynamic>{
      'id': id,
      'module_index': moduleIndex,
      'status': 'in_progress',
      'order': order,
      'answers': <int, String>{},
      'score': null,
      'correct_count': null,
      'passed': null,
      'started_at': _now(),
      'completed_at': null,
    };
    _attempts[id] = attempt;

    return _ok(
      path,
      {
        'success': true,
        'resumed': false,
        'data': _attemptJson(attempt, withQuestions: true, forStart: true),
      },
      201,
    );
  }

  @override
  Future<Response> getAttempts(String slug, int moduleIndex) async {
    await _delay();
    final path = '/courses/$slug/modules/$moduleIndex/quiz/attempts';
    _requireQuiz(slug, moduleIndex, path);

    final list = _attempts.values
        .where((a) => a['module_index'] == moduleIndex)
        .toList()
      ..sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));

    return _ok(path, {
      'success': true,
      'data': [
        for (final a in list) _attemptJson(a, withQuestions: false),
      ],
    });
  }

  @override
  Future<Response> getAttempt(int attemptId) async {
    await _delay();
    final path = '/module-quiz/attempts/$attemptId';
    final attempt = _attemptOrFail(attemptId, path);

    return _ok(path, {
      'success': true,
      'data': _attemptJson(attempt, withQuestions: true),
    });
  }

  @override
  Future<Response> submitAttempt(int attemptId, Map<int, String> answers) async {
    await _delay(500);
    final path = '/module-quiz/attempts/$attemptId/submit';
    final attempt = _attemptOrFail(attemptId, path);
    final moduleIndex = attempt['module_index'] as int;

    if (attempt['status'] == 'completed') {
      return _ok(path, {
        'success': true,
        'already_completed': true,
        'ignored_question_ids': <int>[],
        'data': _attemptJson(attempt, withQuestions: true),
      });
    }

    final order = attempt['order'] as List<int>;
    final ignored = [
      for (final id in answers.keys)
        if (!order.contains(id)) id,
    ];

    final stored = attempt['answers'] as Map<int, String>;
    for (final entry in answers.entries) {
      if (order.contains(entry.key)) stored[entry.key] = entry.value;
    }

    var correct = 0;
    for (final id in order) {
      if (stored[id] == _question(moduleIndex, id)!['correct']) correct++;
    }

    final score = (correct * 100 / order.length).round();
    final passed = score >= _passMark;
    final now = _now();

    attempt['status'] = 'completed';
    attempt['score'] = score;
    attempt['correct_count'] = correct;
    attempt['passed'] = passed;
    attempt['completed_at'] = now;

    final previous = _progress[moduleIndex];
    final bestBefore = (previous?['best_score'] as num?)?.toInt() ?? 0;
    final alreadyPassed = previous?['passed'] == true;
    _progress[moduleIndex] = {
      'passed': alreadyPassed || passed,
      'best_score': score > bestBefore ? score : bestBefore,
      'attempts': ((previous?['attempts'] as int?) ?? 0) + 1,
      'completed_at': (alreadyPassed || passed)
          ? (previous?['completed_at'] ?? now)
          : null,
      'last_attempted_at': now,
    };

    return _ok(path, {
      'success': true,
      'already_completed': false,
      'ignored_question_ids': ignored,
      'data': _attemptJson(attempt, withQuestions: true),
    });
  }
}