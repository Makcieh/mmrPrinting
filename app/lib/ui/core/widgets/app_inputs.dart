import 'package:flutter/material.dart';

import '../../../domain/models/models.dart';
import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';

/// Form field with explicit label above the input (per Stitch Craft System spec).
class AppLabeledField extends StatelessWidget {
  const AppLabeledField({
    super.key,
    required this.label,
    required this.child,
    this.requiredField = false,
    this.helperText,
    this.trailingLabelAction,
  });

  final String label;
  final Widget child;
  final bool requiredField;
  final String? helperText;
  final Widget? trailingLabelAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: RichText(
                text: TextSpan(
                  text: label,
                  style: AppTypography.labelMd,
                  children: requiredField
                      ? const [
                          TextSpan(
                            text: ' *',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ]
                      : const [],
                ),
              ),
            ),
            ?trailingLabelAction,
          ],
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        child,
        if (helperText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(helperText!, style: AppTypography.bodySm),
        ],
      ],
    );
  }
}

/// Animated 3-step indicator used across New Print wizard screens
/// (`Service -> Design -> Quote`). Supports both light and dark VFX headers.
class AppStepProgressHeader extends StatelessWidget {
  const AppStepProgressHeader({
    super.key,
    required this.currentStep,
    this.steps = const ['Service', 'Design', 'Quote'],
    this.onDark = true,
  });

  /// 1-based step index (1..3)
  final int currentStep;
  final List<String> steps;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final activeBarColor = onDark ? AppColors.vfxIce : AppColors.accent;
    final inactiveBarColor =
        onDark ? AppColors.surface.withValues(alpha: 0.25) : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'New print',
              style: AppTypography.labelMd.copyWith(
                color: onDark ? AppColors.surface : AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              'Step $currentStep of ${steps.length}',
              style: AppTypography.labelSm.copyWith(
                color: onDark ? AppColors.vfxIce : AppColors.accent,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedProgressBar(
                      value: i < currentStep ? 1.0 : 0.0,
                      height: 4,
                      color: activeBarColor,
                      trackColor: inactiveBarColor,
                    ),
                    const SizedBox(height: 5),
                    AnimatedDefaultTextStyle(
                      duration: AppMotion.fast,
                      style: AppTypography.bodySm.copyWith(
                        fontWeight: i + 1 == currentStep
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: onDark
                            ? (i + 1 <= currentStep
                                ? AppColors.vfxIce
                                : AppColors.surface.withValues(alpha: 0.72))
                            : (i + 1 <= currentStep
                                ? AppColors.primary
                                : AppColors.secondary),
                      ),
                      child: Text(steps[i]),
                    ),
                  ],
                ),
              ),
              if (i < steps.length - 1) const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }
}

/// Animated 4-stage live order tracker (`Quoted -> Proof -> Printing -> Pickup`).
class AppOrderTrackerBar extends StatelessWidget {
  const AppOrderTrackerBar({super.key, required this.status});

  final OrderStatus status;

  static const _stages = ['Quoted', 'Proof', 'Printing', 'Pickup'];

  @override
  Widget build(BuildContext context) {
    final activeIdx = status.stageIndex.clamp(0, 3);
    final isDone = status == OrderStatus.completed;
    final activeColor = (isDone || status == OrderStatus.pickupReady)
        ? AppColors.success
        : AppColors.accent;

    return Row(
      children: [
        for (var i = 0; i < _stages.length; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedProgressBar(
                  value: (isDone || i <= activeIdx) ? 1.0 : 0.0,
                  height: 4,
                  color: activeColor,
                  trackColor: AppColors.border,
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    if (i == activeIdx && !isDone) ...[
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: activeColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        _stages[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          fontSize: 11,
                          fontWeight:
                              i == activeIdx ? FontWeight.w600 : FontWeight.w400,
                          color: i <= activeIdx || isDone
                              ? AppColors.primary
                              : AppColors.tertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (i < _stages.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

/// Adaptive full-width workspace wrapper.
/// Allows every screen's header and background to span cleanly across tablet
/// and desktop viewports while individual screens use [AdaptivePageContainer]
/// for readable desktop max-widths.
class MobileSafeBody extends StatelessWidget {
  const MobileSafeBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
