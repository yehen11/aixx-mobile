import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routes/app_routes.dart';
import '../../../../services/providers/curriculum_provider.dart';
import '../../../../services/providers/roadmap_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/roadmap_model.dart';

/// The learner's study roadmap.
///
/// No route extra. Data: roadmapProvider (GET roadmap).
///
/// - No roadmap yet: an empty state with "Create my roadmap".
/// - With a roadmap: the destination, progress, weekly load, the next module,
///   and every course step with its modules (status, planned week, due date).
/// - Actions: change the study hours per week, delete the roadmap.
///
/// Module status, week and due date are shown as the server sends them (the
/// doc samples only show completed modules, so their formats are not known).
class RoadmapScreen extends ConsumerWidget {
  const RoadmapScreen({super.key});

  Future<void> _changeHours(
    BuildContext context,
    WidgetRef ref,
    StudyRoadmap roadmap,
  ) async {
    final hours = await showDialog<double>(
      context: context,
      builder: (_) =>
          _ChangeHoursDialog(initialHours: roadmap.load.hoursPerWeek),
    );

    if (hours == null || !context.mounted) return;
    if (hours == roadmap.load.hoursPerWeek) return;

    try {
      await ref.read(roadmapProvider.notifier).changeHours(hours);
    } catch (e) {
      if (!context.mounted) return;
      _showError(
        context,
        curriculumErrorMessage(
          e,
          fallback: 'Could not change your study hours. Please try again.',
        ),
      );
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceCards,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kCardRadius),
        ),
        title: Text(
          'Delete your roadmap?',
          style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'You can create a new roadmap at any time.',
          style: TextStyle(color: mutedTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Keep it', style: TextStyle(color: actionHighlight)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Delete', style: TextStyle(color: errorColor)),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      await ref.read(roadmapProvider.notifier).delete();
    } catch (e) {
      if (!context.mounted) return;
      _showError(
        context,
        curriculumErrorMessage(
          e,
          fallback: 'Could not delete your roadmap. Please try again.',
        ),
      );
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: errorColor),
    );
  }

  void _openModule(BuildContext context, RoadmapStep step, RoadmapModule m) {
    if (step.courseSlug.isEmpty) return;

    final ModuleArgs args = (slug: step.courseSlug, moduleIndex: m.moduleIndex);
    context.push(AppRoutes.curriculumLesson, extra: args);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roadmapAsync = ref.watch(roadmapProvider);

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: onSurfaceColor),
                    onPressed: () => context.pop(),
                  ),
                  Text(
                    'My study roadmap',
                    style: TextStyle(
                      color: onSurfaceColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: roadmapAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback: 'Could not load your roadmap. Please try again.',
                  ),
                  onRetry: () => ref.invalidate(roadmapProvider),
                ),
                data: (roadmap) => roadmap == null
                    ? _EmptyView(
                        onCreate: () => context.push(AppRoutes.roadmapSetup),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(roadmapProvider);
                          await ref.read(roadmapProvider.future);
                        },
                        child: _buildRoadmap(context, ref, roadmap),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoadmap(
    BuildContext context,
    WidgetRef ref,
    StudyRoadmap roadmap,
  ) {
    final progress = roadmap.progress;
    final next = roadmap.nextModule;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Text(
          roadmap.destination.name,
          style: TextStyle(
            color: onSurfaceColor,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
        ),
        if (roadmap.destination.description != null &&
            roadmap.destination.description!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            roadmap.destination.description!,
            style: TextStyle(color: mutedTextColor, fontSize: 13, height: 1.4),
          ),
        ],
        const SizedBox(height: 16),

        // Progress
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${progress.completedModules} of '
                      '${progress.totalModules} modules completed',
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${progress.percent.round()}%',
                    style: TextStyle(
                      color: actionHighlight,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (progress.percent / 100).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: canvasBase,
                  valueColor: AlwaysStoppedAnimation(actionHighlight),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                [
                  if (progress.overdueModules > 0)
                    '${progress.overdueModules} overdue'
                  else if (progress.onTrack)
                    'On track',
                  if (roadmap.startDate != null)
                    'Started ${roadmap.startDate}',
                  if (roadmap.estimatedCompletionDate != null)
                    'Finish by ${roadmap.estimatedCompletionDate}',
                ].join(' · '),
                style: TextStyle(
                  color: progress.overdueModules > 0
                      ? errorColor
                      : mutedTextColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Weekly load
        _Card(
          child: Row(
            children: [
              Icon(Icons.schedule, color: actionHighlight, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_number(roadmap.load.hoursPerWeek)} hours per week',
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_number(roadmap.load.modulesPerWeek)} modules per '
                      'week · about ${_number(roadmap.load.moduleHours)} '
                      'hours per module',
                      style: TextStyle(color: mutedTextColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _changeHours(context, ref, roadmap),
                child: Text('Change', style: TextStyle(color: actionHighlight)),
              ),
            ],
          ),
        ),

        // Up next
        if (next != null) ...[
          const SizedBox(height: 20),
          _SectionTitle('Up next'),
          const SizedBox(height: 10),
          _ModuleRow(
            module: next.module,
            highlight: true,
            onTap: () => _openModule(context, next.step, next.module),
          ),
        ],

        // Steps
        for (final step in roadmap.steps) ...[
          const SizedBox(height: 24),
          Text(
            step.courseName,
            style: TextStyle(
              color: onSurfaceColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${step.completedModules} of ${step.totalModules} modules',
            style: TextStyle(color: mutedTextColor, fontSize: 12),
          ),
          const SizedBox(height: 10),
          for (final module in step.modules)
            _ModuleRow(
              module: module,
              onTap: () => _openModule(context, step, module),
            ),
        ],

        const SizedBox(height: 28),
        Center(
          child: TextButton(
            onPressed: () => _delete(context, ref),
            child: Text(
              'Delete roadmap',
              style: TextStyle(color: errorColor),
            ),
          ),
        ),
      ],
    );
  }
}

/// 6.0 -> "6", 1.5 -> "1.5".
String _number(double value) =>
    value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);

/// "in_progress" -> "In progress". Formatting only, no fixed list of names.
String _statusLabel(String status) {
  final text = status.replaceAll('_', ' ').trim();
  if (text.isEmpty) return '';
  return text[0].toUpperCase() + text.substring(1);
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
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: child,
    );
  }
}

class _ModuleRow extends StatelessWidget {
  final RoadmapModule module;
  final bool highlight;
  final VoidCallback onTap;

  const _ModuleRow({
    required this.module,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final done = module.isCompleted;
    final status = _statusLabel(module.status);

    final details = [
      if (status.isNotEmpty) status,
      if (module.week != null) 'Week ${module.week}',
      if (module.dueDate != null) 'Due ${module.dueDate}',
      if (done && module.bestScore != null)
        'Best score ${module.bestScore!.round()}%',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: highlight
                ? actionHighlight.withValues(alpha: 0.08)
                : surfaceCards,
            borderRadius: BorderRadius.circular(kCardRadius),
            border: Border.all(
              color: highlight ? actionHighlight : glossOutline,
            ),
          ),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? successColor : mutedTextColor,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Module ${module.moduleIndex}: ${module.title}',
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        details,
                        style: TextStyle(color: mutedTextColor, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: mutedTextColor),
            ],
          ),
        ),
      ),
    );
  }
}

/// No roadmap yet. Scrollable so the layout works on small screens.
class _EmptyView extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyView({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Icon(Icons.route_outlined, size: 48, color: mutedTextColor),
        const SizedBox(height: 16),
        Text(
          'No roadmap yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: onSurfaceColor,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick a goal and how many hours you can study each week, and we '
          'will plan your modules week by week.',
          textAlign: TextAlign.center,
          style: TextStyle(color: mutedTextColor, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: onCreate,
          style: ElevatedButton.styleFrom(
            backgroundColor: actionHighlight,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kCardRadius),
            ),
          ),
          child: const Text(
            'Create my roadmap',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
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
              style: TextStyle(color: errorColor, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: actionHighlight,
                foregroundColor: Colors.white,
              ),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for new study hours per week. Pops with the number, or null.
class _ChangeHoursDialog extends StatefulWidget {
  final double initialHours;

  const _ChangeHoursDialog({required this.initialHours});

  @override
  State<_ChangeHoursDialog> createState() => _ChangeHoursDialogState();
}

class _ChangeHoursDialogState extends State<_ChangeHoursDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: _number(widget.initialHours));

  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = double.tryParse(_controller.text.trim());

    if (value == null || value <= 0) {
      setState(() {
        _error = 'Enter a number of hours above 0.';
      });
      return;
    }

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: surfaceCards,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
      ),
      title: Text(
        'Study hours per week',
        style: TextStyle(color: onSurfaceColor, fontWeight: FontWeight.w700),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(color: onSurfaceColor),
        decoration: InputDecoration(
          hintText: 'For example 6',
          errorText: _error,
          hintStyle: TextStyle(color: mutedTextColor),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: mutedTextColor)),
        ),
        TextButton(
          onPressed: _save,
          child: Text('Save', style: TextStyle(color: actionHighlight)),
        ),
      ],
    );
  }
}