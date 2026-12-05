import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../../course/model/course_model.dart';
import '../../model/curriculum_model.dart';
import 'acknowledgement_screen.dart';

/// Course curriculum for a structured course: progress, the training
/// boundary, the acknowledgement banner and the module list.
/// Data: GET /courses/{slug}/curriculum.
class CurriculumScreen extends ConsumerWidget {
  final CourseModel course;

  const CurriculumScreen({super.key, required this.course});

  void _openModule(BuildContext context, CurriculumModuleModel module) {
    final ModuleArgs args = (slug: course.slug, moduleIndex: module.moduleIndex);
    context.push(AppRoutes.curriculumLesson, extra: args);
  }

  void _openAcknowledgement(BuildContext context, CurriculumModel curriculum) {
    context.push(
      AppRoutes.acknowledgement,
      extra: AcknowledgementArgs(
        courseSlug: course.slug,
        courseTitle: curriculum.courseName.isNotEmpty
            ? curriculum.courseName
            : course.title,
        boundaryStatement: curriculum.boundaryStatement,
        safetyBoundary: curriculum.safetyBoundary,
        version: curriculum.version,
      ),
    );
  }

    void _openCertification(BuildContext context) {
    context.push(AppRoutes.certificationIntro, extra: course.slug);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curriculumAsync = ref.watch(curriculumProvider(course.slug));

    return Scaffold(
      backgroundColor: canvasBase,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            child: _glowBlob(actionHighlight.withValues(alpha: 0.08), 260),
          ),
          Positioned(
            bottom: 60,
            left: -60,
            child: _glowBlob(successColor.withValues(alpha: 0.06), 220),
          ),
          SafeArea(
            child: Column(
              children: [
                _Header(onBack: () => context.pop()),
                Expanded(
                  child: curriculumAsync.when(
                    // Keep the content visible while reloading (after
                    // acknowledging) so the scroll position is not lost.
                    skipLoadingOnReload: true,
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, stackTrace) => _ErrorView(
                      message: curriculumErrorMessage(
                        error,
                        fallback: 'Could not load the course. Please try again.',
                      ),
                      onRetry: () =>
                          ref.invalidate(curriculumProvider(course.slug)),
                    ),
                    data: (curriculum) {
                      if (curriculum == null) {
                        return Center(
                          child: Text(
                            'This course has no structured curriculum.',
                            style: TextStyle(color: mutedTextColor),
                          ),
                        );
                      }
                      return _Body(
                        course: course,
                        curriculum: curriculum,
                        onOpenModule: (m) => _openModule(context, m),
                        onAcknowledge: () =>
                            _openAcknowledgement(context, curriculum),
                            onOpenCertification: () => _openCertification(context),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _glowBlob(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

class _Body extends StatelessWidget {
  final CourseModel course;
  final CurriculumModel curriculum;
  final void Function(CurriculumModuleModel) onOpenModule;
  final VoidCallback onAcknowledge;
  final VoidCallback onOpenCertification;

  const _Body({
    required this.course,
    required this.curriculum,
    required this.onOpenModule,
    required this.onAcknowledge,
    required this.onOpenCertification,
  });

  @override
  Widget build(BuildContext context) {
    final total = curriculum.modules.length;
    final passed = curriculum.passedCount;
    final title =
        curriculum.courseName.isNotEmpty ? curriculum.courseName : course.title;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w700,
              fontSize: 22,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (curriculum.pathway != null)
                _Chip(
                  icon: Icons.flag_outlined,
                  label: curriculum.pathway!.levelName,
                ),
              if (curriculum.duration.isNotEmpty)
                _Chip(
                  icon: Icons.schedule,
                  label: curriculum.duration,
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Progress. The total is modules.length, never a fixed number.
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : passed / total,
                    minHeight: 5,
                    backgroundColor: surfaceCards,
                    valueColor: AlwaysStoppedAnimation(successColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$passed of $total modules passed',
                style: TextStyle(color: mutedTextColor, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // The disclaimer stays visible and comes from the API.
          if (curriculum.boundaryStatement.isNotEmpty)
            _InfoCard(
              icon: Icons.info_outline,
              title: 'Training boundary',
              text: curriculum.boundaryStatement,
            ),
          const SizedBox(height: 12),
          _AcknowledgementBanner(
            acknowledgement: curriculum.acknowledgement,
            onAcknowledge: onAcknowledge,
          ),

          if (curriculum.outcomes.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle('What you will learn'),
            const SizedBox(height: 10),
            ...curriculum.outcomes.map(
              (o) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(Icons.check_circle_outline,
                          size: 16, color: successColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        o,
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (curriculum.competencyAreas.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionTitle('Competency areas'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: curriculum.competencyAreas
                  .map((a) => _Chip(label: a.area))
                  .toList(),
            ),
          ],

          const SizedBox(height: 24),
          _SectionTitle('Modules'),
          const SizedBox(height: 12),
          if (curriculum.modules.isEmpty)
            Text('No modules available.',
                style: TextStyle(color: mutedTextColor)),
          ...curriculum.modules.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ModuleTile(module: m, onTap: () => onOpenModule(m)),
            ),
          ),
          // NEW:
          const SizedBox(height: 12),
          _SectionTitle('Certification'),
          const SizedBox(height: 12),
          _CertificationTile(onTap: onOpenCertification),
        ],
      ),
    );
  }
}

class _AcknowledgementBanner extends StatelessWidget {
  final CurriculumAcknowledgementModel acknowledgement;
  final VoidCallback onAcknowledge;

  const _AcknowledgementBanner({
    required this.acknowledgement,
    required this.onAcknowledge,
  });

  @override
  Widget build(BuildContext context) {
    if (!acknowledgement.required) return const SizedBox.shrink();

    if (acknowledgement.acknowledged) {
      return Row(
        children: [
          Icon(Icons.verified_outlined, size: 16, color: successColor),
          const SizedBox(width: 8),
          Text(
            'Training boundary acknowledged',
            style: TextStyle(color: successColor, fontSize: 12),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: actionHighlight.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: actionHighlight.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Acknowledgement needed',
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Please read and acknowledge the training boundary. It is '
            'required before you can start the certification assessment.',
            style: TextStyle(color: mutedTextColor, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: onAcknowledge,
              style: ElevatedButton.styleFrom(
                backgroundColor: actionHighlight,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kCardRadius),
                ),
              ),
              child: const Text(
                'Review and acknowledge',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleTile extends StatelessWidget {
  final CurriculumModuleModel module;
  final VoidCallback onTap;

  const _ModuleTile({required this.module, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final passed = module.isPassed;

    return InkWell(
      borderRadius: BorderRadius.circular(kCardRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surfaceCards,
          borderRadius: BorderRadius.circular(kCardRadius),
          border: Border.all(
            color: passed ? successColor.withValues(alpha: 0.4) : glossOutline,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (passed ? successColor : actionHighlight)
                    .withValues(alpha: 0.12),
              ),
              child: passed
                  ? Icon(Icons.check, size: 18, color: successColor)
                  : Text(
                      '${module.moduleIndex}',
                      style: TextStyle(
                        color: actionHighlight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (module.competencyArea.isNotEmpty)
                    Text(
                      module.competencyArea,
                      style: TextStyle(color: actionHighlight, fontSize: 11),
                    ),
                  if (module.studyTime.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      module.studyTime,
                      style: TextStyle(color: mutedTextColor, fontSize: 11),
                    ),
                  ],
                  if (module.bestScore != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Best score: ${module.bestScore!.toStringAsFixed(0)}%',
                      style: TextStyle(color: mutedTextColor, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: mutedTextColor),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onBack;

  const _Header({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: canvasBase.withValues(alpha: 0.8),
        border: Border(bottom: BorderSide(color: glossOutline)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                shape: BoxShape.circle,
                border: Border.all(color: glossOutline),
              ),
              child: Icon(Icons.arrow_back, size: 20, color: onSurfaceColor),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Course Curriculum',
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: onSurfaceColor,
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData? icon;
  final String label;

  const _Chip({this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: glossOutline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: mutedTextColor),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: onSurfaceColor, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: actionHighlight),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: onSurfaceColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    color: mutedTextColor,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: errorColor),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: glossOutline),
              ),
              child: Text('Try again', style: TextStyle(color: onSurfaceColor)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CertificationTile extends StatelessWidget {
  final VoidCallback onTap;

  const _CertificationTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(kCardRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surfaceCards,
          borderRadius: BorderRadius.circular(kCardRadius),
          border: Border.all(color: glossOutline),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: actionHighlight.withValues(alpha: 0.12),
              ),
              child: Icon(
                Icons.workspace_premium_outlined,
                size: 18,
                color: actionHighlight,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Certification exam',
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'See the rules, your attempts and whether you can start.',
                    style: TextStyle(
                      color: mutedTextColor,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: mutedTextColor),
          ],
        ),
      ),
    );
  }
}