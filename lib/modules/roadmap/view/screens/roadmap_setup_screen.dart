import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../services/providers/curriculum_provider.dart';
import '../../../../services/providers/roadmap_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/roadmap_model.dart';

/// Create a study roadmap: pick a destination and the study hours per week.
///
/// No route extra. Data: roadmapDestinationsProvider (GET roadmap/destinations)
/// and roadmapProvider.notifier.create (POST roadmap).
///
/// POST roadmap takes the destination as text matched by the server (the doc
/// example is "load control"), so the app sends the picked destination's name.
/// After a successful create the roadmapProvider already holds the new
/// roadmap, so the screen just goes back to the roadmap screen.
class RoadmapSetupScreen extends ConsumerStatefulWidget {
  const RoadmapSetupScreen({super.key});

  @override
  ConsumerState<RoadmapSetupScreen> createState() => _RoadmapSetupScreenState();
}

class _RoadmapSetupScreenState extends ConsumerState<RoadmapSetupScreen> {
  static const List<int> _quickHours = [2, 4, 6, 8, 10];

  // The doc example uses 6 hours per week.
  final TextEditingController _hoursController =
      TextEditingController(text: '6');

  int? _selectedId;
  bool _autoSelected = false;
  bool _saving = false;

  @override
  void dispose() {
    _hoursController.dispose();
    super.dispose();
  }

  double? get _hours {
    final value = double.tryParse(_hoursController.text.trim());
    return value != null && value > 0 ? value : null;
  }

  Future<void> _create(List<RoadmapDestination> destinations) async {
    final hours = _hours;
    final selected = destinations.where((d) => d.id == _selectedId).toList();

    if (hours == null || selected.isEmpty) return;

    setState(() {
      _saving = true;
    });

    try {
      await ref
          .read(roadmapProvider.notifier)
          .create(selected.first.name, hours);

      if (!mounted) return;

      context.pop();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(curriculumErrorMessage(
            e,
            fallback: 'Could not create your roadmap. Please try again.',
          )),
          backgroundColor: errorColor,
        ),
      );

      setState(() {
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final destinationsAsync = ref.watch(roadmapDestinationsProvider);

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
                    onPressed: _saving ? null : () => context.pop(),
                  ),
                  Text(
                    'Create my roadmap',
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
              child: destinationsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback: 'Could not load the goals. Please try again.',
                  ),
                  onRetry: () => ref.invalidate(roadmapDestinationsProvider),
                ),
                data: _buildForm,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(List<RoadmapDestination> destinations) {
    if (destinations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No roadmap goals are available yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedTextColor, fontSize: 14),
          ),
        ),
      );
    }

    // With only one goal there is nothing to choose.
    if (!_autoSelected) {
      _autoSelected = true;
      if (destinations.length == 1) _selectedId = destinations.first.id;
    }

    final selected = destinations.where((d) => d.id == _selectedId).toList();
    final hours = _hours;
    final estimate = selected.isNotEmpty &&
            hours != null &&
            selected.first.estimatedHours != null
        ? (selected.first.estimatedHours! / hours).ceil()
        : null;

    final canCreate = selected.isNotEmpty && hours != null && !_saving;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            children: [
              _SectionTitle('Your goal'),
              const SizedBox(height: 10),
              for (final d in destinations)
                _DestinationTile(
                  destination: d,
                  selected: d.id == _selectedId,
                  onTap: _saving
                      ? null
                      : () => setState(() => _selectedId = d.id),
                ),
              const SizedBox(height: 20),
              _SectionTitle('Study hours per week'),
              const SizedBox(height: 10),
              TextField(
                controller: _hoursController,
                enabled: !_saving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: onSurfaceColor),
                decoration: InputDecoration(
                  hintText: 'For example 6',
                  hintStyle: TextStyle(color: mutedTextColor),
                  suffixText: 'hours',
                  suffixStyle: TextStyle(color: mutedTextColor),
                  filled: true,
                  fillColor: surfaceCards,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kCardRadius),
                    borderSide: BorderSide(color: glossOutline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kCardRadius),
                    borderSide: BorderSide(color: glossOutline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kCardRadius),
                    borderSide: BorderSide(color: actionHighlight),
                  ),
                  errorText: hours == null && _hoursController.text.isNotEmpty
                      ? 'Enter a number of hours above 0.'
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final h in _quickHours)
                    ChoiceChip(
                      label: Text('$h h'),
                      selected: hours == h.toDouble(),
                      onSelected: _saving
                          ? null
                          : (_) => setState(() {
                                _hoursController.text = '$h';
                              }),
                      backgroundColor: surfaceCards,
                      selectedColor: actionHighlight.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color: hours == h.toDouble()
                            ? actionHighlight
                            : onSurfaceColor,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                        color: hours == h.toDouble()
                            ? actionHighlight
                            : glossOutline,
                      ),
                    ),
                ],
              ),
              if (estimate != null) ...[
                const SizedBox(height: 14),
                Text(
                  'At ${_number(hours!)} hours per week, this is about '
                  '$estimate ${estimate == 1 ? 'week' : 'weeks'} of study.',
                  style: TextStyle(color: mutedTextColor, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: canCreate ? () => _create(destinations) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: actionHighlight,
                foregroundColor: Colors.white,
                disabledBackgroundColor: surfaceCards,
                disabledForegroundColor: mutedTextColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kCardRadius),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Text(
                      'Create roadmap',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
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

class _DestinationTile extends StatelessWidget {
  final RoadmapDestination destination;
  final bool selected;
  final VoidCallback? onTap;

  const _DestinationTile({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final facts = [
      if (destination.coursesCount != null)
        '${destination.coursesCount} '
            '${destination.coursesCount == 1 ? 'course' : 'courses'}',
      if (destination.modulesCount != null)
        '${destination.modulesCount} modules',
      if (destination.estimatedHours != null)
        'about ${destination.estimatedHours} hours',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? actionHighlight.withValues(alpha: 0.08)
                : surfaceCards,
            borderRadius: BorderRadius.circular(kCardRadius),
            border: Border.all(
              color: selected ? actionHighlight : glossOutline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 20,
                  color: selected ? actionHighlight : mutedTextColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destination.name,
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (destination.description != null &&
                        destination.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        destination.description!,
                        style: TextStyle(
                          color: mutedTextColor,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                    if (facts.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        facts,
                        style: TextStyle(color: mutedTextColor, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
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