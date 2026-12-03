import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../modules/curriculum/data/apis/curriculum_api.dart';
import '../../modules/curriculum/data/apis/i_curriculum_api.dart';
import '../../modules/curriculum/data/apis/mock_curriculum_api.dart';
import '../../modules/curriculum/data/repositories/curriculum_repository.dart';
import '../../modules/curriculum/model/curriculum_model.dart';
import '../../modules/curriculum/model/knowledge_check_model.dart';
import '../../modules/curriculum/model/lesson_model.dart';
import '../../modules/curriculum/model/module_steps_model.dart';
import '../../modules/curriculum/model/next_step_model.dart';

/// What the learner should do next (GET /me/next-steps), for the Quiz tab.
/// A 404 gives an empty list, so the tab keeps working while the endpoint is
/// not deployed yet, or when the learner has not started a structured course.
/// Any other error is rethrown so the tab can show a retry.
final nextStepsProvider =
    FutureProvider.autoDispose<NextStepsModel>((ref) async {
  try {
    final response =
        await ref.read(curriculumRepositoryProvider).getNextSteps();

    return NextStepsModel.fromJson(response.data as Map<String, dynamic>);
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) {
      return const NextStepsModel(items: [], reminder: '');
    }
    rethrow;
  }
});

final curriculumApiProvider = Provider<ICurriculumApi>((ref) {
  if (useTestMode) {
    return MockCurriculumApi();
  }

  return CurriculumApi();
});

final curriculumRepositoryProvider = Provider<CurriculumRepository>((ref) {
  return CurriculumRepository(ref.read(curriculumApiProvider));
});

/// Course slug + module number, used as the family key for module data.
typedef ModuleArgs = ({String slug, int moduleIndex});

/// Message from an API error body ({success:false, message}), or [fallback].
String curriculumErrorMessage(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
  }
  return fallback;
}

/// The structured curriculum of a course, or null when the course is not a
/// structured one (the API answers 404). Null means "use the current flow".
/// Any other error is rethrown so the screen can show it with a retry.
///
/// Call ref.invalidate(curriculumProvider(slug)) after acknowledging.
final curriculumProvider =
    FutureProvider.autoDispose.family<CurriculumModel?, String>((ref, slug) async {
  try {
    final response =
        await ref.read(curriculumRepositoryProvider).getCurriculum(slug);

    return CurriculumModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) return null;
    rethrow;
  }
});

/// POST /courses/{slug}/acknowledge, then reload the curriculum so
/// acknowledgement.acknowledged becomes true. Errors are rethrown.
Future<void> acknowledgeCourse(WidgetRef ref, String slug) async {
  await ref.read(curriculumRepositoryProvider).acknowledge(slug);

  ref.invalidate(curriculumProvider(slug));
}

/// One module's lesson (cards, key terms, scenarios, summary and steps).
/// A 404 surfaces as a DioException, so the screen shows "not available".
class LessonNotifier
    extends AutoDisposeFamilyAsyncNotifier<LessonModel, ModuleArgs> {
  @override
  Future<LessonModel> build(ModuleArgs arg) async {
    final response = await ref
        .read(curriculumRepositoryProvider)
        .getLesson(arg.slug, arg.moduleIndex);

    return LessonModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// POST .../steps/{step}/complete, then applies the returned steps to the
  /// lesson, so the screen updates next_step without reloading.
  /// Only learn, check, scenario and review: 'assess' completes itself.
  /// Errors (e.g. 422 while knowledge checks are unanswered) are rethrown;
  /// use curriculumErrorMessage(e) to show the server message.
  Future<ModuleStepsModel> completeStep(String step) async {
    final response = await ref
        .read(curriculumRepositoryProvider)
        .completeStep(arg.slug, arg.moduleIndex, step);

    final steps = ModuleStepsModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );

    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.withSteps(steps));
    }
    ref.invalidate(nextStepsProvider);
    return steps;
  }
}

final lessonProvider = AsyncNotifierProvider.autoDispose
    .family<LessonNotifier, LessonModel, ModuleArgs>(LessonNotifier.new);

/// One module's knowledge checks (free text, not scored).
class KnowledgeChecksNotifier
    extends AutoDisposeFamilyAsyncNotifier<KnowledgeChecksModel, ModuleArgs> {
  @override
  Future<KnowledgeChecksModel> build(ModuleArgs arg) async {
    final response = await ref
        .read(curriculumRepositoryProvider)
        .getKnowledgeChecks(arg.slug, arg.moduleIndex);

    return KnowledgeChecksModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// POST the answer, then applies the result (your answer, suggested answer
  /// and counters) to the list without reloading. Errors are rethrown.
  /// The answer is limited to 2000 characters by the API.
  Future<KnowledgeCheckAnswerResult> answer(int checkId, String text) async {
    final response = await ref
        .read(curriculumRepositoryProvider)
        .answerKnowledgeCheck(arg.slug, arg.moduleIndex, checkId, text);

    final result = KnowledgeCheckAnswerResult.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );

    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.withAnswerResult(result));
    }
    return result;
  }
}

final knowledgeChecksProvider = AsyncNotifierProvider.autoDispose
    .family<KnowledgeChecksNotifier, KnowledgeChecksModel, ModuleArgs>(
  KnowledgeChecksNotifier.new,
);