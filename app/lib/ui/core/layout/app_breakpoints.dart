import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

/// Window-width breakpoints strictly driven by available viewport width
/// (never hardware type or orientation).
enum AppLayoutTier { compact, medium, expanded }

abstract final class AppBreakpoints {
  static const double tabletMinWidth = 640;
  static const double desktopMinWidth = 1024;
  static const double splitWorkbenchMinWidth = 840;
  static const double desktopSidebarWidth = 240;
  static const double tabletRailWidth = 84;
  static const double maxContentWidth = 1180;

  static AppLayoutTier tierOf(BuildContext context) =>
      tierForWidth(MediaQuery.sizeOf(context).width);

  static AppLayoutTier tierForWidth(double width) {
    if (width >= desktopMinWidth) return AppLayoutTier.expanded;
    if (width >= tabletMinWidth) return AppLayoutTier.medium;
    return AppLayoutTier.compact;
  }

  static bool isCompact(BuildContext context) =>
      tierOf(context) == AppLayoutTier.compact;

  static bool isMediumOrWider(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletMinWidth;

  static bool isExpanded(BuildContext context) =>
      tierOf(context) == AppLayoutTier.expanded;

  static EdgeInsets pagePadding(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return switch (tierOf(context)) {
      AppLayoutTier.expanded => EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xl + safeBottom,
        ),
      AppLayoutTier.medium => EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl + safeBottom,
        ),
      AppLayoutTier.compact => EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg + safeBottom,
        ),
    };
  }
}

/// Constrains page content cleanly to [maxWidth] centered on desktop/wide web
/// while staying edge-to-edge on compact mobile windows.
class AdaptivePageContainer extends StatelessWidget {
  const AdaptivePageContainer({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final content = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: content,
      ),
    );
  }
}

/// Renders [primary] and [secondary] side-by-side when allocated width is
/// `>= breakpoint`, otherwise stacks them vertically in a Column.
class AdaptiveSplitPane extends StatelessWidget {
  const AdaptiveSplitPane({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint = AppBreakpoints.splitWorkbenchMinWidth,
    this.primaryFlex = 6,
    this.secondaryFlex = 4,
    this.gap = AppSpacing.xl,
    this.compactGap = AppSpacing.lg,
  });

  final Widget primary;
  final Widget secondary;
  final double breakpoint;
  final int primaryFlex;
  final int secondaryFlex;
  final double gap;
  final double compactGap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: primaryFlex, child: primary),
              SizedBox(width: gap),
              Expanded(flex: secondaryFlex, child: secondary),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            primary,
            SizedBox(height: compactGap),
            secondary,
          ],
        );
      },
    );
  }
}

/// Responsive card grid that automatically shifts from 1 column (compact)
/// to 2 columns (tablet/desktop) or 3 columns (very wide) without fixed
/// aspect ratios that cause vertical clipping on rich cards.
class AdaptiveResponsiveRows extends StatelessWidget {
  const AdaptiveResponsiveRows({
    super.key,
    required this.children,
    this.twoColumnMinWidth = 680,
    this.threeColumnMinWidth = 1120,
    this.allowThreeColumns = false,
    this.spacing = AppSpacing.md,
  });

  final List<Widget> children;
  final double twoColumnMinWidth;
  final double threeColumnMinWidth;
  final bool allowThreeColumns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = (allowThreeColumns &&
                constraints.maxWidth >= threeColumnMinWidth)
            ? 3
            : (constraints.maxWidth >= twoColumnMinWidth ? 2 : 1);

        if (cols == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) SizedBox(height: spacing),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          final slice = children.sublist(
            i,
            (i + cols).clamp(0, children.length),
          );
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < cols; c++) ...[
                  Expanded(
                    child: c < slice.length ? slice[c] : const SizedBox.shrink(),
                  ),
                  if (c < cols - 1) SizedBox(width: spacing),
                ],
              ],
            ),
          );
          if (i + cols < children.length) {
            rows.add(SizedBox(height: spacing));
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}
