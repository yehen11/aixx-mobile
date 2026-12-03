import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../services/providers/curriculum_provider.dart';
import '../../../../themes/utils.dart';
import '../../model/knowledge_check_model.dart';
import '../../model/module_steps_model.dart';

/// Max answer length accepted by the API.
const int _kMaxAnswerLength = 2000;

/// Knowledge checks for one module. Free text, not scored: after answering,
/// the learner sees a suggested answer to compare with. The 'check' step is
/// completed from here once every check is answered (the server answers 422
/// until then).
class KnowledgeChecksScreen extends ConsumerStatefulWidget {
  final ModuleArgs args;

  const KnowledgeChecksScreen({super.key, required this.args});

  @override
  ConsumerState<KnowledgeChecksScreen> createState() =>
      _KnowledgeChecksScreenState();
}

class _KnowledgeChecksScreenState extends ConsumerState<KnowledgeChecksScreen> {
  bool _completing = false;

  ModuleArgs get _args => widget.args;

  Future<void> _complete() async {
    setState(() => _completing = true);
    try {
      await ref
          .read(lessonProvider(_args).notifier)
          .completeStep(ModuleStep.check);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _completing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(curriculumErrorMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final checksAsync = ref.watch(knowledgeChecksProvider(_args));
    final stepDone = ref
            .watch(lessonProvider(_args))
            .valueOrNull
            ?.steps
            ?.isCompleted(ModuleStep.check) ??
        false;

    return Scaffold(
      backgroundColor: canvasBase,
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: () => context.pop()),
            Expanded(
              child: checksAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _ErrorView(
                  message: curriculumErrorMessage(
                    error,
                    fallback: 'Could not load the knowledge checks.',
                  ),
                  onRetry: () => ref.invalidate(knowledgeChecksProvider(_args)),
                ),
                data: (data) => _buildList(data, stepDone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(KnowledgeChecksModel data, bool stepDone) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            children: [
              Text(
                data.title,
                style: TextStyle(
                  color: onSurfaceColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Answer in your own words. These checks are not scored: you '
                'will see a suggested answer to compare with after you submit.',
                style: TextStyle(
                  color: mutedTextColor,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: data.total == 0
                            ? 0
                            : data.answeredCount / data.total,
                        minHeight: 5,
                        backgroundColor: surfaceCards,
                        valueColor: AlwaysStoppedAnimation(successColor),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${data.answeredCount} of ${data.total} answered',
                    style: TextStyle(color: mutedTextColor, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (data.checks.isEmpty)
                Text('No knowledge checks for this module.',
                    style: TextStyle(color: mutedTextColor)),
              ...data.checks.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _CheckCard(
                    key: ValueKey(c.id),
                    args: _args,
                    check: c,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: (data.allAnswered && !stepDone && !_completing)
                  ? _complete
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: actionHighlight,
                foregroundColor: Colors.white,
                disabledBackgroundColor: actionHighlight.withValues(alpha: 0.3),
                disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(kCardRadius),
                ),
              ),
              child: _completing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      stepDone
                          ? 'Knowledge check completed'
                          : 'Complete knowledge check',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One question: a text field until answered, then the learner's answer and
/// the suggested answer.
class _CheckCard extends ConsumerStatefulWidget {
  final ModuleArgs args;
  final KnowledgeCheckModel check;

  const _CheckCard({super.key, required this.args, required this.check});

  @override
  ConsumerState<_CheckCard> createState() => _CheckCardState();
}

class _CheckCardState extends ConsumerState<_CheckCard> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  bool _editing = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startEdit() {
    _controller.text = widget.check.yourAnswer ?? '';
    setState(() {
      _editing = true;
      _error = null;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editing = false;
      _error = null;
    });
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Please write your answer first.');
      return;
    }

    // Nothing changed: no need to call the server.
    if (_editing && text == (widget.check.yourAnswer ?? '').trim()) {
      _cancelEdit();
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      // A second submission replaces the first (the server keeps the history
      // and the latest answer counts). The list updates from the response.
      await ref
          .read(knowledgeChecksProvider(widget.args).notifier)
          .answer(widget.check.id, text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _editing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = curriculumErrorMessage(e);
      });
    }
  }

  InputDecoration get _fieldDecoration => InputDecoration(
        hintText: 'Write your answer...',
        hintStyle: TextStyle(color: mutedTextColor),
        counterStyle: TextStyle(color: mutedTextColor, fontSize: 11),
        filled: true,
        fillColor: canvasBase,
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
      );

  Widget _spinner() => const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );

  @override
  Widget build(BuildContext context) {
    final check = widget.check;
    final hasSuggested =
        check.suggestedAnswer != null && check.suggestedAnswer!.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceCards,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(
          color: check.answered
              ? successColor.withValues(alpha: 0.4)
              : glossOutline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Question ${check.number}',
                style: TextStyle(
                  color: actionHighlight,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              if (check.answered)
                Icon(Icons.check_circle, size: 18, color: successColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            check.question,
            style: TextStyle(
              color: onSurfaceColor,
              fontWeight: FontWeight.w600,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),

          // Answered and not editing: show both answers and an Edit button.
          if (check.answered && !_editing) ...[
            _AnswerBlock(
              label: 'Your answer',
              text: check.yourAnswer ?? '',
              color: onSurfaceColor,
            ),
            if (hasSuggested) ...[
              const SizedBox(height: 10),
              _AnswerBlock(
                label: 'Suggested answer',
                text: check.suggestedAnswer!,
                color: successColor,
              ),
            ],
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _startEdit,
                icon: Icon(Icons.edit_outlined,
                    size: 16, color: actionHighlight),
                label: Text(
                  'Edit answer',
                  style: TextStyle(color: actionHighlight, fontSize: 13),
                ),
              ),
            ),
          ] else ...[
            // Editing: keep the suggested answer visible to compare with.
            if (check.answered && hasSuggested) ...[
              _AnswerBlock(
                label: 'Suggested answer',
                text: check.suggestedAnswer!,
                color: successColor,
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _controller,
              enabled: !_busy,
              minLines: 3,
              maxLines: 6,
              maxLength: _kMaxAnswerLength,
              style: TextStyle(color: onSurfaceColor, fontSize: 14),
              cursorColor: actionHighlight,
              decoration: _fieldDecoration,
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(_error!, style: TextStyle(color: errorColor, fontSize: 12)),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (_editing) ...[
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: _busy ? null : _cancelEdit,
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: glossOutline),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(kCardRadius),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(color: onSurfaceColor),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _busy ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: actionHighlight,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor:
                            actionHighlight.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(kCardRadius),
                        ),
                      ),
                      child: _busy
                          ? _spinner()
                          : Text(
                              _editing ? 'Save answer' : 'Submit answer',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AnswerBlock extends StatelessWidget {
  final String label;
  final String text;
  final Color color;

  const _AnswerBlock({
    required this.label,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: canvasBase,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: glossOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: TextStyle(color: onSurfaceColor, fontSize: 13, height: 1.5),
          ),
        ],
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
            'Knowledge checks',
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