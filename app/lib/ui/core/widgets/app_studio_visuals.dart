import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../domain/services/stl_mesh_parser.dart';
import '../theme/app_tokens.dart';

/// Grounded atmospheric studio container using the Stitch Craft System VFX tokens
/// (`vfxAbyss`, `vfxCobalt`, `vfxIce`) with a precision drafting grid and horizon
/// rim — crisp architectural craft with zero decorative blobs.
class MmrVfxBackdrop extends StatelessWidget {
  const MmrVfxBackdrop({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.borderRadius,
    this.showGrid = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final bool showGrid;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.brMd;
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: AppColors.vfxIce.withValues(alpha: 0.22),
          ),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.58, 1.0],
            colors: [
              AppColors.vfxAbyss,
              Color(0xFF0C1F44),
              AppColors.vfxCobalt,
            ],
          ),
        ),
        child: Stack(
          children: [
            if (showGrid)
              Positioned.fill(
                child: CustomPaint(
                  painter: _StudioGridPainter(),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class _StudioGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.vfxIce.withValues(alpha: 0.065)
      ..strokeWidth = 1;

    const step = 24.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Subtle crisp horizon glow along the bottom edge (grounded, never blobby)
    final horizonRect = Rect.fromLTWH(0, size.height - 2, size.width, 2);
    final horizonPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.vfxIce.withValues(alpha: 0.0),
          AppColors.vfxIce.withValues(alpha: 0.55),
          AppColors.vfxIce.withValues(alpha: 0.0),
        ],
      ).createShader(horizonRect);
    canvas.drawRect(horizonRect, horizonPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Interactive 3D wireframe + shaded CAD preview rendered cleanly via CustomPainter.
/// Responds smoothly to drag rotation (`yawDegrees`, `pitchDegrees`), view presets,
/// and live filament color changes.
class Interactive3dModelCanvas extends StatelessWidget {
  const Interactive3dModelCanvas({
    super.key,
    required this.filamentName,
    this.yawDegrees = 35,
    this.pitchDegrees = 24,
    this.modelHint = 'organizer',
    this.height = 196,
    this.badgeText,
    this.stlMesh,
  });

  final String filamentName;
  final double yawDegrees;
  final double pitchDegrees;
  final String modelHint;
  final double height;
  final String? badgeText;
  final ParsedStlMesh? stlMesh;

  static Color filamentColorFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('ice') || lower.contains('blue')) {
      return const Color(0xFF60A5FA);
    }
    if (lower.contains('violet') || lower.contains('purple')) {
      return const Color(0xFF8B5CF6);
    }
    if (lower.contains('charcoal') || lower.contains('black')) {
      return const Color(0xFF334155);
    }
    if (lower.contains('petg') || lower.contains('slate')) {
      return const Color(0xFF64748B);
    }
    if (lower.contains('resin')) {
      return const Color(0xFF38BDF8);
    }
    return const Color(0xFF60A5FA);
  }

  @override
  Widget build(BuildContext context) {
    final filamentColor = filamentColorFor(filamentName);

    return ClipRRect(
      borderRadius: AppRadius.brSm,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: AppRadius.brSm,
          border: Border.all(color: AppColors.vfxCobalt.withValues(alpha: 0.4)),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.vfxAbyss,
              Color(0xFF0E234A),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: yawDegrees),
                duration: AppMotion.reduceMotion(context)
                    ? Duration.zero
                    : AppMotion.normal,
                curve: AppMotion.emphasized,
                builder: (context, animatedYaw, _) {
                  return TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: pitchDegrees),
                    duration: AppMotion.reduceMotion(context)
                        ? Duration.zero
                        : AppMotion.normal,
                    curve: AppMotion.emphasized,
                    builder: (context, animatedPitch, _) {
                      return TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: filamentColor),
                        duration: AppMotion.fast,
                        builder: (context, animatedColor, _) {
                          return CustomPaint(
                            painter: _Cad3dPainter(
                              yawRad: animatedYaw * math.pi / 180,
                              pitchRad: animatedPitch * math.pi / 180,
                              filamentColor: animatedColor ?? filamentColor,
                              modelHint: modelHint.toLowerCase(),
                              stlMesh: stlMesh,
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            if (badgeText != null)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.vfxAbyss.withValues(alpha: 0.78),
                    borderRadius: AppRadius.brFull,
                    border: Border.all(
                      color: AppColors.vfxIce.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: filamentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        badgeText!,
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.surface,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              bottom: AppSpacing.sm,
              right: AppSpacing.sm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.vfxAbyss.withValues(alpha: 0.72),
                  borderRadius: AppRadius.brXs,
                  border: Border.all(
                    color: AppColors.vfxIce.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  filamentName,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.vfxIce,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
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

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}

class _BoxSpec {
  const _BoxSpec({
    required this.cx,
    required this.cy,
    required this.cz,
    required this.sx,
    required this.sy,
    required this.sz,
  });
  final double cx, cy, cz, sx, sy, sz;
}

class _FaceDraw {
  const _FaceDraw(this.points, this.depth, this.brightness);
  final List<Offset> points;
  final double depth;
  final double brightness;
}

class _Cad3dPainter extends CustomPainter {
  const _Cad3dPainter({
    required this.yawRad,
    required this.pitchRad,
    required this.filamentColor,
    required this.modelHint,
    this.stlMesh,
  });

  final double yawRad;
  final double pitchRad;
  final Color filamentColor;
  final String modelHint;
  final ParsedStlMesh? stlMesh;

  _Vec3 _rotate(_Vec3 p) {
    final cosY = math.cos(yawRad);
    final sinY = math.sin(yawRad);
    final x1 = p.x * cosY - p.z * sinY;
    final z1 = p.x * sinY + p.z * cosY;

    final cosP = math.cos(pitchRad);
    final sinP = math.sin(pitchRad);
    final y2 = p.y * cosP - z1 * sinP;
    final z2 = p.y * sinP + z1 * cosP;
    return _Vec3(x1, y2, z2);
  }

  Offset _project(_Vec3 r, Offset origin, double scale) {
    final perspective = 1.0 / (1.0 - r.z * 0.14);
    return Offset(
      origin.dx + r.x * scale * perspective,
      origin.dy - r.y * scale * perspective,
    );
  }

  List<_BoxSpec> _boxesForModel() {
    if (modelHint.contains('keycap')) {
      return const [
        _BoxSpec(cx: 0, cy: -0.35, cz: 0, sx: 1.55, sy: 0.45, sz: 1.55),
        _BoxSpec(cx: 0, cy: 0.12, cz: 0, sx: 1.25, sy: 0.55, sz: 1.25),
        _BoxSpec(cx: 0, cy: 0.48, cz: 0, sx: 0.92, sy: 0.2, sz: 0.92),
      ];
    }
    if (modelHint.contains('sensor') ||
        modelHint.contains('case') ||
        modelHint.contains('enclosure')) {
      return const [
        _BoxSpec(cx: 0, cy: -0.18, cz: 0, sx: 1.85, sy: 0.72, sz: 1.3),
        _BoxSpec(cx: -0.45, cy: 0.32, cz: 0, sx: 0.55, sy: 0.3, sz: 0.85),
        _BoxSpec(cx: 0.45, cy: 0.25, cz: 0.1, sx: 0.65, sy: 0.18, sz: 0.7),
      ];
    }
    if (modelHint.contains('stand') || modelHint.contains('phone')) {
      return const [
        _BoxSpec(cx: 0, cy: -0.5, cz: 0.15, sx: 1.5, sy: 0.24, sz: 1.55),
        _BoxSpec(cx: 0, cy: 0.1, cz: -0.35, sx: 1.3, sy: 1.2, sz: 0.28),
        _BoxSpec(cx: 0, cy: -0.25, cz: 0.65, sx: 1.3, sy: 0.35, sz: 0.22),
      ];
    }
    // Default: tiered Wave desk organizer
    return const [
      _BoxSpec(cx: 0, cy: -0.48, cz: 0, sx: 1.95, sy: 0.26, sz: 1.25),
      _BoxSpec(cx: -0.55, cy: 0.05, cz: -0.18, sx: 0.68, sy: 0.88, sz: 0.74),
      _BoxSpec(cx: 0.15, cy: -0.08, cz: -0.05, sx: 0.58, sy: 0.62, sz: 0.78),
      _BoxSpec(cx: 0.68, cy: -0.22, cz: 0.12, sx: 0.46, sy: 0.36, sz: 0.72),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.54);
    final scale = math.min(size.width, size.height) * 0.28;

    // 1. Perspective build plate grid
    final platePaint = Paint()
      ..color = AppColors.vfxIce.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    const gridRadius = 1.8;
    const gridSteps = 6;
    for (var i = -gridSteps; i <= gridSteps; i++) {
      final t = (i / gridSteps) * gridRadius;
      final a1 = _project(_rotate(_Vec3(t, -0.62, -gridRadius)), origin, scale);
      final a2 = _project(_rotate(_Vec3(t, -0.62, gridRadius)), origin, scale);
      canvas.drawLine(a1, a2, platePaint);

      final b1 = _project(_rotate(_Vec3(-gridRadius, -0.62, t)), origin, scale);
      final b2 = _project(_rotate(_Vec3(gridRadius, -0.62, t)), origin, scale);
      canvas.drawLine(b1, b2, platePaint);
    }

    // 2. Render REAL parsed STL triangles when provided, else procedural boxes
    final faces = <_FaceDraw>[];
    const light = _Vec3(0.45, 0.8, 0.4);

    if (stlMesh != null && stlMesh!.triangles.isNotEmpty) {
      for (final tri in stlMesh!.triangles) {
        final v0 = _rotate(_Vec3(tri.v0.x, tri.v0.y, tri.v0.z));
        final v1 = _rotate(_Vec3(tri.v1.x, tri.v1.y, tri.v1.z));
        final v2 = _rotate(_Vec3(tri.v2.x, tri.v2.y, tri.v2.z));
        final rn = _rotate(_Vec3(tri.normal.x, tri.normal.y, tri.normal.z));
        final dot = (rn.x * light.x + rn.y * light.y + rn.z * light.z).abs();
        final depth = (v0.z + v1.z + v2.z) / 3;
        faces.add(
          _FaceDraw(
            [
              _project(v0, origin, scale * 1.15),
              _project(v1, origin, scale * 1.15),
              _project(v2, origin, scale * 1.15),
            ],
            depth,
            0.42 + 0.58 * dot,
          ),
        );
      }
    } else {
      const faceIndices = [
        [0, 1, 2, 3], // front
        [4, 5, 6, 7], // back
        [0, 1, 5, 4], // bottom
        [2, 3, 7, 6], // top
        [0, 3, 7, 4], // left
        [1, 2, 6, 5], // right
      ];

      for (final box in _boxesForModel()) {
        final hx = box.sx / 2;
        final hy = box.sy / 2;
        final hz = box.sz / 2;
        final verts = [
          _Vec3(box.cx - hx, box.cy - hy, box.cz + hz),
          _Vec3(box.cx + hx, box.cy - hy, box.cz + hz),
          _Vec3(box.cx + hx, box.cy + hy, box.cz + hz),
          _Vec3(box.cx - hx, box.cy + hy, box.cz + hz),
          _Vec3(box.cx - hx, box.cy - hy, box.cz - hz),
          _Vec3(box.cx + hx, box.cy - hy, box.cz - hz),
          _Vec3(box.cx + hx, box.cy + hy, box.cz - hz),
          _Vec3(box.cx - hx, box.cy + hy, box.cz - hz),
        ].map(_rotate).toList();

        for (final idx in faceIndices) {
          final v0 = verts[idx[0]];
          final v1 = verts[idx[1]];
          final v2 = verts[idx[2]];
          final v3 = verts[idx[3]];

          final ax = v1.x - v0.x;
          final ay = v1.y - v0.y;
          final az = v1.z - v0.z;
          final bx = v2.x - v0.x;
          final by = v2.y - v0.y;
          final bz = v2.z - v0.z;
          final nx = ay * bz - az * by;
          final ny = az * bx - ax * bz;
          final nz = ax * by - ay * bx;
          final len = math.sqrt(nx * nx + ny * ny + nz * nz);
          final dot = len > 0.0001
              ? ((nx * light.x + ny * light.y + nz * light.z).abs() / len)
              : 0.6;

          final depth = (v0.z + v1.z + v2.z + v3.z) / 4;
          faces.add(
            _FaceDraw(
              [
                _project(v0, origin, scale),
                _project(v1, origin, scale),
                _project(v2, origin, scale),
                _project(v3, origin, scale),
              ],
              depth,
              0.48 + 0.52 * dot,
            ),
          );
        }
      }
    }

    faces.sort((a, b) => a.depth.compareTo(b.depth));

    final edgePaint = Paint()
      ..color = AppColors.surface.withValues(alpha: stlMesh != null ? 0.22 : 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stlMesh != null ? 0.7 : 1.0;

    for (final face in faces) {
      final path = Path()..moveTo(face.points[0].dx, face.points[0].dy);
      for (var i = 1; i < face.points.length; i++) {
        path.lineTo(face.points[i].dx, face.points[i].dy);
      }
      path.close();

      final shaded = Color.lerp(
        AppColors.vfxAbyss,
        filamentColor,
        face.brightness.clamp(0.32, 1.0),
      )!;
      canvas.drawPath(path, Paint()..color = shaded);
      canvas.drawPath(path, edgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Cad3dPainter oldDelegate) {
    return oldDelegate.yawRad != yawRad ||
        oldDelegate.pitchRad != pitchRad ||
        oldDelegate.filamentColor != filamentColor ||
        oldDelegate.modelHint != modelHint ||
        oldDelegate.stlMesh != stlMesh;
  }
}

/// Interactive apparel mockup studio canvas for T-shirt previews, proof cards,
/// and ready-made apparel products.
class ApparelMockupCanvas extends StatelessWidget {
  const ApparelMockupCanvas({
    super.key,
    required this.shirtColorName,
    this.placement = 'Chest',
    this.side = 'Front',
    this.artworkLabel = 'MMR',
    this.height = 196,
    this.badgeText,
    this.artworkBytes,
    this.artworkUrl,
  });

  final String shirtColorName;
  final String placement;
  final String side;
  final String artworkLabel;
  final double height;
  final String? badgeText;
  final Uint8List? artworkBytes;
  final String? artworkUrl;

  static Color shirtColorFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('off-white') || lower.contains('white')) {
      return const Color(0xFFF3F4F6);
    }
    if (lower.contains('charcoal')) {
      return const Color(0xFF374151);
    }
    if (lower.contains('navy')) {
      return const Color(0xFF1E3A5F);
    }
    return const Color(0xFF181D27); // Jet Black cotton
  }

  @override
  Widget build(BuildContext context) {
    final garmentColor = shirtColorFor(shirtColorName);
    final isLightGarment = garmentColor.computeLuminance() > 0.6;

    return ClipRRect(
      borderRadius: AppRadius.brSm,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: AppRadius.brSm,
          border: Border.all(color: AppColors.border),
          color: const Color(0xFFF1F5F9),
        ),
        child: Stack(
          children: [
            // Subtle studio backdrop grid
            Positioned.fill(
              child: CustomPaint(painter: _LightStudioGridPainter()),
            ),
            // Animated garment silhouette + print safe zone
            Positioned.fill(
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: garmentColor),
                duration: AppMotion.fast,
                builder: (context, animatedColor, _) {
                  return CustomPaint(
                    painter: _TeeMockupPainter(
                      garmentColor: animatedColor ?? garmentColor,
                      isLightGarment: isLightGarment,
                      placement: placement.toLowerCase(),
                      isBack: side.toLowerCase() == 'back',
                      hideDefaultMotif:
                          artworkBytes != null || artworkUrl != null,
                    ),
                  );
                },
              ),
            ),
            // Real user-uploaded artwork overlay (PNG/JPG bytes or R2 URL)
            if ((artworkBytes != null || artworkUrl != null) &&
                ((side.toLowerCase() == 'back' &&
                        placement.toLowerCase() == 'back') ||
                    (side.toLowerCase() != 'back' &&
                        placement.toLowerCase() != 'back')))
              Positioned.fill(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final h = constraints.maxHeight * 0.84;
                    final w = math.min(constraints.maxWidth * 0.72, h * 0.96);
                    final isFull = placement.toLowerCase() == 'full' ||
                        placement.toLowerCase() == 'back';
                    final artW = isFull ? w * 0.36 : w * 0.19;
                    final artH = isFull ? h * 0.38 : h * 0.18;
                    final align = isFull
                        ? const Alignment(0, -0.02)
                        : const Alignment(0.11, -0.26);
                    return Align(
                      alignment: align,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: SizedBox(
                          width: artW,
                          height: artH,
                          child: artworkBytes != null
                              ? Image.memory(
                                  artworkBytes!,
                                  fit: BoxFit.contain,
                                )
                              : Image.network(
                                  artworkUrl!,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            if (badgeText != null)
              Positioned(
                top: AppSpacing.sm,
                left: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.94),
                    borderRadius: AppRadius.brFull,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    badgeText!,
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.primary,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: AppSpacing.sm,
              right: AppSpacing.sm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  borderRadius: AppRadius.brXs,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '$side · $placement',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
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

class _LightStudioGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.border.withValues(alpha: 0.65)
      ..strokeWidth = 0.8;
    const step = 20.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TeeMockupPainter extends CustomPainter {
  const _TeeMockupPainter({
    required this.garmentColor,
    required this.isLightGarment,
    required this.placement,
    required this.isBack,
    this.hideDefaultMotif = false,
  });

  final Color garmentColor;
  final bool isLightGarment;
  final String placement;
  final bool isBack;
  final bool hideDefaultMotif;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final h = size.height * 0.84;
    final w = math.min(size.width * 0.72, h * 0.96);
    final top = (size.height - h) / 2;

    final bodyHalf = w * 0.31;
    final sleeveOuter = w * 0.5;
    final neckHalf = w * 0.13;
    final shoulderY = top + h * 0.08;
    final sleeveBottomY = top + h * 0.36;
    final armpitY = top + h * 0.32;
    final hemY = top + h;

    final teePath = Path()
      ..moveTo(cx - neckHalf, top)
      ..quadraticBezierTo(
        cx,
        top + (isBack ? h * 0.05 : h * 0.12),
        cx + neckHalf,
        top,
      )
      ..lineTo(cx + w * 0.34, shoulderY)
      ..lineTo(cx + sleeveOuter, top + h * 0.27)
      ..lineTo(cx + w * 0.40, sleeveBottomY)
      ..lineTo(cx + bodyHalf, armpitY)
      ..lineTo(cx + bodyHalf, hemY)
      ..lineTo(cx - bodyHalf, hemY)
      ..lineTo(cx - bodyHalf, armpitY)
      ..lineTo(cx - w * 0.40, sleeveBottomY)
      ..lineTo(cx - sleeveOuter, top + h * 0.27)
      ..lineTo(cx - w * 0.34, shoulderY)
      ..close();

    // Soft drop shadow beneath garment
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(
      teePath,
      Paint()..color = const Color(0x180F172A),
    );
    canvas.restore();

    canvas.drawPath(teePath, Paint()..color = garmentColor);

    final outlineColor = isLightGarment
        ? AppColors.borderStrong
        : AppColors.surface.withValues(alpha: 0.18);
    canvas.drawPath(
      teePath,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Collar rib line
    final collarPath = Path()
      ..moveTo(cx - neckHalf * 1.05, top + 2)
      ..quadraticBezierTo(
        cx,
        top + (isBack ? h * 0.08 : h * 0.16),
        cx + neckHalf * 1.05,
        top + 2,
      );
    canvas.drawPath(
      collarPath,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Determine safe print zone rect based on placement + side
    final showPrint = (isBack && placement == 'back') ||
        (!isBack && placement != 'back');
    if (!showPrint) return;

    final Rect printRect;
    if (placement == 'full' || placement == 'back') {
      printRect = Rect.fromCenter(
        center: Offset(cx, top + h * 0.47),
        width: bodyHalf * 1.24,
        height: h * 0.42,
      );
    } else {
      // Chest placement (left chest or centered crest)
      printRect = Rect.fromCenter(
        center: Offset(cx + bodyHalf * 0.22, top + h * 0.34),
        width: bodyHalf * 0.66,
        height: h * 0.2,
      );
    }

    // Precision cyan safe-zone border
    canvas.drawRRect(
      RRect.fromRectAndRadius(printRect, const Radius.circular(6)),
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(printRect, const Radius.circular(6)),
      Paint()
        ..color = AppColors.vfxIce.withValues(alpha: isLightGarment ? 0.9 : 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Crisp geometric mountain / print crest motif inside print zone
    if (!hideDefaultMotif) {
      final motifColor = isLightGarment ? AppColors.primary : AppColors.vfxIce;
      final crest = Path()
        ..moveTo(
          printRect.left + printRect.width * 0.18,
          printRect.bottom - printRect.height * 0.24,
        )
        ..lineTo(
          printRect.left + printRect.width * 0.44,
          printRect.top + printRect.height * 0.26,
        )
        ..lineTo(
          printRect.left + printRect.width * 0.62,
          printRect.bottom - printRect.height * 0.36,
        )
        ..lineTo(
          printRect.left + printRect.width * 0.72,
          printRect.top + printRect.height * 0.38,
        )
        ..lineTo(
          printRect.right - printRect.width * 0.16,
          printRect.bottom - printRect.height * 0.24,
        )
        ..close();
      canvas.drawPath(crest, Paint()..color = motifColor.withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(covariant _TeeMockupPainter oldDelegate) {
    return oldDelegate.garmentColor != garmentColor ||
        oldDelegate.placement != placement ||
        oldDelegate.isBack != isBack ||
        oldDelegate.hideDefaultMotif != hideDefaultMotif;
  }
}
