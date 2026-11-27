/// Studio Tactile Feedback Primitive: `PressableScale`.
///
/// Compresses smoothly to `scale(0.97)` in 90ms with haptic confirmation,
/// respects `MediaQuery.disableAnimations` (reduced motion), and enforces
/// Material 3 `48dp` minimum touch targets when requested.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum EcosyHapticKind {
  none,
  selection,
  light,
  medium,
}

class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.haptic = EcosyHapticKind.light,
    this.hapticsEnabled = true,
    this.activeScale = 0.97,
    this.semanticLabel,
    this.minTouchSize = 0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final EcosyHapticKind haptic;
  final bool hapticsEnabled;
  final double activeScale;
  final String? semanticLabel;
  final double minTouchSize;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _triggerHaptic() {
    if (!widget.hapticsEnabled) return;
    switch (widget.haptic) {
      case EcosyHapticKind.none:
        return;
      case EcosyHapticKind.selection:
        HapticFeedback.selectionClick();
      case EcosyHapticKind.light:
        HapticFeedback.lightImpact();
      case EcosyHapticKind.medium:
        HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final canInteract = widget.enabled && (widget.onTap != null || widget.onLongPress != null);
    final scale = (!reduceMotion && _pressed && canInteract) ? widget.activeScale : 1.0;

    Widget content = AnimatedScale(
      scale: scale,
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 90),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: widget.enabled ? 1.0 : 0.48,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );

    if (widget.minTouchSize > 0) {
      content = ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: widget.minTouchSize,
          minHeight: widget.minTouchSize,
        ),
        child: content,
      );
    }

    return Semantics(
      button: true,
      enabled: canInteract,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: canInteract ? (_) => setState(() => _pressed = true) : null,
        onTapUp: canInteract ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: canInteract ? () => setState(() => _pressed = false) : null,
        onTap: canInteract
            ? () {
                _triggerHaptic();
                widget.onTap?.call();
              }
            : null,
        onLongPress: canInteract && widget.onLongPress != null
            ? () {
                _triggerHaptic();
                widget.onLongPress?.call();
              }
            : null,
        child: content,
      ),
    );
  }
}
