import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../modules/quiz/data/apis/i_module_quiz_attempt_api.dart';
import '../../modules/quiz/data/apis/mock_module_quiz_attempt_api.dart';
import '../../modules/quiz/data/apis/module_quiz_attempt_api.dart';
import '../../modules/quiz/data/repositories/module_quiz_attempt_repository.dart';
import '../../modules/quiz/model/module_quiz_attempt_model.dart';
import 'course_provider.dart';
import 'curriculum_provider.dart';
import 'profile_provider.dart';

final moduleQuizAttemptApiProvider = Provider<IModuleQuizAttemptApi>((ref) {
  if (useTestMode) {
    return MockModuleQuizAttemptApi();
  }

  return ModuleQuizAttemptApi();
});

final moduleQuizAttemptRepositoryProvider =
    Provider<ModuleQuizAttemptRepository>((ref) {
  return ModuleQuizAttemptRepository(ref.read(moduleQuizAttemptApiProvider));
});

/// One module's quiz attempt (structured courses).
///
/// build() calls POST .../quiz/attempts: it starts a new attempt, or returns
/// the open one with `resumed: true`, so reading this provider again is
/// safe. Show the questions from `state.attempt.questions`.
///
/// Errors (for example a 404 for a module without a quiz) are thrown by the
/// provider; use curriculumErrorMessage(e) to show the server message.
class ModuleQuizAttemptNotifier extends AutoDisposeFamilyAsyncNotifier<
    ModuleQuizAttemptResponse, ModuleArgs> {
  @override
  Future<ModuleQuizAttemptResponse> build(ModuleArgs arg) async {
    final response = await ref
        .read(moduleQuizAttemptRepositoryProvider)
        .startAttempt(arg.slug, arg.moduleIndex);

    return ModuleQuizAttemptResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  /// POST module-quiz/attempts/{id}/submit with questionId -> option letter.
  /// Returns the graded attempt. The caller passes it to the results screen,
  /// so this notifier's own state is left as it was.
  ///
  /// Afterwards the data that depends on quiz results is refreshed: the
  /// lesson (its `assess` step completes on a pass), the curriculum, the
  /// course module list, the results lists and the Quiz tab's next steps.
  Future<ModuleQuizAttemptResponse> submit(Map<int, String> answers) async {
    final current = state.valueOrNull;
    if (current == null) {
      throw StateError('The quiz attempt has not loaded yet.');
    }

    final response = await ref
        .read(moduleQuizAttemptRepositoryProvider)
        .submitAttempt(current.attempt.id, answers);

    final graded = ModuleQuizAttemptResponse.fromJson(
      response.data as Map<String, dynamic>,
    );

    ref.invalidate(lessonProvider(arg));
    ref.invalidate(curriculumProvider(arg.slug));
    ref.invalidate(moduleListProvider(arg.slug));
    ref.invalidate(moduleResultsProvider);
    ref.invalidate(nextStepsProvider);

    return graded;
  }
}

final moduleQuizAttemptProvider = AsyncNotifierProvider.autoDispose
    .family<ModuleQuizAttemptNotifier, ModuleQuizAttemptResponse, ModuleArgs>(
  ModuleQuizAttemptNotifier.new,
);