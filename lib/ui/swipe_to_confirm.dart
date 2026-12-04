import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'oxro_localization.dart';
import 'theme.dart';

/// Drag to confirm. Assistive technology exposes an explicit confirm action.
class SwipeToConfirm extends StatefulWidget {
  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.savingLabel,
    required this.confirmedLabel,
    required this.destinationIcon,
    required this.onConfirmed,
    this.onFeedbackComplete,
  });

  final String label;
  final String savingLabel;
  final String confirmedLabel;
  final IconData destinationIcon;
  final Future<bool> Function()? onConfirmed;
  final VoidCallback? onFeedbackComplete;

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm> {
  static const _thumbSize = 50.0;
  static const _inset = 7.0;
  static const _threshold = .92;
  static const _successHold = Duration(milliseconds: 420);

  double _progress = 0;
  bool _dragging = false;
  bool _submitting = false;
  bool _confirmed = false;
  bool _retry = false;

  bool get _enabled =>
      widget.onConfirmed != null && !_submitting && !_confirmed;

  @override
  void didUpdateWidget(covariant SwipeToConfirm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _dragging) {
      _dragging = false;
      _progress = 0;
    }
  }

  void _move(double delta, double travel) {
    if (!_enabled || travel <= 0) return;
    final next = (_progress + delta / travel).clamp(0.0, 1.0).toDouble();
    if (_progress < _threshold && next >= _threshold) {
      unawaited(HapticFeedback.selectionClick());
    }
    setState(() => _progress = next);
  }

  void _reset() {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _progress = 0;
    });
  }

  void _release() {
    if (_progress >= _threshold) {
      unawaited(_confirm());
    } else {
      _reset();
    }
  }

  Future<void> _confirm() async {
    final action = widget.onConfirmed;
    if (!_enabled || action == null) return;
    setState(() {
      _dragging = false;
      _submitting = true;
      _retry = false;
      _progress = 1;
    });
    unawaited(HapticFeedback.mediumImpact());

    var succeeded = false;
    try {
      succeeded = await action();
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _confirmed = succeeded;
          _retry = !succeeded;
          _progress = succeeded ? 1 : 0;
        });
      }
    }

    if (!mounted || !succeeded) return;
    unawaited(HapticFeedback.lightImpact());
    if (!MediaQuery.disableAnimationsOf(context)) {
      await Future<void>.delayed(_successHold);
    }
    if (mounted) widget.onFeedbackComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final holding = _submitting || _confirmed;
    final active = enabled || holding;
    final atEnd = _progress >= _threshold;
    final labelBehindThumb = holding || _progress >= .5;
    final localizedLabel = oxroTr(context, widget.label);
    final actionTitle = localizedLabel.split('•').last.trim();
    final title = _confirmed
        ? widget.confirmedLabel
        : _submitting
            ? widget.savingLabel
            : atEnd
                ? 'Release to confirm'
                : labelBehindThumb
                    ? 'Keep sliding'
                    : actionTitle;
    final instruction = enabled && !_dragging && !holding
        ? (_retry ? 'Swipe to try again' : 'Swipe to confirm')
        : null;
    final height = (MediaQuery.textScalerOf(context).scale(14) * 2 + 38)
        .clamp(66.0, 102.0)
        .toDouble();
    final radius = BorderRadius.circular(height / 2);
    final movement = reducedMotion || _dragging
        ? Duration.zero
        : const Duration(milliseconds: 250);
    final feedback = reducedMotion ? Duration.zero : const Duration(milliseconds: 170);
    final dark = context.dark;
    final trackColors = _confirmed
        ? dark
            ? const [Color(0xff183b31), Color(0xff152820)]
            : const [Color(0xffe5f5eb), Color(0xfff5fbf7)]
        : dark
            ? const [Color(0xff223147), Color(0xff172234)]
            : const [Color(0xfffbfdff), Color(0xffedf3fc)];
    final border = _confirmed
        ? context.success.withValues(alpha: .35)
        : dark ? const Color(0xff3b4c65) : const Color(0xffccdaee);
    final titleColor = _confirmed
        ? context.success
        : active
            ? (dark ? Colors.white : Oxro.navy)
            : context.colors.onSurfaceVariant;
    final progressColors = dark
        ? const [Color(0xff2b4264), Color(0xff345983)]
        : const [Color(0xffe9f1ff), Color(0xffd8e7ff)];
    final gripColors = _confirmed
        ? const [Color(0xff247452), Color(0xff155239)]
        : active
            ? atEnd
                ? const [Color(0xff285f9d), Color(0xff153e71)]
                : const [Color(0xff254d7d), Color(0xff0c2548)]
            : [context.colors.outlineVariant, context.colors.outlineVariant];

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: holding ? oxroTr(context, title) : localizedLabel,
      hint: enabled ? 'Swipe the handle to the right' : null,
      liveRegion: holding,
      customSemanticsActions: enabled
          ? {
              CustomSemanticsAction(label: actionTitle): () {
                unawaited(_confirm());
              },
            }
          : null,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final travel = (constraints.maxWidth - _thumbSize - 2 * _inset)
                  .clamp(0.0, double.infinity)
                  .toDouble();
              final thumbLeft = _inset + travel * _progress;
              final canDrag = enabled && travel > 0;
              final labelOpacity = _dragging && !labelBehindThumb
                  ? (1 - _progress * 3).clamp(0.0, 1.0).toDouble()
                  : 1.0;
              return DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: [
                    if (active)
                      BoxShadow(
                        color: Oxro.navy.withValues(alpha: dark ? .22 : .10),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: AnimatedContainer(
                    duration: feedback,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: trackColors,
                      ),
                    ),
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: movement,
                          curve: Curves.easeOutCubic,
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: _inset + _thumbSize / 2 + travel * _progress,
                          child: AnimatedOpacity(
                            duration: feedback,
                            opacity: _confirmed || _progress == 0 ? 0 : 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: progressColors),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: radius,
                                border: Border.all(color: border),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 14,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: AnimatedOpacity(
                              duration: feedback,
                              opacity: holding || _progress > .72 ? 0 : 1,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: border),
                                ),
                                child: Icon(
                                  widget.destinationIcon,
                                  size: 18,
                                  color: active ? titleColor : context.colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          left: labelBehindThumb ? 20 : thumbLeft + _thumbSize + 13,
                          right: labelBehindThumb ? constraints.maxWidth - thumbLeft + 12 : 61,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AnimatedOpacity(
                              duration: feedback,
                              opacity: labelOpacity,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  OxroText(
                                    title,
                                    maxLines: instruction == null ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: titleColor,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                    ),
                                  ),
                                  if (instruction != null) ...[
                                    const SizedBox(height: 4),
                                    OxroText(
                                      instruction,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: context.colors.onSurfaceVariant,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        height: 1.15,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: movement,
                          curve: Curves.easeOutCubic,
                          left: thumbLeft,
                          top: (height - _thumbSize) / 2,
                          width: _thumbSize,
                          height: _thumbSize,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onHorizontalDragStart: canDrag
                                ? (_) => setState(() {
                                    _dragging = true;
                                    _retry = false;
                                  })
                                : null,
                            onHorizontalDragUpdate: canDrag
                                ? (details) => _move(details.delta.dx, travel)
                                : null,
                            onHorizontalDragCancel: canDrag ? _reset : null,
                            onHorizontalDragEnd: canDrag ? (_) => _release() : null,
                            child: AnimatedContainer(
                              duration: feedback,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: gripColors,
                                ),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: dark ? .16 : .33),
                                ),
                                boxShadow: [
                                  if (active)
                                    BoxShadow(
                                      color: gripColors.last.withValues(alpha: .24),
                                      blurRadius: 7,
                                      offset: const Offset(0, 3),
                                    ),
                                ],
                              ),
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration: feedback,
                                  switchInCurve: Curves.easeOutBack,
                                  transitionBuilder: (child, animation) => ScaleTransition(
                                    scale: Tween<double>(begin: .75, end: 1).animate(animation),
                                    child: child,
                                  ),
                                  child: _submitting
                                      ? const SizedBox.square(
                                          key: ValueKey('saving'),
                                          dimension: 19,
                                          child: CircularProgressIndicator(
                                            color: Colors.white, strokeWidth: 2.25,
                                          ),
                                        )
                                      : Icon(
                                          _confirmed ? Icons.check_rounded : Icons.arrow_forward_rounded,
                                          key: ValueKey(_confirmed),
                                          size: 22,
                                          color: active ? Colors.white : context.colors.onSurfaceVariant,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
