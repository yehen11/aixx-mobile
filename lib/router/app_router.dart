/*
@Author - yehenSamarasinghe
@Date - 2026/08/27
*/
import 'package:go_router/go_router.dart';
import '../layout/main_shell.dart';
import '../modules/auth/view/screens/auth_screen.dart';
import '../modules/auth/view/screens/forgot_password_screen.dart';
import '../modules/auth/view/screens/login_screen.dart';
import '../modules/auth/view/screens/reset_password_screen.dart';
import '../modules/dashboard/view/screens/dashboard_screen.dart';
import '../modules/quiz/view/screens/quiz_screen.dart';
import '../modules/profile/view/screens/profile_screen.dart';
import '../modules/certificate/view/screens/certificate_screen.dart';
import '../routes/app_routes.dart';
import '../modules/course/view/screens/course_detail_screen.dart';
import '../modules/course/model/course_model.dart';
import '../modules/quiz/view/screens/quiz_session_screen.dart';
import '../modules/quiz/view/screens/module_results_screen.dart';
import '../modules/profile/view/screens/results_history_screen.dart';
import '../modules/auth/view/screens/otp_screen.dart';
import '../modules/quiz/view/screens/study_material_screen.dart';
import '../modules/quiz/view/screens/final_assessment_screen.dart';
import '../modules/quiz/view/screens/final_assessment_results_screen.dart';
import '../modules/certificate/view/screens/certificate_detail_screen.dart';
import '../modules/curriculum/view/screens/course_entry_screen.dart';
import '../modules/curriculum/view/screens/acknowledgement_screen.dart';
import '../modules/curriculum/view/screens/lesson_screen.dart';
import '../modules/curriculum/view/screens/knowledge_checks_screen.dart';
import '../modules/curriculum/view/screens/scenarios_screen.dart';
import '../modules/curriculum/view/screens/summary_screen.dart';
import '../services/providers/curriculum_provider.dart';
import '../modules/notifications/view/screens/notifications_screen.dart';
import '../modules/quiz/model/module_quiz_attempt_model.dart';
import '../modules/quiz/view/screens/module_attempt_screen.dart';
import '../modules/quiz/view/screens/module_attempt_results_screen.dart';
import '../modules/quiz/model/certification_model.dart';
import '../modules/quiz/view/screens/certification_intro_screen.dart';
import '../modules/quiz/view/screens/certification_exam_screen.dart';
import '../modules/quiz/view/screens/certification_results_screen.dart';
import '../modules/competency/view/screens/competency_profile_screen.dart';
import '../modules/roadmap/view/screens/roadmap_screen.dart';
import '../modules/roadmap/view/screens/roadmap_setup_screen.dart';

GoRouter getRouter(String initialRoute) {
  return GoRouter(
    initialLocation: initialRoute,
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.courseDetail,
        builder: (context, state) {
          final course = state.extra as CourseModel;
          return CourseDetailScreen(course: course);
        },
      ),
      GoRoute(
        path: AppRoutes.courseContents,
        builder: (context, state) {
          final course = state.extra as CourseModel;
          return CourseEntryScreen(course: course);
        },
      ),
      GoRoute(
        path: AppRoutes.quizSession,
        builder: (context, state) {
          final args = state.extra as QuizSessionArgs;

          return QuizSessionScreen(
            args: args,
          );
        },
      ),

            GoRoute(
        path: AppRoutes.competencyProfile,
        builder: (context, state) => const CompetencyProfileScreen(),
      ),

            GoRoute(
        path: AppRoutes.studyRoadmap,
        builder: (context, state) => const RoadmapScreen(),
      ),
      GoRoute(
        path: AppRoutes.roadmapSetup,
        builder: (context, state) => const RoadmapSetupScreen(),
      ),

      GoRoute(
        path: AppRoutes.acknowledgement,
        builder: (context, state) =>
            AcknowledgementScreen(args: state.extra as AcknowledgementArgs),
      ),
      GoRoute(
        path: AppRoutes.curriculumLesson,
        builder: (context, state) =>
            LessonScreen(args: state.extra as ModuleArgs),
      ),
      GoRoute(
        path: AppRoutes.curriculumKnowledgeChecks,
        builder: (context, state) =>
            KnowledgeChecksScreen(args: state.extra as ModuleArgs),
      ),
      GoRoute(
        path: AppRoutes.curriculumScenarios,
        builder: (context, state) =>
            ScenariosScreen(args: state.extra as ModuleArgs),
      ),
      GoRoute(
        path: AppRoutes.curriculumSummary,
        builder: (context, state) =>
            SummaryScreen(args: state.extra as ModuleArgs),
      ),

            GoRoute(
        path: AppRoutes.moduleQuizAttempt,
        builder: (context, state) =>
            ModuleAttemptScreen(args: state.extra as ModuleArgs),
      ),
      GoRoute(
        path: AppRoutes.moduleAttemptResults,
        builder: (context, state) => ModuleAttemptResultsScreen(
          response: state.extra as ModuleQuizAttemptResponse,
        ),
      ),

            GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),

      GoRoute(
  path: AppRoutes.finalAssessment,
  builder: (context, state) {
    final args = state.extra as FinalAssessmentArgs;
    return FinalAssessmentScreen(args: args);
  },
),
GoRoute(
  path: AppRoutes.finalAssessmentResults,
  builder: (context, state) {
    final args = state.extra as FinalAssessmentResultsArgs;
    return FinalAssessmentResultsScreen(args: args);
  },
),

      GoRoute(
        path: AppRoutes.certificateDetail,
        builder: (context, state) {
          final id = state.extra as int;
          return CertificateDetailScreen(certificateId: id);
        },
      ),

      GoRoute(
  path: AppRoutes.moduleResults,
  builder: (context, state) {
    final args = state.extra as ModuleResultsArgs;
    return ModuleResultsScreen(args: args);
  },
),
      GoRoute(
        path: AppRoutes.resultsHistory,
        builder: (context, state) => const ResultsHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.otp,
        builder: (context, state) {
          final email = state.extra as String;

          return OtpScreen(email: email);
        },
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) {
          return const ForgotPasswordScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) {
          final email = state.extra as String;
          return ResetPasswordScreen(email: email);
        },
      ),

            GoRoute(
        path: AppRoutes.certificationIntro,
        builder: (context, state) =>
            CertificationIntroScreen(slug: state.extra as String),
      ),
      GoRoute(
        path: AppRoutes.certificationExam,
        builder: (context, state) =>
            CertificationExamScreen(slug: state.extra as String),
      ),
      GoRoute(
        path: AppRoutes.certificationResults,
        builder: (context, state) => CertificationResultsScreen(
          response: state.extra as CertificationAttemptResponse,
        ),
      ),

      GoRoute(
  path: AppRoutes.studyMaterial,
  builder: (context, state) {
    final args = state.extra as QuizSessionArgs;
    return StudyMaterialScreen(args: args);
  },
),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (context, state) => const DashboardScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.quiz,
              builder: (context, state) => const QuizScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.certificates,
              builder: (context, state) => const CertificateScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.profile,
              builder: (context, state) => const ProfileScreen(),
            ),
          ]),
        ],
      ),
    ],
  );
}
