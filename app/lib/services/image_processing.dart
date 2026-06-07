import 'dart:math' as math;
import 'dart:typed_data';
import '../models/analysis_result.dart';

// ────────────────────────────────────────────
// Color space helpers
// ────────────────────────────────────────────

(double h, double s, double v) _rgbToHsv(double r, double g, double b) {
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final delta = max - min;
  double h = 0;
  if (delta > 0) {
    if (max == r) {
      h = 60 * ((g - b) / delta % 6);
    } else if (max == g) {
      h = 60 * ((b - r) / delta + 2);
    } else {
      h = 60 * ((r - g) / delta + 4);
    }
  }
  if (h < 0) h += 360;
  return (h, max > 0 ? delta / max : 0, max);
}

(double y, double cr, double cb) _rgbToYCrCb(int r, int g, int b) {
  return (
    0.299 * r + 0.587 * g + 0.114 * b,
    128 + 0.5 * r - 0.419 * g - 0.081 * b,
    128 - 0.169 * r - 0.331 * g + 0.5 * b,
  );
}

// ────────────────────────────────────────────
// Binary morphology on Uint8List (0 / 255)
// ────────────────────────────────────────────

Uint8List _erode(Uint8List src, int w, int h, int k) {
  final dst = Uint8List(w * h);
  final half = k ~/ 2;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      bool all = true;
      outer:
      for (int ky = -half; ky <= half; ky++) {
        for (int kx = -half; kx <= half; kx++) {
          final px = x + kx, py = y + ky;
          if (px < 0 || px >= w || py < 0 || py >= h || src[py * w + px] == 0) {
            all = false;
            break outer;
          }
        }
      }
      dst[y * w + x] = all ? 255 : 0;
    }
  }
  return dst;
}

Uint8List _dilate(Uint8List src, int w, int h, int k) {
  final dst = Uint8List(w * h);
  final half = k ~/ 2;
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      bool any = false;
      outer:
      for (int ky = -half; ky <= half; ky++) {
        for (int kx = -half; kx <= half; kx++) {
          final px = x + kx, py = y + ky;
          if (px >= 0 && px < w && py >= 0 && py < h && src[py * w + px] != 0) {
            any = true;
            break outer;
          }
        }
      }
      dst[y * w + x] = any ? 255 : 0;
    }
  }
  return dst;
}

Uint8List _open(Uint8List src, int w, int h, int k) =>
    _dilate(_erode(src, w, h, k), w, h, k);

Uint8List _close(Uint8List src, int w, int h, int k) =>
    _erode(_dilate(src, w, h, k), w, h, k);

// ────────────────────────────────────────────
// Connected components on binary image
// ────────────────────────────────────────────

class _Component {
  final List<int> pixels;
  int get area => pixels.length;
  _Component(this.pixels);
}

List<_Component> _findComponents(Uint8List bin, int w, int h) {
  final visited = Uint8List(w * h);
  final comps = <_Component>[];
  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final idx = y * w + x;
      if (bin[idx] == 0 || visited[idx] != 0) continue;
      final pixels = <int>[idx];
      visited[idx] = 1;
      final queue = <int>[idx];
      while (queue.isNotEmpty) {
        final cur = queue.removeAt(0);
        final cx = cur % w, cy = cur ~/ w;
        for (final (nx, ny) in [
          (cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)
        ]) {
          if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
          final nidx = ny * w + nx;
          if (bin[nidx] != 0 && visited[nidx] == 0) {
            visited[nidx] = 1;
            pixels.add(nidx);
            queue.add(nidx);
          }
        }
      }
      if (pixels.length >= 5) comps.add(_Component(pixels));
    }
  }
  return comps;
}

// ────────────────────────────────────────────
// Reference point detection
// Input: RGBA bytes (4 bytes/pixel), width, height
// ────────────────────────────────────────────

List<(double, double)> _findCircularDots(Uint8List bin, int w, int h, int maxN, {int minArea = 3, int maxArea = 800}) {
  final comps = _findComponents(bin, w, h);
  final cand = <(double score, double cx, double cy)>[];

  for (final c in comps) {
    if (c.area < minArea || c.area > maxArea) continue;
    int perim = 0;
    for (final idx in c.pixels) {
      final x = idx % w, y = idx ~/ w;
      if (x == 0 || x == w - 1 || y == 0 || y == h - 1) { perim++; continue; }
      if (bin[idx - w] == 0 || bin[idx + w] == 0 ||
          bin[idx - 1] == 0 || bin[idx + 1] == 0) {
        perim++;
      }
    }
    if (perim == 0) continue;
    final circ = 4 * math.pi * c.area / (perim * perim);
    if (circ < 0.4) continue;
    double sx = 0, sy = 0;
    for (final idx in c.pixels) { sx += idx % w; sy += idx ~/ w; }
    cand.add((c.area * circ, sx / c.area, sy / c.area));
  }

  cand.sort((a, b) => b.$1.compareTo(a.$1));
  final out = <(double, double)>[];
  for (final (_, cx, cy) in cand) {
    if (out.every((p) {
      final dx = p.$1 - cx, dy = p.$2 - cy;
      return dx * dx + dy * dy >= 900; // min 30px apart
    })) {
      out.add((cx, cy));
      if (out.length >= maxN) break;
    }
  }
  return out;
}

List<(double, double)> detectGreenRulerPoints(Uint8List rgba, int w, int h) {
  final mask = Uint8List(w * h);
  for (int i = 0; i < w * h; i++) {
    final o = i * 4;
    final (hue, sat, val) = _rgbToHsv(rgba[o] / 255, rgba[o + 1] / 255, rgba[o + 2] / 255);
    // OpenCV COLORMAP_BGR2HSV maps H to 0-179; our _rgbToHsv returns 0-360.
    // Python thresholds: h=54-84, s=230/255, v=50/255 → Dart: h=108-168, s>=0.902, v>=0.196
    if (hue >= 108 && hue <= 168 && sat >= 0.902 && val >= 0.196) {
      mask[i] = 255;
    }
  }
  // Python morphology: OPEN(3) → CLOSE(3) → DILATE(3,1)
  final opened = _open(mask, w, h, 3);
  final closed = _close(opened, w, h, 3);
  final dilated = _dilate(closed, w, h, 3);
  return _findCircularDots(dilated, w, h, 2, minArea: 10, maxArea: 2000);
}

List<(double, double)> detectLaserPoints(Uint8List rgba, int w, int h) {
  final mask = Uint8List(w * h);
  for (int i = 0; i < w * h; i++) {
    final o = i * 4;
    final (yC, cr, cb) = _rgbToYCrCb(rgba[o], rgba[o + 1], rgba[o + 2]);
    if (yC >= 200 && cr >= 155 && cb >= 80 && cb <= 130) mask[i] = 255;
  }
  final opened = _open(mask, w, h, 3);
  final dilated = _dilate(opened, w, h, 3);
  return _findCircularDots(dilated, w, h, 2);
}

// ────────────────────────────────────────────
// Heuristic anatomical points from cow mask
// ────────────────────────────────────────────

Map<String, (double, double)> detectAnatomicalPoints(Uint8List mask, int w, int h) {
  final comps = _findComponents(mask, w, h);
  if (comps.isEmpty) return {};
  final biggest = comps.reduce((a, b) => a.area > b.area ? a : b);

  // Build a clean component mask
  final cm = Uint8List(w * h);
  for (final idx in biggest.pixels) {
    cm[idx] = 255;
  }

  // Top / bottom profiles + bounding box
  final top = <int, int>{}, bot = <int, int>{};
  int minX = w, maxX = 0, minY = h, maxY = 0;
  for (final idx in biggest.pixels) {
    final x = idx % w, y = idx ~/ w;
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
    final t = top[x];
    if (t == null || y < t) top[x] = y;
    final b = bot[x];
    if (b == null || y > b) bot[x] = y;
  }
  final cowW = maxX - minX;
  final cowH = maxY - minY;

  // Facing direction
  double m10 = 0;
  for (final idx in biggest.pixels) { m10 += idx % w; }
  final cxMass = m10 / biggest.area;
  final facingRight = cxMass < (minX + cowW / 2);

  // ── helpers ──
  (double, double) highestInRange(int x0, int x1) {
    double bx = x0.toDouble(), by = double.infinity;
    for (int x = x0; x <= x1; x++) {
      if (top.containsKey(x) && top[x]! < by) { bx = x.toDouble(); by = top[x]!.toDouble(); }
    }
    return (bx, by);
  }

  (double, double) lowestInRange(int x0, int x1) {
    double bx = x0.toDouble(), by = -1.0;
    for (int x = x0; x <= x1; x++) {
      if (bot.containsKey(x) && bot[x]! > by) { bx = x.toDouble(); by = bot[x]!.toDouble(); }
    }
    return (bx, by);
  }

  (double, double)? findExtremity(int xL, int xR, int yT, int yB, bool wantMaxX) {
    final cxL = math.max(0, xL), cxR = math.min(w, xR);
    final cyT = math.max(0, yT), cyB = math.min(h, yB);
    if (cxR <= cxL || cyB <= cyT) return null;
    double bx = wantMaxX ? -1 : w.toDouble();
    double by = -1;
    for (int y = cyT; y < cyB; y++) {
      for (int x = cxL; x < cxR; x++) {
        if (cm[y * w + x] != 0) {
          if (wantMaxX && x > bx) { bx = x.toDouble(); by = y.toDouble(); }
          else if (!wantMaxX && x < bx) { bx = x.toDouble(); by = y.toDouble(); }
        }
      }
    }
    return by >= 0 ? (bx, by) : null;
  }

  // ── Cernelha (withers) ──
  final (cx0, cx1) = facingRight
      ? (minX + (cowW * 0.45).toInt(), minX + (cowW * 0.75).toInt())
      : (minX + (cowW * 0.25).toInt(), minX + (cowW * 0.55).toInt());
  final cernelha = highestInRange(cx0, cx1);

  // ── Anca (hip) ──
  final (ax0, ax1) = facingRight
      ? (minX + (cowW * 0.10).toInt(), minX + (cowW * 0.35).toInt())
      : (minX + (cowW * 0.65).toInt(), minX + (cowW * 0.90).toInt());
  final anca = highestInRange(ax0, ax1);

  // ── Chao frente / Chao tras ──
  final meioX = minX + cowW ~/ 2;
  final chaoFrente = facingRight ? lowestInRange(meioX, maxX) : lowestInRange(minX, meioX);
  final chaoTras = facingRight ? lowestInRange(minX, meioX) : lowestInRange(meioX, maxX);

  // ── b1 (shoulder / ilium) ──
  final dEspinha = (cernelha.$1 - anca.$1).abs();
  final boxY = minY;
  final bBoxH = cowH;

  (double, double) b1Inicio, b1Fim;
  if (facingRight) {
    final xMaxSeg = (minX + cowW) - (cowW * 0.08).toInt();
    b1Inicio = findExtremity(
      cernelha.$1.toInt(), xMaxSeg,
      (boxY + bBoxH * 0.35).toInt(), (boxY + bBoxH * 0.70).toInt(),
      true,
    ) ?? (cernelha.$1 + dEspinha * 0.25, cernelha.$2 + bBoxH * 0.45);
    final xMinSeg = minX + (cowW * 0.03).toInt();
    b1Fim = findExtremity(
      xMinSeg, anca.$1.toInt(),
      (boxY + bBoxH * 0.15).toInt(), (boxY + bBoxH * 0.45).toInt(),
      false,
    ) ?? (anca.$1 - dEspinha * 0.15, anca.$2 + bBoxH * 0.25);
  } else {
    final xMinSeg = minX + (cowW * 0.08).toInt();
    b1Inicio = findExtremity(
      xMinSeg, cernelha.$1.toInt(),
      (boxY + bBoxH * 0.35).toInt(), (boxY + bBoxH * 0.70).toInt(),
      false,
    ) ?? (cernelha.$1 - dEspinha * 0.25, cernelha.$2 + bBoxH * 0.45);
    final xMaxSeg = (minX + cowW) - (cowW * 0.03).toInt();
    b1Fim = findExtremity(
      anca.$1.toInt(), xMaxSeg,
      (boxY + bBoxH * 0.15).toInt(), (boxY + bBoxH * 0.45).toInt(),
      true,
    ) ?? (anca.$1 + dEspinha * 0.15, anca.$2 + bBoxH * 0.25);
  }

  return {
    'cernelha': cernelha,
    'chao_frente': chaoFrente,
    'anca': anca,
    'chao_tras': chaoTras,
    'b1_inicio': b1Inicio,
    'b1_fim': b1Fim,
  };
}

// ────────────────────────────────────────────
// Measurement calculation
// ────────────────────────────────────────────

Measurements calculateMeasurements(
  List<(double, double)> refs,
  Map<String, (double, double)> anat,
  bool isRuler,
) {
  if (refs.length < 2) {
    return const Measurements(a1Cm: 0, a2Cm: 0, b1Cm: 0);
  }
  final dx = refs[0].$1 - refs[1].$1;
  final dy = refs[0].$2 - refs[1].$2;
  final refPx = math.sqrt(dx * dx + dy * dy);
  final refCm = isRuler ? 100.0 : 32.0;
  final ppc = refPx / refCm;

  double dist((double, double)? a, (double, double)? b) {
    if (a == null || b == null) return 0;
    final ddx = a.$1 - b.$1;
    final ddy = a.$2 - b.$2;
    return math.sqrt(ddx * ddx + ddy * ddy);
  }

  return Measurements(
    a1Cm: dist(anat['cernelha'], anat['chao_frente']) / ppc,
    a2Cm: dist(anat['anca'], anat['chao_tras']) / ppc,
    b1Cm: dist(anat['b1_inicio'], anat['b1_fim']) / ppc,
  );
}
