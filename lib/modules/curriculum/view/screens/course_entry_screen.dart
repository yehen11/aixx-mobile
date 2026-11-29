import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../../course/model/course_model.dart';
import '../../../course/view/screens/course_contents_screen.dart';
import 'curriculum_screen.dart';

/// Entry point when a course is opened. Decides between the structured
/// curriculum flow and the current flow:
///
///  - /curriculum answers with data  -> CurriculumScreen (structured course)
///  - /curriculum answers 404 (null) -> CourseContentsScreen (current flow)
///  - any other error                -> CourseContentsScreen too, so a problem
///    with the new endpoint can never lock learners out of the existing
///    courses. (If the network is really down, that screen shows its own error.)
///
/// CurriculumScreen watches the same provider, so the curriculum is only
/// fetched once.
class CourseEntryScreen extends ConsumerWidget {
  final CourseModel course;

  const CourseEntryScreen({super.key, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curriculumAsync = ref.watch(curriculumProvider(course.slug));

    return curriculumAsync.when(
      // Keep showing the course while it reloads (e.g. after acknowledging),
      // so the learner does not lose their place.
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        backgroundColor: canvasBase,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => CourseContentsScreen(course: course),
      data: (curriculum) => curriculum == null
          ? CourseContentsScreen(course: course)
          : CurriculumScreen(course: course),
    );
  }
}