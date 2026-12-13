import 'package:flutter/material.dart';

import '../../../domain/models/models.dart';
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

/// 3-step indicator used across New Print wizard screens (`Service -> Design -> Quote`).
class AppStepProgressHeader extends StatelessWidget {
  const AppStepProgressHeader({
    super.key,
    required this.currentStep,
    this.steps = const ['Service', 'Design', 'Quote'],
  });

  /// 1-based step index (1..3)
  final int currentStep;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('New print', style: AppTypography.labelMd),
            Text(
              'Step $currentStep of ${steps.length}',
              style: AppTypography.labelSm.copyWith(color: AppColors.accent),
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
                    AnimatedContainer(
                      duration: AppMotion.normal,
                      height: 4,
                      decoration: BoxDecoration(
                        color: i < currentStep
                            ? AppColors.accent
                            : AppColors.border,
                        borderRadius: AppRadius.brFull,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      steps[i],
                      style: AppTypography.bodySm.copyWith(
                        fontWeight: i + 1 == currentStep
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: i + 1 == currentStep
                            ? AppColors.primary
                            : AppColors.secondary,
                      ),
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

/// 4-stage live order tracker (`Quoted -> Proof -> Printing -> Pickup`).
class AppOrderTrackerBar extends StatelessWidget {
  const AppOrderTrackerBar({super.key, required this.status});

  final OrderStatus status;

  static const _stages = ['Quoted', 'Proof', 'Printing', 'Pickup'];

  @override
  Widget build(BuildContext context) {
    final activeIdx = status.stageIndex.clamp(0, 3);
    final isDone = status == OrderStatus.completed;

    return Row(
      children: [
        for (var i = 0; i < _stages.length; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: (isDone || i <= activeIdx)
                        ? (isDone || status == OrderStatus.pickupReady
                            ? AppColors.success
                            : AppColors.accent)
                        : AppColors.border,
                    borderRadius: AppRadius.brFull,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _stages[i],
                  style: AppTypography.bodySm.copyWith(
                    fontSize: 11,
                    fontWeight:
                        i == activeIdx ? FontWeight.w600 : FontWeight.w400,
                    color: i <= activeIdx || isDone
                        ? AppColors.primary
                        : AppColors.tertiary,
                  ),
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

/// Mobile-first centered layout shell so web/desktop views stay readable at phone proportions.
class MobileSafeBody extends StatelessWidget {
  const MobileSafeBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    );
  }
}
