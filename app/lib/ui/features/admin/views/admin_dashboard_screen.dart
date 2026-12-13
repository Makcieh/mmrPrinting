import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../data/services/design_file_downloader.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import 'admin_studio_settings_sheet.dart';

/// Screen 15a: Admin Studio Dashboard & Detailed Status of Sales (`/admin/dashboard`)
/// Displays real-time revenue KPIs, payment collection breakdown, service mix
/// visual chart, order pipeline funnel, detailed sales ledger, and CSV export.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _ledgerFilter = 'all'; // 'all' | 'paid' | 'unpaid' | '3d' | 'tee'

  Future<void> _exportSalesCsv(
    BuildContext context,
    List<PrintOrder> orders,
  ) async {
    final buf = StringBuffer()
      ..writeln(
        'Order Code,Customer,Title,Service,Qty,Amount (PHP),Order Status,Payment Status,Verification',
      );
    for (final o in orders) {
      final safeTitle = o.title.replaceAll(',', ' ');
      final safeCust = o.customerName.replaceAll(',', ' ');
      final safePay = o.paymentStatus.replaceAll(',', ' ');
      final safeVer = (o.pickupVerifiedVia ?? '-').replaceAll(',', ' ');
      buf.writeln(
        '${o.orderCode},$safeCust,$safeTitle,${o.serviceType.label},${o.quantity},${o.pricePhp},${o.status.label},$safePay,$safeVer',
      );
    }
    final bytes = Uint8List.fromList(utf8.encode(buf.toString()));
    final ok = await DesignFileDownloader.download(
      fileName: 'MMR_Printing_Sales_Report.csv',
      bytes: bytes,
    );
    if (!context.mounted) return;
    showAppToast(
      context,
      ok
          ? 'Exported MMR_Printing_Sales_Report.csv (${orders.length} orders).'
          : 'Unable to export CSV report.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final hasSideNav = AppBreakpoints.isMediumOrWider(context);
    final orders = store.allOrders;

    final grossRevenue = orders.fold<int>(0, (s, o) => s + o.pricePhp);
    final paidOrders = orders.where((o) => o.isPaid).toList();
    final unpaidOrders = orders.where((o) => !o.isPaid).toList();
    final paidRevenue = paidOrders.fold<int>(0, (s, o) => s + o.pricePhp);
    final unpaidRevenue = unpaidOrders.fold<int>(0, (s, o) => s + o.pricePhp);

    final gcashRevenue = paidOrders
        .where((o) => !o.paymentStatus.toLowerCase().contains('cash') ||
            o.paymentStatus.toLowerCase().contains('gcash'))
        .fold<int>(0, (s, o) => s + o.pricePhp);
    final cashRevenue = paidRevenue - gcashRevenue;

    final completedCount =
        orders.where((o) => o.status == OrderStatus.completed).length;
    final completionRate =
        orders.isEmpty ? 0 : ((completedCount / orders.length) * 100).round();
    final avgOrderValue =
        orders.isEmpty ? 0 : (grossRevenue / orders.length).round();
    final totalUnits = orders.fold<int>(0, (s, o) => s + o.quantity);

    // Revenue by service line
    final teeOrders = orders
        .where((o) => o.serviceType == PrintServiceType.tshirtPrinting)
        .toList();
    final threeDOrders = orders
        .where((o) => o.serviceType == PrintServiceType.threeDPrinting)
        .toList();
    final polishOrders = orders
        .where((o) => o.serviceType == PrintServiceType.designPolish)
        .toList();

    final teeRev = teeOrders.fold<int>(0, (s, o) => s + o.pricePhp);
    final threeDRev = threeDOrders.fold<int>(0, (s, o) => s + o.pricePhp);
    final polishRev = polishOrders.fold<int>(0, (s, o) => s + o.pricePhp);

    final filteredLedger = orders.where((o) {
      return switch (_ledgerFilter) {
        'paid' => o.isPaid,
        'unpaid' => !o.isPaid,
        '3d' => o.serviceType.is3dFamily,
        'tee' => !o.serviceType.is3dFamily,
        _ => true,
      };
    }).toList();

    final serviceChartCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sales by service line', style: AppTypography.h3),
                    Text(
                      'Revenue share across T-Shirts, 3D Prints & Blender Polish',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: '$totalUnits units',
                tone: AppBadgeTone.accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 128,
            width: double.infinity,
            child: CustomPaint(
              painter: _SalesBarChartPainter(
                values: [teeRev.toDouble(), threeDRev.toDouble(), polishRev.toDouble()],
                labels: const ['T-Shirts', '3D Prints', '3D Polish'],
                colors: [
                  AppColors.accentSolid,
                  const Color(0xFF0EA5E9),
                  const Color(0xFF8B5CF6),
                ],
                textColor: AppColors.secondary,
                gridColor: AppColors.border,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ServiceSalesRow(
            label: 'T-Shirt Printing',
            color: AppColors.accentSolid,
            revenuePhp: teeRev,
            orderCount: teeOrders.length,
            share: grossRevenue == 0 ? 0 : teeRev / grossRevenue,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ServiceSalesRow(
            label: '3D Printing',
            color: const Color(0xFF0EA5E9),
            revenuePhp: threeDRev,
            orderCount: threeDOrders.length,
            share: grossRevenue == 0 ? 0 : threeDRev / grossRevenue,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ServiceSalesRow(
            label: '3D Design & Polish (.blend)',
            color: const Color(0xFF8B5CF6),
            revenuePhp: polishRev,
            orderCount: polishOrders.length,
            share: grossRevenue == 0 ? 0 : polishRev / grossRevenue,
          ),
        ],
      ),
    );

    final paymentAndFunnelCard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Detailed sales & payment status',
                        style: AppTypography.h3),
                  ),
                  AppStatusBadge(
                    label:
                        '${grossRevenue == 0 ? 0 : ((paidRevenue / grossRevenue) * 100).round()}% collected',
                    tone: AppBadgeTone.success,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _PaymentSplitRow(
                label: 'Verified Paid · GCash',
                amountPhp: gcashRevenue,
                ratio: grossRevenue == 0 ? 0 : gcashRevenue / grossRevenue,
                color: AppColors.success,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              _PaymentSplitRow(
                label: 'Verified Paid · Cash at Counter',
                amountPhp: cashRevenue,
                ratio: grossRevenue == 0 ? 0 : cashRevenue / grossRevenue,
                color: AppColors.accent,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              _PaymentSplitRow(
                label: 'Pending / Awaiting Payment (${unpaidOrders.length} orders)',
                amountPhp: unpaidRevenue,
                ratio: grossRevenue == 0 ? 0 : unpaidRevenue / grossRevenue,
                color: AppColors.warning,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Live production pipeline', style: AppTypography.h3),
                  ),
                  TextButton(
                    onPressed: () => context.go('/admin/orders'),
                    child: const Text('Manage orders'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final stage in OrderStatus.values) ...[
                _PipelineStageRow(
                  status: stage,
                  count: orders.where((o) => o.status == stage).length,
                  total: orders.length,
                ),
                if (stage != OrderStatus.values.last)
                  const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          MmrVfxHeader(
            child: AdaptivePageContainer(
              child: Row(
                children: [
                  if (!hasSideNav) ...[
                    const MmrBrandMark(size: 36, onDark: true),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin dashboard',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.onDark,
                          ),
                        ),
                        Text(
                          'Sales analytics · Apokon Print Studio',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                  MmrGlassIconButton(
                    icon: store.isDarkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    tooltip:
                        store.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                    onPressed: store.toggleThemeMode,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  MmrGlassIconButton(
                    icon: Icons.tune_outlined,
                    tooltip: 'Studio settings',
                    onPressed: () => showAdminStudioSettingsSheet(context),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  MmrHeaderActionPill(
                    label: 'Sign out',
                    icon: Icons.logout,
                    onPressed: () {
                      store.signOut();
                      context.go('/welcome');
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => store.syncWithBackend(),
              child: ListView(
                padding: AppBreakpoints.pagePadding(context),
                children: [
                  AdaptivePageContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Executive KPI Cards
                        LayoutBuilder(
                          builder: (context, c) {
                            final cols = c.maxWidth >= 820 ? 4 : 2;
                            return GridView.count(
                              crossAxisCount: cols,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: AppSpacing.md,
                              crossAxisSpacing: AppSpacing.md,
                              childAspectRatio: cols == 4 ? 1.85 : 1.55,
                              children: [
                                _DashboardKpiCard(
                                  label: 'Gross sales',
                                  value: grossRevenue,
                                  prefix: '₱',
                                  subtitle: '${orders.length} total orders',
                                  icon: Icons.trending_up,
                                  accent: AppColors.accent,
                                ),
                                _DashboardKpiCard(
                                  label: 'Verified paid',
                                  value: paidRevenue,
                                  prefix: '₱',
                                  subtitle: '${paidOrders.length} paid orders',
                                  icon: Icons.verified_outlined,
                                  accent: AppColors.success,
                                ),
                                _DashboardKpiCard(
                                  label: 'Pending balance',
                                  value: unpaidRevenue,
                                  prefix: '₱',
                                  subtitle:
                                      '${unpaidOrders.length} awaiting payment',
                                  icon: Icons.schedule_outlined,
                                  accent: AppColors.warning,
                                ),
                                _DashboardKpiCard(
                                  label: 'Completion rate',
                                  value: completionRate,
                                  suffix: '%',
                                  subtitle: 'Avg order ₱$avgOrderValue',
                                  icon: Icons.pie_chart_outline,
                                  accent: const Color(0xFF8B5CF6),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Charts & Payment Split
                        AdaptiveSplitPane(
                          breakpoint: 860,
                          primaryFlex: 5,
                          secondaryFlex: 5,
                          primary: serviceChartCard,
                          secondary: paymentAndFunnelCard,
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        // Detailed Sales Ledger
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Detailed sales ledger',
                                    style: AppTypography.h2,
                                  ),
                                  Text(
                                    '${filteredLedger.length} transactions · Tap an order to open its stage',
                                    style: AppTypography.bodySm,
                                  ),
                                ],
                              ),
                            ),
                            AppButton(
                              label: 'Export CSV',
                              tone: AppButtonTone.secondary,
                              leadingIcon: Icons.download_outlined,
                              expanded: false,
                              compact: true,
                              onPressed: () =>
                                  _exportSalesCsv(context, filteredLedger),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),

                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              AppFilterChip(
                                label: 'All (${orders.length})',
                                selected: _ledgerFilter == 'all',
                                onTap: () =>
                                    setState(() => _ledgerFilter = 'all'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'Paid (${paidOrders.length})',
                                selected: _ledgerFilter == 'paid',
                                onTap: () =>
                                    setState(() => _ledgerFilter = 'paid'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'Unpaid (${unpaidOrders.length})',
                                selected: _ledgerFilter == 'unpaid',
                                onTap: () =>
                                    setState(() => _ledgerFilter = 'unpaid'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: '3D Models',
                                selected: _ledgerFilter == '3d',
                                onTap: () =>
                                    setState(() => _ledgerFilter = '3d'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'T-Shirts',
                                selected: _ledgerFilter == 'tee',
                                onTap: () =>
                                    setState(() => _ledgerFilter = 'tee'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        if (filteredLedger.isEmpty)
                          AppCard(
                            child: Center(
                              child: Text(
                                'No sales matching this filter yet.',
                                style: AppTypography.bodyMd,
                              ),
                            ),
                          )
                        else
                          AppCard(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < filteredLedger.length; i++) ...[
                                  _SalesLedgerTile(order: filteredLedger[i]),
                                  if (i < filteredLedger.length - 1)
                                    const Divider(height: 1),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardKpiCard extends StatelessWidget {
  const _DashboardKpiCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.prefix = '',
    this.suffix = '',
  });

  final String label;
  final int value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSm,
                ),
              ),
              Icon(icon, size: 18, color: accent),
            ],
          ),
          AnimatedCount(
            value: value,
            prefix: prefix,
            suffix: suffix,
            style: AppTypography.h2.copyWith(
              color: AppColors.primary,
              fontFeatures: AppTypography.tabular,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ServiceSalesRow extends StatelessWidget {
  const _ServiceSalesRow({
    required this.label,
    required this.color,
    required this.revenuePhp,
    required this.orderCount,
    required this.share,
  });

  final String label;
  final Color color;
  final int revenuePhp;
  final int orderCount;
  final double share;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            '$label ($orderCount)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyMd,
          ),
        ),
        Text(
          '₱$revenuePhp · ${(share * 100).round()}%',
          style: AppTypography.labelMd.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}

class _PaymentSplitRow extends StatelessWidget {
  const _PaymentSplitRow({
    required this.label,
    required this.amountPhp,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int amountPhp;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySm,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '₱$amountPhp',
              style: AppTypography.labelMd.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        AnimatedProgressBar(value: ratio, height: 7, color: color),
      ],
    );
  }
}

class _PipelineStageRow extends StatelessWidget {
  const _PipelineStageRow({
    required this.status,
    required this.count,
    required this.total,
  });

  final OrderStatus status;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Row(
      children: [
        SizedBox(width: 100, child: AppStatusBadge.fromOrderStatus(status)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AnimatedProgressBar(
            value: ratio,
            height: 6,
            color: status == OrderStatus.completed ||
                    status == OrderStatus.pickupReady
                ? AppColors.success
                : AppColors.accent,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 28,
          child: Text(
            '$count',
            textAlign: TextAlign.right,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.primary,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ),
      ],
    );
  }
}

class _SalesLedgerTile extends StatelessWidget {
  const _SalesLedgerTile({required this.order});
  final PrintOrder order;

  @override
  Widget build(BuildContext context) {
    final route = switch (order.status) {
      OrderStatus.quoted || OrderStatus.proofReview =>
        '/admin/orders/${order.id}/proof',
      OrderStatus.printing => '/admin/orders/${order.id}/printing',
      OrderStatus.pickupReady || OrderStatus.completed =>
        '/admin/orders/${order.id}/pickup',
    };

    return InkWell(
      onTap: () => context.push(route),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${order.orderCode} · ${order.title}',
                        style: AppTypography.labelMd.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      AppStatusBadge(
                        label: order.serviceType.label,
                        tone: order.serviceType.is3dFamily
                            ? AppBadgeTone.accent
                            : AppBadgeTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${order.customerName} · Qty ${order.quantity} · ${order.status.label}'
                    '${order.pickupVerifiedVia != null ? ' · ${order.pickupVerifiedVia}' : ''}',
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₱${order.pricePhp}',
                  style: AppTypography.h3.copyWith(
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
                const SizedBox(height: 3),
                AppStatusBadge(
                  label: order.paymentStatus,
                  tone:
                      order.isPaid ? AppBadgeTone.success : AppBadgeTone.warning,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SalesBarChartPainter extends CustomPainter {
  const _SalesBarChartPainter({
    required this.values,
    required this.labels,
    required this.colors,
    required this.textColor,
    required this.gridColor,
  });

  final List<double> values;
  final List<String> labels;
  final List<Color> colors;
  final Color textColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = values.fold<double>(1, (m, v) => v > m ? v : m);
    final chartHeight = size.height - 26;
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final y = chartHeight * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotW = size.width / values.length;
    final barW = (slotW * 0.44).clamp(24.0, 68.0);

    for (var i = 0; i < values.length; i++) {
      final ratio = (values[i] / maxVal).clamp(0.05, 1.0);
      final barH = (chartHeight - 12) * ratio;
      final cx = slotW * i + slotW / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - barW / 2, chartHeight - barH, barW, barH),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors[i], colors[i].withValues(alpha: 0.65)],
        ).createShader(rect.outerRect);
      canvas.drawRRect(rect, paint);

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, chartHeight + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _SalesBarChartPainter oldDelegate) => true;
}
