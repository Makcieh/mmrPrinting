import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';

/// Fluid Shared-Axis + Z-Depth transition used for every route push/pop.
///
/// Incoming screen glides 7% from the trailing edge with a subtle 0.96 -> 1.0
/// elevation scale and crisp ease-out opacity; outgoing screen drifts 3.5%
/// backward with a subtle scale-down to 0.975 for layered spatial continuity.
Widget mmrSharedAxisTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (AppMotion.reduceMotion(context)) {
    return FadeTransition(opacity: animation, child: child);
  }

  final incoming = CurvedAnimation(
    parent: animation,
    curve: AppMotion.screenCurve,
    reverseCurve: AppMotion.exit,
  );
  final outgoing = CurvedAnimation(
    parent: secondaryAnimation,
    curve: AppMotion.standardCurve,
  );

  return SlideTransition(
    position: Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.035, 0),
    ).animate(outgoing),
    child: ScaleTransition(
      scale: Tween<double>(begin: 1.0, end: 0.975).animate(outgoing),
      child: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.55).animate(outgoing),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.075, 0),
            end: Offset.zero,
          ).animate(incoming),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.965, end: 1.0).animate(incoming),
            child: FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
              ),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Applies [mmrSharedAxisTransition] to any MaterialPageRoute.
class MmrPageTransitionsBuilder extends PageTransitionsBuilder {
  const MmrPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return mmrSharedAxisTransition(
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// Tactile press feedback: scales the child down while a pointer is held and
/// springs back on release. Uses a raw [Listener] so it never competes with
/// the child's own tap/drag gesture recognizers.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = AppMotion.pressScaleButton,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: (_pressed && !reduce) ? widget.pressedScale : 1.0,
        duration: _pressed ? AppMotion.instant : AppMotion.fast,
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Light haptic tick for selections (chips, steppers, toggles). No-op on web.
void selectionHaptic() => HapticFeedback.selectionClick();

/// Slightly stronger haptic for committing actions (primary buttons).
void commitHaptic() => HapticFeedback.lightImpact();

/// Staggered entrance: fades and lifts content 12px into place.
class AppEntrance extends StatefulWidget {
  const AppEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.offsetY = 12,
  });

  final Widget child;
  final int index;
  final double offsetY;

  @override
  State<AppEntrance> createState() => _AppEntranceState();
}

class _AppEntranceState extends State<AppEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    final steps = widget.index.clamp(0, AppMotion.staggerMaxItems);
    final delay = AppMotion.staggerStep * steps;
    final total = delay + AppMotion.slow;
    _controller = AnimationController(vsync: this, duration: total);
    final start = delay.inMicroseconds / total.inMicroseconds;
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: AppMotion.emphasized),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.offsetY),
            child: child,
          ),
        );
      },
    );
  }
}

/// Rounded progress bar that tweens smoothly to each new [value] (0..1).
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color,
    this.trackColor,
  });

  final double value;
  final double height;
  final Color? color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.accent;
    final effectiveTrack = trackColor ?? AppColors.borderSubtle;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: AppMotion.reduceMotion(context)
          ? Duration.zero
          : AppMotion.progress,
      curve: AppMotion.emphasized,
      builder: (context, v, _) {
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: effectiveTrack,
            borderRadius: AppRadius.brFull,
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: v,
            child: Container(
              decoration: BoxDecoration(
                color: effectiveColor,
                borderRadius: AppRadius.brFull,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Directional slide + subtle scale + fade transition whenever [index] changes
/// (bottom-nav / sidebar tabs), keeping a single StatefulNavigationShell child.
class FadeOnIndexChange extends StatefulWidget {
  const FadeOnIndexChange({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<FadeOnIndexChange> createState() => _FadeOnIndexChangeState();
}

class _FadeOnIndexChangeState extends State<FadeOnIndexChange>
    with SingleTickerProviderStateMixin {
  int _direction = 1;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.normal,
    value: 1,
  );

  @override
  void didUpdateWidget(covariant FadeOnIndexChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index && !AppMotion.reduceMotion(context)) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.screenCurve,
    );
    return AnimatedBuilder(
      animation: curve,
      child: widget.child,
      builder: (context, child) {
        final t = curve.value;
        final dx = (1 - t) * 18.0 * _direction;
        final dy = (1 - t) * 5.0;
        final scale = 0.988 + 0.012 * t;
        return Opacity(
          opacity: (0.2 + 0.8 * t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

/// Counts smoothly between integer values (KPIs, quantities, badges).
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.style,
    this.prefix = '',
    this.suffix = '',
  });

  final int value;
  final TextStyle style;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: AppMotion.reduceMotion(context)
          ? Duration.zero
          : AppMotion.progress,
      curve: AppMotion.emphasized,
      builder: (context, v, _) => Text(
        '$prefix${v.round()}$suffix',
        style: style.copyWith(fontFeatures: AppTypography.tabular),
      ),
    );
  }
}
