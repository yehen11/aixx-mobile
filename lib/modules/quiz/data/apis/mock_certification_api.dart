import 'package:dio/dio.dart';

import 'i_certification_api.dart';
import 'mock_module_quiz_attempt_api.dart';

/// Mock of the certification API. Shapes follow
/// AIXX-Mobile-API-Complete-List.docx (3 Dec 2026), section 6.
/// The question text is MOCK data and the exam has 10 questions (the real
/// one has 50), so testing is quick.
///
/// How the mock behaves:
/// - Module progress comes from MockModuleQuizAttemptApi. The mock course has
///   3 modules, but only modules 1 and 2 have a quiz, so module 3 counts as
///   complete once modules 1 and 2 are passed. Until then `can_start` is
///   false with blocked_reason `modules_incomplete`, and starting answers 403.
/// - Starting while an attempt is open returns it with `resumed: true`, and
///   each question carries the learner's `selected_option`.
/// - Pass mark 70 (7 of 10). Unanswered questions count as wrong.
/// - Three completed attempts without a pass use up the attempts: start
///   answers 403 `attempt_limit_reached` and eligibility shows
///   `attempts_remaining: 0`.
/// - After a pass the learner is `already_certified` and start answers 409.
/// - Answering saves answers (a second answer replaces the first). Ids that
///   are not part of the attempt are returned in `ignored_question_ids`.
///
/// The error bodies for start (`code`, counts) follow what Theebiga described
/// in chat; the doc has no samples for them, so they are assumptions.
///
/// Progress is kept in memory while the app runs. Call
/// MockCertificationApi.reset() or restart the app to start clean.
class MockCertificationApi implements ICertificationApi {
  static const String _slug = 'aircraft-load-control-level-1';
  static const String _courseName =
      'Level 1 Certificate in Aircraft Load Control Fundamentals';
  static const int _passMark = 70;
  static const int _maxAttempts = 3;
  static const int _examSize = 10;
  static const int _moduleTotal = 3;

  static const Map<int, String> _moduleTitles = {
    1: 'The Load Control Role and the Airport/Airline Ecosystem',
    2: 'Foundations of Flight, Mass and Balance',
  };

  // ---------------------------------------------------------------------------
  // In-memory learner state
  // ---------------------------------------------------------------------------
  static int _nextId = 1;
  static int _nextCertificateId = 1;
  static final Map<int, Map<String, dynamic>> _attempts = {};

  static void reset() {
    _nextId = 1;
    _nextCertificateId = 1;
    _attempts.clear();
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

  DioException _fail(
    String path,
    int status,
    String message, {
    String? code,
    Map<String, dynamic> extra = const {},
  }) {
    final options = RequestOptions(path: path);
    return DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: {
          'success': false,
          'message': message,
          if (code != null) 'code': code,
          ...extra,
        },
      ),
    );
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  Map<String, dynamic> _course() => {
        'id': 1,
        'name': _courseName,
        'slug': _slug,
      };

  void _requireCourse(String slug, String path) {
    if (slug != _slug) {
      throw _fail(path, 404, 'Course not found.');
    }
  }

  Map<String, dynamic> _attemptOrFail(int attemptId, String path) {
    final attempt = _attempts[attemptId];
    if (attempt == null) {
      throw _fail(path, 404, 'Attempt not found.');
    }
    return attempt;
  }

  // Eligibility ---------------------------------------------------------------
  int _modulesCompleted() {
    final one = MockModuleQuizAttemptApi.isModulePassed(1);
    final two = MockModuleQuizAttemptApi.isModulePassed(2);
    return (one ? 1 : 0) + (two ? 1 : 0) + (one && two ? 1 : 0);
  }

  Iterable<Map<String, dynamic>> _completedAttempts() =>
      _attempts.values.where((a) => a['status'] == 'completed');

  bool _alreadyCertified() => _completedAttempts().any((a) => a['passed'] == true);

  Map<String, dynamic>? _openAttempt() {
    for (final a in _attempts.values) {
      if (a['status'] == 'in_progress') return a;
    }
    return null;
  }

  Map<String, dynamic> _eligibility() {
    final completed = _modulesCompleted();
    final used = _completedAttempts().length;
    final remaining = (_maxAttempts - used).clamp(0, _maxAttempts);
    final certified = _alreadyCertified();
    final modulesDone = completed >= _moduleTotal;

    String? blocked;
    if (!certified) {
      if (!modulesDone) {
        blocked = 'modules_incomplete';
      } else if (remaining == 0 && _openAttempt() == null) {
        blocked = 'attempt_limit_reached';
      }
    }

    return {
      'acknowledged': true,
      'modules_completed': completed,
      'modules_total': _moduleTotal,
      'already_certified': certified,
      'in_progress_attempt_id': _openAttempt()?['id'],
      'attempts_used': used,
      'attempts_allowed': _maxAttempts,
      'attempts_remaining': remaining,
      'can_start': !certified &&
          modulesDone &&
          (remaining > 0 || _openAttempt() != null),
      'blocked_reason': blocked,
    };
  }

  // Questions -----------------------------------------------------------------
  int _moduleOf(int id) => id.isOdd ? 1 : 2;

  String _correctOf(int id) => const ['A', 'B', 'C', 'D'][(id - 1) % 4];

  Map<String, dynamic> _openQuestion(
    Map<String, dynamic> attempt,
    int id,
    int number, {
    required bool withModule,
  }) {
    final answers = attempt['answers'] as Map<int, String>;
    return {
      'question_id': id,
      'number': number,
      if (withModule) 'module_index': _moduleOf(id),
      'question': 'Mock certification question $id (module ${_moduleOf(id)})?',
      'options': {
        'A': 'Option A for question $id',
        'B': 'Option B for question $id',
        'C': 'Option C for question $id',
        'D': 'Option D for question $id',
      },
      'selected_option': answers[id],
    };
  }

  Map<String, dynamic> _resultQuestion(
    Map<String, dynamic> attempt,
    int id,
    int number,
  ) {
    final answers = attempt['answers'] as Map<int, String>;
    final selected = answers[id];
    final correct = _correctOf(id);
    final module = _moduleOf(id);
    return {
      ..._openQuestion(attempt, id, number, withModule: true),
      'correct_option': correct,
      'is_correct': selected == correct,
      'explanation': 'Mock explanation: option $correct is correct.',
      'option_explanations': null,
      'competency_tag': module == 1 ? 'Role awareness' : 'Weight & Balance',
      'difficulty': null,
      'references': <dynamic>[],
    };
  }

  List<Map<String, dynamic>> _topicResults(Map<String, dynamic> attempt) {
    final order = attempt['order'] as List<int>;
    final answers = attempt['answers'] as Map<int, String>;

    return [
      for (final module in _moduleTitles.keys)
        () {
          final ids = order.where((id) => _moduleOf(id) == module).toList();
          final correct =
              ids.where((id) => answers[id] == _correctOf(id)).length;
          final total = ids.length;
          return {
            'module_index': module,
            'competency_tag': null,
            'competency_area': null,
            'topic': _moduleTitles[module],
            'correct': correct,
            'total': total,
            'percent': total == 0 ? 0 : (correct * 1000 / total).round() / 10,
          };
        }(),
    ];
  }

  Map<String, dynamic>? _certificateJson(Map<String, dynamic> attempt) {
    final id = attempt['certificate_id'] as int?;
    if (id == null) return null;
    return {
      'id': id,
      'certificate_token': 'MOCK-CERT-${id.toString().padLeft(6, '0')}',
      'issued_at': attempt['completed_at'],
      'verify_url': 'https://aixx.example/verify/MOCK-CERT-$id',
      'verify_api_url': '/api/certificates/verify/MOCK-CERT-$id',
    };
  }

  /// [kind]: 'start', 'detail' (in progress or completed), 'list'.
  Map<String, dynamic> _attemptJson(
    Map<String, dynamic> attempt, {
    required String kind,
  }) {
    final completed = attempt['status'] == 'completed';
    final order = attempt['order'] as List<int>;
    final answers = attempt['answers'] as Map<int, String>;

    final json = <String, dynamic>{
      'id': attempt['id'],
      'course': _course(),
      'status': attempt['status'],
      'score': attempt['score'],
      'passed': attempt['passed'],
      'total_questions': order.length,
      'correct_count': attempt['correct_count'],
      'started_at': attempt['started_at'],
      'completed_at': attempt['completed_at'],
    };

    if (kind == 'start') {
      json['answered_count'] = answers.length;
      json['answers_url'] = '/api/certification/attempts/${attempt['id']}/answers';
      json['complete_url'] =
          '/api/certification/attempts/${attempt['id']}/complete';
    }

    if (kind != 'list') {
      if (kind == 'detail') {
        json['pass_mark'] = _passMark;
      }
      if (completed) {
        json['pass_mark'] = _passMark;
        json['topic_results'] = _topicResults(attempt);
        json['certificate'] = _certificateJson(attempt);
      }
      json['questions'] = [
        for (var i = 0; i < order.length; i++)
          completed
              ? _resultQuestion(attempt, order[i], i + 1)
              : _openQuestion(
                  attempt,
                  order[i],
                  i + 1,
                  withModule: kind == 'detail',
                ),
      ];
    }

    return json;
  }

  // ---------------------------------------------------------------------------
  // API
  // ---------------------------------------------------------------------------
  @override
  Future<Response> getBlueprint(String slug) async {
    await _delay();
    final path = '/courses/$slug/assessment/blueprint';
    _requireCourse(slug, path);

    return _ok(path, {
      'success': true,
      'data': {
        'course': _course(),
        'total_questions': _examSize,
        'pass_mark': _passMark,
        'max_attempts': _maxAttempts,
        'question_source': 'module_bank',
        'group_by': 'module',
        'topics': [
          for (final entry in _moduleTitles.entries)
            {
              'module_index': entry.key,
              'competency_tag': null,
              'competency_area': null,
              'topic': entry.value,
              'min': 4,
              'max': 6,
              'pool_size': 6,
            },
        ],
        'rules': [
          'Pass mark: $_passMark%.',
          'Unanswered questions count as wrong.',
          'There is no time limit.',
          'You have $_maxAttempts attempts.',
        ],
        'requires_acknowledgement': true,
        'eligibility': _eligibility(),
      },
    });
  }

  @override
  Future<Response> startAttempt(String slug) async {
    await _delay();
    final path = '/courses/$slug/certification/attempts';
    _requireCourse(slug, path);

    final eligibility = _eligibility();

    if (eligibility['already_certified'] == true) {
      final passed = _completedAttempts().firstWhere((a) => a['passed'] == true);
      throw _fail(
        path,
        409,
        'You have already been certified for this course.',
        code: 'already_certified',
        extra: {'attempt_id': passed['id']},
      );
    }

    if ((eligibility['modules_completed'] as int) < _moduleTotal) {
      throw _fail(
        path,
        403,
        'Pass all module quizzes before starting the certification.',
        code: 'modules_incomplete',
        extra: {
          'modules_completed': eligibility['modules_completed'],
          'modules_total': _moduleTotal,
        },
      );
    }

    final open = _openAttempt();
    if (open != null) {
      return _ok(path, {
        'success': true,
        'resumed': true,
        'data': _attemptJson(open, kind: 'start'),
      });
    }

    if ((eligibility['attempts_remaining'] as int) <= 0) {
      throw _fail(
        path,
        403,
        'You have used all your certification attempts.',
        code: 'attempt_limit_reached',
        extra: {
          'attempts_used': eligibility['attempts_used'],
          'attempts_allowed': _maxAttempts,
          'attempts_remaining': 0,
        },
      );
    }

    final id = _nextId++;
    final ids = [for (var i = 1; i <= _examSize; i++) i];
    final shift = id % ids.length;

    final attempt = <String, dynamic>{
      'id': id,
      'status': 'in_progress',
      'order': [...ids.skip(shift), ...ids.take(shift)],
      'answers': <int, String>{},
      'score': null,
      'correct_count': null,
      'passed': null,
      'certificate_id': null,
      'started_at': _now(),
      'completed_at': null,
    };
    _attempts[id] = attempt;

    return _ok(
      path,
      {
        'success': true,
        'resumed': false,
        'data': _attemptJson(attempt, kind: 'start'),
      },
      201,
    );
  }

  @override
  Future<Response> getAttempts() async {
    await _delay();
    const path = '/certification/attempts';

    final list = _attempts.values.toList()
      ..sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));

    return _ok(path, {
      'success': true,
      'count': list.length,
      'data': [for (final a in list) _attemptJson(a, kind: 'list')],
    });
  }

  @override
  Future<Response> getAttempt(int attemptId) async {
    await _delay();
    final path = '/certification/attempts/$attemptId';
    final attempt = _attemptOrFail(attemptId, path);

    return _ok(path, {
      'success': true,
      'data': _attemptJson(attempt, kind: 'detail'),
    });
  }

  @override
  Future<Response> saveAnswers(int attemptId, Map<int, String> answers) async {
    await _delay(150);
    final path = '/certification/attempts/$attemptId/answers';
    final attempt = _attemptOrFail(attemptId, path);

    if (attempt['status'] == 'completed') {
      throw _fail(path, 422, 'This attempt is already completed.');
    }

    final order = attempt['order'] as List<int>;
    final stored = attempt['answers'] as Map<int, String>;
    final ignored = <int>[];

    for (final entry in answers.entries) {
      if (order.contains(entry.key)) {
        stored[entry.key] = entry.value;
      } else {
        ignored.add(entry.key);
      }
    }

    return _ok(path, {
      'success': true,
      'data': {
        'attempt_id': attemptId,
        'answered_count': stored.length,
        'total_questions': order.length,
        'ignored_question_ids': ignored,
      },
    });
  }

  @override
  Future<Response> completeAttempt(int attemptId) async {
    await _delay(500);
    final path = '/certification/attempts/$attemptId/complete';
    final attempt = _attemptOrFail(attemptId, path);

    if (attempt['status'] == 'completed') {
      return _ok(path, {
        'success': true,
        'already_completed': true,
        'data': _attemptJson(attempt, kind: 'detail'),
      });
    }

    final order = attempt['order'] as List<int>;
    final answers = attempt['answers'] as Map<int, String>;
    final correct = order.where((id) => answers[id] == _correctOf(id)).length;
    final score = (correct * 100 / order.length).round();
    final passed = score >= _passMark;

    attempt['status'] = 'completed';
    attempt['score'] = score;
    attempt['correct_count'] = correct;
    attempt['passed'] = passed;
    attempt['completed_at'] = _now();
    if (passed) {
      attempt['certificate_id'] = _nextCertificateId++;
    }

    return _ok(path, {
      'success': true,
      'already_completed': false,
      'data': _attemptJson(attempt, kind: 'detail'),
    });
  }
}