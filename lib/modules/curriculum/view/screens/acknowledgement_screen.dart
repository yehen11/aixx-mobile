import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';

/// Everything the screen needs, taken from the curriculum the caller already
/// loaded. The texts come from the API: never hard-code the disclaimer.
class AcknowledgementArgs {
  final String courseSlug;
  final String courseTitle;
  final String boundaryStatement;
  final String safetyBoundary;
  final String version;

  const AcknowledgementArgs({
    required this.courseSlug,
    required this.courseTitle,
    required this.boundaryStatement,
    required this.safetyBoundary,
    required this.version,
  });
}

/// Training boundary acknowledgement (POST /courses/{slug}/acknowledge).
/// Pops with `true` once the acknowledgement is saved, so the caller can
/// continue (for example to the certification assessment). Going back
/// without accepting pops with null.
class AcknowledgementScreen extends ConsumerStatefulWidget {
  final AcknowledgementArgs args;

  const AcknowledgementScreen({super.key, required this.args});

  @override
  ConsumerState<AcknowledgementScreen> createState() =>
      _AcknowledgementScreenState();
}

class _AcknowledgementScreenState extends ConsumerState<AcknowledgementScreen> {
  bool _accepted = false;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await acknowledgeCourse(ref, widget.args.courseSlug);
      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = curriculumErrorMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: _busy ? null : () => context.pop()),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: actionHighlight.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(kCardRadius),
                        border: Border.all(
                          color: actionHighlight.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.verified_user_outlined,
                        color: actionHighlight,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Before you continue',
                      style: TextStyle(
                        color: onSurfaceColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      args.courseTitle,
                      style: TextStyle(color: mutedTextColor, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    if (args.boundaryStatement.isNotEmpty)
                      _TextCard(
                        title: 'Training boundary',
                        text: args.boundaryStatement,
                        highlight: true,
                      ),
                    if (args.safetyBoundary.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _TextCard(
                        title: 'Safety boundary',
                        text: args.safetyBoundary,
                      ),
                    ],
                    if (args.version.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Version ${args.version}',
                        style: TextStyle(color: mutedTextColor, fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 20),
                    InkWell(
                      borderRadius: BorderRadius.circular(kCardRadius),
                      onTap: _busy
                          ? null
                          : () => setState(() => _accepted = !_accepted),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: _accepted,
                              activeColor: actionHighlight,
                              side: BorderSide(color: mutedTextColor),
                              onChanged: _busy
                                  ? null
                                  : (v) => setState(() => _accepted = v ?? false),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  'I have read and understand the training '
                                  'boundary above.',
                                  style: TextStyle(
                                    color: onSurfaceColor,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: TextStyle(color: errorColor, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: (_accepted && !_busy) ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: actionHighlight,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        actionHighlight.withValues(alpha: 0.3),
                    disabledForegroundColor:
                        Colors.white.withValues(alpha: 0.6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(kCardRadius),
                    ),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'I understand',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback? onBack;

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
            'Acknowledgement',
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

class _TextCard extends StatelessWidget {
  final String title;
  final String text;
  final bool highlight;

  const _TextCard({
    required this.title,
    required this.text,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(
          color: highlight
              ? actionHighlight.withValues(alpha: 0.4)
              : glossOutline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: highlight ? actionHighlight : mutedTextColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: TextStyle(color: onSurfaceColor, fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }
}