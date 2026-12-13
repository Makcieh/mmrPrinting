import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Lightweight 3D vector for STL triangle vertices and normals.
@immutable
class StlVec3 {
  const StlVec3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}

@immutable
class StlTriangle {
  const StlTriangle({
    required this.v0,
    required this.v1,
    required this.v2,
    required this.normal,
  });

  final StlVec3 v0;
  final StlVec3 v1;
  final StlVec3 v2;
  final StlVec3 normal;
}

/// Parsed 3D STL mesh normalized to `[-1, 1]` for smooth interactive Canvas
/// rendering, along with real millimeter bounding-box dimensions and triangle counts.
@immutable
class ParsedStlMesh {
  const ParsedStlMesh({
    required this.triangles,
    required this.totalTriangleCount,
    required this.widthMm,
    required this.depthMm,
    required this.heightMm,
    required this.isBinary,
  });

  /// Downsampled & centered triangles (normalized into ~[-1.1, 1.1]) for 60fps painting.
  final List<StlTriangle> triangles;

  /// Original full triangle count in the STL file.
  final int totalTriangleCount;

  final double widthMm;
  final double depthMm;
  final double heightMm;
  final bool isBinary;

  String get formattedDimensions =>
      '${widthMm.round()} × ${depthMm.round()} × ${heightMm.round()} mm';

  String get triangleSummary {
    if (totalTriangleCount >= 1000) {
      return '${(totalTriangleCount / 1000).toStringAsFixed(1)}k tris';
    }
    return '$totalTriangleCount tris';
  }
}

/// Pure-Dart parser supporting **Binary STL**, **ASCII STL**, and **Wavefront OBJ** files.
abstract final class StlMeshParser {
  static const int _maxRenderTriangles = 640;

  /// Automatically parses `.STL` or `.OBJ` bytes based on [extension].
  static ParsedStlMesh? parseModel(Uint8List bytes, String extension) {
    final ext = extension.trim().toUpperCase();
    if (ext == 'OBJ') return parseObj(bytes);
    if (ext == 'STL') return parse(bytes);
    return null;
  }

  /// Parses an ASCII Wavefront `.obj` mesh (supports triangles & n-gon fan triangulation).
  static ParsedStlMesh? parseObj(Uint8List bytes) {
    if (bytes.length < 10) return null;
    final text = String.fromCharCodes(bytes);
    final vertices = <StlVec3>[];
    final faceTriples = <(int, int, int)>[];

    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    double minZ = double.infinity, maxZ = double.negativeInfinity;

    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('v ')) {
        final parts = line.split(RegExp(r'\s+'));
        if (parts.length >= 4) {
          final x = double.tryParse(parts[1]);
          final y = double.tryParse(parts[2]);
          final z = double.tryParse(parts[3]);
          if (x != null && y != null && z != null) {
            vertices.add(StlVec3(x, y, z));
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
            if (z < minZ) minZ = z;
            if (z > maxZ) maxZ = z;
          }
        }
      } else if (line.startsWith('f ')) {
        final parts = line.split(RegExp(r'\s+')).skip(1).toList();
        final indices = <int>[];
        for (final token in parts) {
          final rawIdx = int.tryParse(token.split('/').first);
          if (rawIdx == null) continue;
          final resolved = rawIdx < 0 ? vertices.length + rawIdx : rawIdx - 1;
          if (resolved >= 0 && resolved < vertices.length) {
            indices.add(resolved);
          }
        }
        if (indices.length >= 3) {
          for (var i = 1; i + 1 < indices.length; i++) {
            faceTriples.add((indices[0], indices[i], indices[i + 1]));
          }
        }
      }
    }

    if (vertices.isEmpty || faceTriples.isEmpty || !minX.isFinite) return null;

    final step = math.max(1, (faceTriples.length / _maxRenderTriangles).ceil());
    final rawTriangles = <StlTriangle>[];
    for (var i = 0; i < faceTriples.length; i += step) {
      final (a, b, c) = faceTriples[i];
      // OBJ is typically Y-up (already matches our renderer's Y-up)
      final v0 = vertices[a];
      final v1 = vertices[b];
      final v2 = vertices[c];
      rawTriangles.add(
        StlTriangle(
          v0: v0,
          v1: v1,
          v2: v2,
          normal: _computeNormal(v0, v1, v2),
        ),
      );
    }

    return _normalize(
      rawTriangles: rawTriangles,
      totalCount: faceTriples.length,
      minX: minX,
      maxX: maxX,
      minY: minZ,
      maxY: maxZ,
      minZ: minY,
      maxZ: maxY,
      isBinary: false,
    );
  }

  /// Generates a clean sample printable ASCII STL mesh (faceted rover chassis
  /// shell: 128 × 84 × 46 mm) for instant Blender-revision demos & downloads.
  static Uint8List buildSampleRoverStlBytes() {
    final sb = StringBuffer('solid mmr_rover_chassis_v2\n');
    void addQuad(
      List<double> a,
      List<double> b,
      List<double> c,
      List<double> d,
    ) {
      void tri(List<double> p0, List<double> p1, List<double> p2) {
        sb.writeln('  facet normal 0 0 1');
        sb.writeln('    outer loop');
        sb.writeln('      vertex ${p0[0]} ${p0[1]} ${p0[2]}');
        sb.writeln('      vertex ${p1[0]} ${p1[1]} ${p1[2]}');
        sb.writeln('      vertex ${p2[0]} ${p2[1]} ${p2[2]}');
        sb.writeln('    endloop');
        sb.writeln('  endfacet');
      }

      tri(a, b, c);
      tri(a, c, d);
    }

    void addBox(
      double x0,
      double y0,
      double z0,
      double x1,
      double y1,
      double z1,
    ) {
      // Bottom & top
      addQuad([x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0]);
      addQuad([x0, y0, z1], [x0, y1, z1], [x1, y1, z1], [x1, y0, z1]);
      // Front & back
      addQuad([x0, y0, z0], [x0, y0, z1], [x1, y0, z1], [x1, y0, z0]);
      addQuad([x0, y1, z0], [x1, y1, z0], [x1, y1, z1], [x0, y1, z1]);
      // Left & right
      addQuad([x0, y0, z0], [x0, y1, z0], [x0, y1, z1], [x0, y0, z1]);
      addQuad([x1, y0, z0], [x1, y0, z1], [x1, y1, z1], [x1, y1, z0]);
    }

    // Main base deck (128 x 84 x 18 mm)
    addBox(0, 0, 0, 128, 84, 18);
    // Reinforced sensor turret housing (80 x 56 x 28 mm on top)
    addBox(24, 14, 18, 104, 70, 46);
    // Front camera visor block
    addBox(104, 24, 22, 122, 60, 40);
    // Wheel-arch reinforcement mounts
    addBox(8, -4, 4, 34, 88, 22);
    addBox(94, -4, 4, 120, 88, 22);

    sb.writeln('endsolid mmr_rover_chassis_v2');
    return Uint8List.fromList(sb.toString().codeUnits);
  }

  /// Generates placeholder Blender source header bytes for offline demo downloads.
  static Uint8List buildDemoBlendBytes(String title) {
    final text =
        'BLENDER-v306\n# MMR Printing Apokon Studio — Demo Blender Project\n# Model: $title\n';
    return Uint8List.fromList(text.codeUnits);
  }

  static ParsedStlMesh? parse(Uint8List bytes) {
    if (bytes.length < 15) return null;

    // Check binary STL first: 80-byte header + 4-byte uint32 count + count*50 bytes
    if (bytes.length >= 84) {
      final bd = ByteData.sublistView(bytes);
      final count = bd.getUint32(80, Endian.little);
      final expectedBytes = 84 + count * 50;
      if (count > 0 &&
          count < 5_000_000 &&
          (expectedBytes == bytes.length ||
              (bytes.length > expectedBytes && expectedBytes >= 134))) {
        return _parseBinary(bd, count);
      }
    }

    // Fallback to ASCII STL
    return _parseAscii(bytes);
  }

  static ParsedStlMesh? _parseBinary(ByteData bd, int count) {
    final step = math.max(1, (count / _maxRenderTriangles).ceil());
    final rawTriangles = <StlTriangle>[];

    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    double minZ = double.infinity, maxZ = double.negativeInfinity;

    // Sample bounding box + render subset in one fast pass
    final bboxStep = math.max(1, (count / 8000).ceil());
    for (var i = 0; i < count; i++) {
      final needsRender = i % step == 0;
      final needsBbox = i % bboxStep == 0;
      if (!needsRender && !needsBbox) continue;

      final offset = 84 + i * 50;
      if (offset + 48 > bd.lengthInBytes) break;

      final v0x = bd.getFloat32(offset + 12, Endian.little);
      final v0y = bd.getFloat32(offset + 16, Endian.little);
      final v0z = bd.getFloat32(offset + 20, Endian.little);

      final v1x = bd.getFloat32(offset + 24, Endian.little);
      final v1y = bd.getFloat32(offset + 28, Endian.little);
      final v1z = bd.getFloat32(offset + 32, Endian.little);

      final v2x = bd.getFloat32(offset + 36, Endian.little);
      final v2y = bd.getFloat32(offset + 40, Endian.little);
      final v2z = bd.getFloat32(offset + 44, Endian.little);

      if (!v0x.isFinite || !v1x.isFinite || !v2x.isFinite) continue;

      if (v0x < minX) minX = v0x;
      if (v0x > maxX) maxX = v0x;
      if (v1x < minX) minX = v1x;
      if (v1x > maxX) maxX = v1x;
      if (v2x < minX) minX = v2x;
      if (v2x > maxX) maxX = v2x;

      if (v0y < minY) minY = v0y;
      if (v0y > maxY) maxY = v0y;
      if (v1y < minY) minY = v1y;
      if (v1y > maxY) maxY = v1y;
      if (v2y < minY) minY = v2y;
      if (v2y > maxY) maxY = v2y;

      if (v0z < minZ) minZ = v0z;
      if (v0z > maxZ) maxZ = v0z;
      if (v1z < minZ) minZ = v1z;
      if (v1z > maxZ) maxZ = v1z;
      if (v2z < minZ) minZ = v2z;
      if (v2z > maxZ) maxZ = v2z;

      if (needsRender) {
        final v0 = StlVec3(v0x, v0z, v0y); // Map STL Z-up to renderer Y-up
        final v1 = StlVec3(v1x, v1z, v1y);
        final v2 = StlVec3(v2x, v2z, v2y);
        rawTriangles.add(
          StlTriangle(
            v0: v0,
            v1: v1,
            v2: v2,
            normal: _computeNormal(v0, v1, v2),
          ),
        );
      }
    }

    if (rawTriangles.isEmpty || !minX.isFinite) return null;
    return _normalize(
      rawTriangles: rawTriangles,
      totalCount: count,
      minX: minX,
      maxX: maxX,
      minY: minY,
      maxY: maxY,
      minZ: minZ,
      maxZ: maxZ,
      isBinary: true,
    );
  }

  static ParsedStlMesh? _parseAscii(Uint8List bytes) {
    final text = String.fromCharCodes(bytes);
    if (!text.toLowerCase().contains('vertex')) return null;

    final vertexRegex = RegExp(
      r'vertex\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)\s+([-+]?\d*\.?\d+(?:[eE][-+]?\d+)?)',
      caseSensitive: false,
    );
    final matches = vertexRegex.allMatches(text).toList();
    final totalTris = matches.length ~/ 3;
    if (totalTris == 0) return null;

    final step = math.max(1, (totalTris / _maxRenderTriangles).ceil());
    final rawTriangles = <StlTriangle>[];

    double minX = double.infinity, maxX = double.negativeInfinity;
    double minY = double.infinity, maxY = double.negativeInfinity;
    double minZ = double.infinity, maxZ = double.negativeInfinity;

    for (var i = 0; i < totalTris; i++) {
      final m0 = matches[i * 3];
      final m1 = matches[i * 3 + 1];
      final m2 = matches[i * 3 + 2];

      final v0x = double.parse(m0.group(1)!);
      final v0y = double.parse(m0.group(2)!);
      final v0z = double.parse(m0.group(3)!);

      final v1x = double.parse(m1.group(1)!);
      final v1y = double.parse(m1.group(2)!);
      final v1z = double.parse(m1.group(3)!);

      final v2x = double.parse(m2.group(1)!);
      final v2y = double.parse(m2.group(2)!);
      final v2z = double.parse(m2.group(3)!);

      for (final x in [v0x, v1x, v2x]) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
      }
      for (final y in [v0y, v1y, v2y]) {
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
      for (final z in [v0z, v1z, v2z]) {
        if (z < minZ) minZ = z;
        if (z > maxZ) maxZ = z;
      }

      if (i % step == 0) {
        final v0 = StlVec3(v0x, v0z, v0y); // STL Z-up -> renderer Y-up
        final v1 = StlVec3(v1x, v1z, v1y);
        final v2 = StlVec3(v2x, v2z, v2y);
        rawTriangles.add(
          StlTriangle(
            v0: v0,
            v1: v1,
            v2: v2,
            normal: _computeNormal(v0, v1, v2),
          ),
        );
      }
    }

    if (rawTriangles.isEmpty) return null;
    return _normalize(
      rawTriangles: rawTriangles,
      totalCount: totalTris,
      minX: minX,
      maxX: maxX,
      minY: minY,
      maxY: maxY,
      minZ: minZ,
      maxZ: maxZ,
      isBinary: false,
    );
  }

  static ParsedStlMesh _normalize({
    required List<StlTriangle> rawTriangles,
    required int totalCount,
    required double minX,
    required double maxX,
    required double minY,
    required double maxY,
    required double minZ,
    required double maxZ,
    required bool isBinary,
  }) {
    final width = (maxX - minX).abs();
    final depth = (maxY - minY).abs();
    final height = (maxZ - minZ).abs();
    final maxExtent = math.max(math.max(width, depth), math.max(height, 0.001));
    final normScale = 2.0 / maxExtent;

    final cx = (minX + maxX) / 2;
    final cy = (minZ + maxZ) / 2; // renderer Y is STL Z
    final cz = (minY + maxY) / 2; // renderer Z is STL Y

    StlVec3 norm(StlVec3 v) => StlVec3(
          (v.x - cx) * normScale,
          (v.y - cy) * normScale,
          (v.z - cz) * normScale,
        );

    final normalized = rawTriangles
        .map(
          (t) => StlTriangle(
            v0: norm(t.v0),
            v1: norm(t.v1),
            v2: norm(t.v2),
            normal: t.normal,
          ),
        )
        .toList(growable: false);

    return ParsedStlMesh(
      triangles: normalized,
      totalTriangleCount: totalCount,
      widthMm: width,
      depthMm: depth,
      heightMm: height,
      isBinary: isBinary,
    );
  }

  static StlVec3 _computeNormal(StlVec3 a, StlVec3 b, StlVec3 c) {
    final ux = b.x - a.x;
    final uy = b.y - a.y;
    final uz = b.z - a.z;
    final vx = c.x - a.x;
    final vy = c.y - a.y;
    final vz = c.z - a.z;
    final nx = uy * vz - uz * vy;
    final ny = uz * vx - ux * vz;
    final nz = ux * vy - uy * vx;
    final len = math.sqrt(nx * nx + ny * ny + nz * nz);
    if (len < 1e-6) return const StlVec3(0, 1, 0);
    return StlVec3(nx / len, ny / len, nz / len);
  }
}
