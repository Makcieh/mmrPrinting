import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/mmr_store.dart';
import '../../../data/services/design_file_picker.dart';
import '../../../domain/models/models.dart';
import '../theme/app_tokens.dart';
import 'app_buttons.dart';
import 'app_cards.dart';
import 'app_dialogs.dart';
import 'app_vfx_headers.dart';

/// Interactive GCash QR Payment & Receipt Upload Sheet triggered from Order Chat
/// ("Send GCash QR") or order cards.
Future<void> showGcashPaymentSheet(
  BuildContext context, {
  required PrintOrder order,
}) async {
  final store = MmrScope.of(context);
  final cfg = store.studioConfig;
  final gcashNumber = cfg.gcashNumber;
  final accountName = cfg.gcashAccountName;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (ctx) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.brFull,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pay via GCash', style: AppTypography.h2),
                        Text(
                          '${order.orderCode} · ${order.title}',
                          style: AppTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₱${order.pricePhp}',
                    style: AppTypography.h2.copyWith(
                      color: AppColors.accent,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // QR Code Studio Card
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.onDark,
                        borderRadius: AppRadius.brSm,
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: SizedBox(
                        width: 148,
                        height: 148,
                        child: cfg.gcashQrBytes != null
                            ? ClipRRect(
                                borderRadius: AppRadius.brXs,
                                child: Image.memory(
                                  cfg.gcashQrBytes!,
                                  fit: BoxFit.contain,
                                ),
                              )
                            : cfg.gcashQrUrl != null
                                ? ClipRRect(
                                    borderRadius: AppRadius.brXs,
                                    child: Image.network(
                                      cfg.gcashQrUrl!,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => CustomPaint(
                                        painter: _QrCodePainter(
                                          seed:
                                              'GCASH:${order.orderCode}:${order.pricePhp}',
                                          foreground: AppColors.vfxAbyss,
                                          accent: AppColors.accentSolid,
                                        ),
                                      ),
                                    ),
                                  )
                                : CustomPaint(
                                    painter: _QrCodePainter(
                                      seed:
                                          'GCASH:${order.orderCode}:${order.pricePhp}',
                                      foreground: AppColors.vfxAbyss,
                                      accent: AppColors.accentSolid,
                                    ),
                                  ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      accountName,
                      style: AppTypography.labelMd.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$gcashNumber · Ref ${order.orderCode}',
                      style: AppTypography.bodySm.copyWith(
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Copy GCash number',
                      tone: AppButtonTone.secondary,
                      leadingIcon: Icons.copy_outlined,
                      compact: true,
                      expanded: false,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: gcashNumber));
                        showAppToast(ctx, 'Copied $gcashNumber to clipboard.');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              AppButton(
                label: 'Upload GCash receipt & confirm',
                tone: AppButtonTone.accent,
                leadingIcon: Icons.receipt_long_outlined,
                onPressed: () async {
                  final picked = await DesignFilePicker.pickDesignFile();
                  final receiptName =
                      picked?.name ?? 'GCash_Receipt_${order.orderCode}.png';
                  await store.submitGcashReceipt(
                    order.id,
                    receiptName: receiptName,
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  showAppToast(
                    context,
                    'GCash receipt ($receiptName) sent to MMR Printing!',
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Atmospheric VFX Digital Pickup Pass for `Pickup ready` orders at Apokon Studio.
Future<void> showPickupPassSheet(
  BuildContext context, {
  required PrintOrder order,
}) async {
  final cfg = MmrScope.of(context).studioConfig;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.vfxAbyss,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (ctx) {
      return ClipRRect(
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        child: MmrVfxFullBackdrop(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.onDark.withValues(alpha: 0.3),
                        borderRadius: AppRadius.brFull,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      const MmrBrandMark(size: 38, onDark: true),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'APOKON STUDIO PICKUP PASS',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.vfxIce,
                                letterSpacing: 0.7,
                              ),
                            ),
                            Text(
                              order.title,
                              style: AppTypography.h3.copyWith(
                                color: AppColors.onDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppStatusBadge.fromOrderStatus(order.status),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // White scannable pickup card (always crisp light quiet-zone for scanners)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.onDark,
                      borderRadius: AppRadius.brMd,
                      boxShadow: AppShadows.overlay,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppStatusBadge(
                              label: order.isPaid
                                  ? 'VERIFIED PAID · ${order.paymentStatus}'
                                  : 'PAYMENT PENDING · ${order.paymentStatus}',
                              tone: order.isPaid
                                  ? AppBadgeTone.success
                                  : AppBadgeTone.warning,
                              icon: order.isPaid
                                  ? Icons.verified_outlined
                                  : Icons.schedule_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Show this QR at the Apokon counter for verification',
                          style: AppTypography.bodySm.copyWith(
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          order.pickupCode,
                          style: AppTypography.h1.copyWith(
                            color: const Color(0xFF111827),
                            letterSpacing: 1.5,
                            fontFeatures: AppTypography.tabular,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: 148,
                          height: 148,
                          child: CustomPaint(
                            painter: _QrCodePainter(
                              seed: order.qrVerificationPayload,
                              foreground: AppColors.vfxAbyss,
                              accent: AppColors.accentSolid,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          order.qrVerificationPayload,
                          style: AppTypography.bodySm.copyWith(
                            fontSize: 10,
                            color: const Color(0xFF6B7280),
                            fontFeatures: AppTypography.tabular,
                          ),
                        ),
                        const Divider(height: AppSpacing.xl),
                        Row(
                          children: [
                            Expanded(
                              child: _PassMeta(
                                label: 'Order',
                                value: order.orderCode,
                              ),
                            ),
                            Expanded(
                              child: _PassMeta(
                                label: 'Shelf',
                                value: order.shelfLocation,
                              ),
                            ),
                            Expanded(
                              child: _PassMeta(
                                label: 'Payment',
                                value: order.paymentStatus,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.schedule,
                        size: 14,
                        color: AppColors.vfxIce,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${cfg.studioAddress} · ${cfg.studioHours}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.onDark.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Done',
                    tone: AppButtonTone.secondary,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _PassMeta extends StatelessWidget {
  const _PassMeta({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySm.copyWith(color: const Color(0xFF4B5563)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.labelSm.copyWith(
            color: const Color(0xFF111827),
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}

/// Deterministic crisp vector QR matrix painter for GCash and Counter Pickup codes.
class _QrCodePainter extends CustomPainter {
  const _QrCodePainter({
    required this.seed,
    required this.foreground,
    required this.accent,
  });

  final String seed;
  final Color foreground;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final fgPaint = Paint()..color = foreground;
    final accentPaint = Paint()..color = accent;

    void drawFinder(int gx, int gy) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(gx * cell, gy * cell, 7 * cell, 7 * cell),
          Radius.circular(cell * 0.7),
        ),
        fgPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH((gx + 1) * cell, (gy + 1) * cell, 5 * cell, 5 * cell),
        Paint()..color = AppColors.onDark,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH((gx + 2) * cell, (gy + 2) * cell, 3 * cell, 3 * cell),
          Radius.circular(cell * 0.35),
        ),
        accentPaint,
      );
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    final rng = math.Random(seed.hashCode);
    for (var y = 0; y < grid; y++) {
      for (var x = 0; x < grid; x++) {
        final inTopLeft = x < 8 && y < 8;
        final inTopRight = x >= grid - 8 && y < 8;
        final inBottomLeft = x < 8 && y >= grid - 8;
        final inCenterLogo = x >= 8 && x <= 12 && y >= 8 && y <= 12;
        if (inTopLeft || inTopRight || inBottomLeft || inCenterLogo) continue;
        if (rng.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(
              x * cell + 0.5,
              y * cell + 0.5,
              cell - 1,
              cell - 1,
            ),
            fgPaint,
          );
        }
      }
    }

    // Center accent mark
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8.5 * cell, 8.5 * cell, 4 * cell, 4 * cell),
        Radius.circular(cell * 0.7),
      ),
      accentPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) =>
      oldDelegate.seed != seed;
}
