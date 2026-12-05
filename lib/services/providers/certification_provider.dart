import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../modules/quiz/data/apis/certification_api.dart';
import '../../modules/quiz/data/apis/i_certification_api.dart';
import '../../modules/quiz/data/apis/mock_certification_api.dart';
import '../../modules/quiz/data/repositories/certification_repository.dart';
import '../../modules/quiz/model/certification_model.dart';
import 'certificate_provider.dart';
import 'curriculum_provider.dart';
import 'profile_provider.dart';

final certificationApiProvider = Provider<ICertificationApi>((ref) {
  if (useTestMode) {
    return MockCertificationApi();
  }

  return CertificationApi();
});

final certificationRepositoryProvider = Provider<CertificationRepository>((ref) {
  return CertificationRepository(ref.read(certificationApiProvider));
});

/// The certification blueprint of a structured course, with the learner's
/// eligibility (`can_start`, `blocked_reason`, attempt and module counts).
/// Call ref.invalidate(certificationBlueprintProvider(slug)) to refresh it.
final certificationBlueprintProvider = FutureProvider.autoDispose
    .family<CertificationBlueprint, String>((ref, slug) async {
  final response =
      await ref.read(certificationRepositoryProvider).getBlueprint(slug);

  final body = response.data as Map<String, dynamic>;

  return CertificationBlueprint.fromJson(
    Map<String, dynamic>.from(body['data'] as Map),
  );
});

// -----------------------------------------------------------------------------
// Messages for "why can't I start the exam?"
// -----------------------------------------------------------------------------

/// Why the learner cannot start the exam, from the blueprint eligibility
/// (documented fields), or null when they can start.
///
/// The intro screen shows this BEFORE the learner taps Start, so it does not
/// depend on the error body of the start endpoint (which has no sample in the
/// API doc).
String? certificationBlockedMessage(CertificationEligibility e) {
  if (e.alreadyCertified) {
    return 'You are already certified for this course.';
  }
    if (!e.acknowledged) {
    return 'Please read and acknowledge the training boundary on the '
        'course page first.';
  }

  if (e.blockedReason == CertificationBlockedReason.modulesIncomplete ||
      e.modulesCompleted < e.modulesTotal) {
    return 'Pass all ${e.modulesTotal} module quizzes to unlock the exam. '
        'You have passed ${e.modulesCompleted} so far.';
  }

  final noAttemptsLeft = e.attemptsRemaining != null &&
      e.attemptsRemaining! <= 0 &&
      e.inProgressAttemptId == null;

  if (e.blockedReason == CertificationBlockedReason.attemptLimitReached ||
      noAttemptsLeft) {
    final allowed = e.attemptsAllowed;
    final count = allowed == null ? 'your' : 'all $allowed';
    return 'You have used $count exam attempts. '
        'Please contact your course administrator to continue.';
  }

  if (!e.canStart) {
    return 'The exam is not available yet.';
  }

  return null;
}

/// Message for a failed start (fallback if the learner got past the intro
/// checks, for example when the data was stale). Reads `code` and the counts
/// from the error body when they exist; otherwise the server `message`.
///
/// The `code` values and count fields follow what Theebiga described in chat:
/// modules_incomplete (modules_completed, modules_total), already_certified
/// and attempt_limit_reached (attempts_allowed). The API doc has no samples
/// for these, so this is the one place to change if the names differ.
String certificationStartErrorMessage(Object error) {
  const fallback = 'Could not start the exam. Please try again.';

  if (error is DioException) {
    final data = error.response?.data;

    if (data is Map) {
      switch (data['code']) {
        case 'already_certified':
          return 'You are already certified for this course.';
        case 'modules_incomplete':
          final done = data['modules_completed'];
          final total = data['modules_total'];
          if (done is num && total is num) {
            return 'Pass all ${total.toInt()} module quizzes to unlock the '
                'exam. You have passed ${done.toInt()} so far.';
          }
          return 'Pass all module quizzes to unlock the exam.';
        case 'attempt_limit_reached':
          return 'You have used all your exam attempts. '
              'Please contact your course administrator to continue.';
      }
    }
  }

  return curriculumErrorMessage(error, fallback: fallback);
}

// -----------------------------------------------------------------------------
// The exam attempt
// -----------------------------------------------------------------------------

/// One certification attempt for a course (keyed by course slug).
///
/// build() calls POST courses/{slug}/certification/attempts: it starts a new
/// attempt, or returns the open one with `resumed: true` (each question then
/// carries the learner's `selected_option`). A failed start is thrown, so
/// read it with certificationStartErrorMessage(error).
class CertificationAttemptNotifier extends AutoDisposeFamilyAsyncNotifier<
    CertificationAttemptResponse, String> {
  @override
  Future<CertificationAttemptResponse> build(String arg) async {
    final response =
        await ref.read(certificationRepositoryProvider).startAttempt(arg);

    return CertificationAttemptResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  int get _attemptId {
    final current = state.valueOrNull;
    if (current == null) {
      throw StateError('The exam attempt has not loaded yet.');
    }
    return current.attempt.id;
  }

  /// POST .../answers for one question. Answering again replaces the earlier
  /// answer. The screen keeps its own selections, so this notifier's state is
  /// left as it was.
  Future<CertificationAnswerSaveResult> saveAnswer(
    int questionId,
    String option,
  ) async {
    final response = await ref
        .read(certificationRepositoryProvider)
        .saveAnswers(_attemptId, {questionId: option});

    return CertificationAnswerSaveResult.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// POST .../complete. Unanswered questions count as wrong. Returns the
  /// graded attempt (score, passed, topic_results, certificate) for the
  /// results screen, and refreshes the data that depends on it: the
  /// blueprint (attempt counts, already_certified), the curriculum, the
  /// certificates list, the results lists and the Quiz tab's next steps.
  Future<CertificationAttemptResponse> complete() async {
    final response = await ref
        .read(certificationRepositoryProvider)
        .completeAttempt(_attemptId);

    final graded = CertificationAttemptResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    ref.invalidate(certificationBlueprintProvider(arg));
    ref.invalidate(curriculumProvider(arg));
    ref.invalidate(certificateListProvider);
    ref.invalidate(moduleResultsProvider);
    ref.invalidate(resultHistoryProvider);
    ref.invalidate(nextStepsProvider);

    return graded;
  }
}

final certificationAttemptProvider = AsyncNotifierProvider.autoDispose
    .family<CertificationAttemptNotifier, CertificationAttemptResponse, String>(
  CertificationAttemptNotifier.new,
);