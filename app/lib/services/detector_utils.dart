import 'dart:math' as math;
import 'package:flutter/foundation.dart';

class Detection {
  final double x1, y1, x2, y2;
  final double score;
  final Float32List maskCoeffs;

  Detection(this.x1, this.y1, this.x2, this.y2, this.score, this.maskCoeffs);

  double get w => x2 - x1;
  double get h => y2 - y1;
}

class YOLOv8SegDecoder {
  static const int numClasses = 80;
  static const int numMaskCoeffs = 32;
  static const int numAnchors = 8400;
  static const int maskSize = 160;
  static const double scoreThreshold = 0.5;
  static const double iouThreshold = 0.7;
  static const int modelInputSize = 640;

  static double _sigmoid(double x) => 1 / (1 + math.exp(-x));

  static double _iou(Detection a, Detection b) {
    final ix1 = math.max(a.x1, b.x1);
    final iy1 = math.max(a.y1, b.y1);
    final ix2 = math.min(a.x2, b.x2);
    final iy2 = math.min(a.y2, b.y2);
    final inter = math.max(0, ix2 - ix1) * math.max(0, iy2 - iy1);
    final areaA = a.w * a.h;
    final areaB = b.w * b.h;
    return inter / (areaA + areaB - inter);
  }

  // ─────────────────────────────────────────────────────────────────
  // BUG FIX #1 (decode): The TFLite model output bounding box coords
  // (cx, cy, w, h) are in 0-1 normalized space relative to 640×640.
  // The old code treated them as 640×640 pixel values when subtracting
  // the letterbox padding, producing x1/x2 ≈ 0 for every detection.
  // Fix: multiply by modelInputSize to get pixel space, subtract
  // letterbox padding, then divide by letterbox scale.
  // ─────────────────────────────────────────────────────────────────
  static List<Detection> decode(Float32List output0, int imgW, int imgH) {
    final detections = <Detection>[];
    debugPrint('[DECODE] output0 length=${output0.length}');

    if (output0.length < 4 * numAnchors) {
      debugPrint('[DECODE] ERROR: output0 too small for anchors');
      return detections;
    }

    // Letterbox params: TFLite input was imgW×imgH → 640×640 with uniform padding.
    final double lbScale =
    math.min(modelInputSize / imgW, modelInputSize / imgH);
    final double lbPadX = (modelInputSize - imgW * lbScale) / 2;
    final double lbPadY = (modelInputSize - imgH * lbScale) / 2;

    for (int i = 0; i < numAnchors; i++) {
      // Convert from [0, 1] normalized → [0, 640] pixel space
      final double cxPx = output0[i] * modelInputSize;
      final double cyPx = output0[1 * numAnchors + i] * modelInputSize;
      final double wPx  = output0[2 * numAnchors + i] * modelInputSize;
      final double hPx  = output0[3 * numAnchors + i] * modelInputSize;

      final cowScore = output0[(4 + 19) * numAnchors + i];
      if (cowScore < scoreThreshold) continue;

      // Convert from 640×640 pixel space → original image pixel space
      final x1 =
      ((cxPx - wPx / 2 - lbPadX) / lbScale).clamp(0.0, imgW.toDouble());
      final y1 =
      ((cyPx - hPx / 2 - lbPadY) / lbScale).clamp(0.0, imgH.toDouble());
      final x2 =
      ((cxPx + wPx / 2 - lbPadX) / lbScale).clamp(0.0, imgW.toDouble());
      final y2 =
      ((cyPx + hPx / 2 - lbPadY) / lbScale).clamp(0.0, imgH.toDouble());

      final coeffs = Float32List(numMaskCoeffs);
      for (int j = 0; j < numMaskCoeffs; j++) {
        coeffs[j] = output0[(4 + numClasses + j) * numAnchors + i];
      }

      detections.add(Detection(x1, y1, x2, y2, cowScore, coeffs));
      debugPrint(
          '[DECODE] detection #${detections.length} score=${cowScore.toStringAsFixed(4)} '
              'box=[${x1.toStringAsFixed(1)}, ${y1.toStringAsFixed(1)}, '
              '${x2.toStringAsFixed(1)}, ${y2.toStringAsFixed(1)}]');
    }

    debugPrint('[DECODE] total detections above threshold: ${detections.length}');
    return detections;
  }

  static List<Detection> nms(List<Detection> detections) {
    if (detections.isEmpty) {
      debugPrint('[NMS] no detections to filter');
      return [];
    }
    debugPrint('[NMS] input count: ${detections.length}');
    detections.sort((a, b) => b.score.compareTo(a.score));
    final result = <Detection>[];
    while (detections.isNotEmpty) {
      final best = detections.removeAt(0);
      result.add(best);
      detections.retainWhere((d) => _iou(best, d) < iouThreshold);
    }
    debugPrint('[NMS] survivors: ${result.length}');
    return result;
  }

  // ─────────────────────────────────────────────────────────────────
  // BUG FIX #2 (reconstructMask): The old code naively scaled the
  // 160×160 prototype mask directly to imgW×imgH:
  //   srcX = x * 160 / imgW
  // This ignores the letterbox padding that was added when the image
  // was resized to 640×640 for the model.  For a 3000×4000 portrait
  // image the letterbox adds ~80 px of horizontal padding, so the
  // cow's mask in 160×160 space spans x ≈ [20, 140], not [0, 160].
  // Scaling that naively to 3000 px squashes the cow into the centre
  // third of the image, putting every anatomical point in the wrong
  // place.
  //
  // Fix: for every pixel (x, y) in the original image, compute the
  // corresponding mask coordinate accounting for the letterbox:
  //   mask_x = x * (lbScale/4) + lbPadX/4
  //   mask_y = y * (lbScale/4) + lbPadY/4
  // This is identical to what Python/Ultralytics does internally.
  // ─────────────────────────────────────────────────────────────────
  static Uint8List reconstructMask(
      Float32List coeffs,
      Float32List prototypes,
      int imgW,
      int imgH,
      ) {
    // Step 1: build the 160×160 float probability map (sigmoid, no threshold).
    final mask = Float32List(maskSize * maskSize);
    for (int y = 0; y < maskSize; y++) {
      for (int x = 0; x < maskSize; x++) {
        double sum = 0;
        for (int j = 0; j < numMaskCoeffs; j++) {
          sum +=
              coeffs[j] *
                  prototypes[y * maskSize * numMaskCoeffs + x * numMaskCoeffs + j];
        }
        mask[y * maskSize + x] = _sigmoid(sum);
      }
    }

    // Probe raw sum values at a few positions in the 160×160 mask
    final rawSums = <double>[];
    for (final (rx, ry) in [(40, 40), (80, 80), (120, 120), (60, 40), (100, 80)]) {
      double s = 0;
      for (int j = 0; j < numMaskCoeffs; j++) {
        s += coeffs[j] * prototypes[ry * maskSize * numMaskCoeffs + rx * numMaskCoeffs + j];
      }
      rawSums.add(s);
    }
    debugPrint('[MASK] raw sums at (40,40),(80,80),(120,120),(60,40),(100,80): '
        '${rawSums.map((v) => v.toStringAsFixed(2)).toList()}');

    // Probe: count >0.5 in step1 mask and sample row 80
    final nzCount = mask.where((v) => v > 0.5).length;
    final row80 = [for (int x = 0; x < maskSize; x++) mask[80 * maskSize + x]];
    final row80nz = row80.where((v) => v > 0.5).length;
    final row80mean = row80.fold(0.0, (a, b) => a + b) / maskSize;
    debugPrint('[MASK] step1 160x160: p>0.5=$nzCount/${maskSize * maskSize} '
        '(${(nzCount * 100.0 / (maskSize * maskSize)).toStringAsFixed(1)}%) '
        'row80 p>0.5=$row80nz/160 mean=${row80mean.toStringAsFixed(3)}');

    // Probe prototypes: first 32 values, and step=25600 stride
    debugPrint('[MASK] prototypes[0..31]=${prototypes.take(32).map((v) => v.toStringAsFixed(4)).toList()}');
    debugPrint('[MASK] prototypes[25600..25631]=${prototypes.skip(25600).take(32).map((v) => v.toStringAsFixed(4)).toList()}');

    // Step 2: bilinear upscale from 160×160 to full image,
    // compensating for the letterbox applied before inference.
    final double lbScale =
    math.min(modelInputSize / imgW, modelInputSize / imgH);
    final double lbPadX = (modelInputSize - imgW * lbScale) / 2;
    final double lbPadY = (modelInputSize - imgH * lbScale) / 2;
    final double mScale = lbScale / 4.0;
    final double mPadX  = lbPadX  / 4.0;
    final double mPadY  = lbPadY  / 4.0;
    final double lastIdx = maskSize - 1.0;

    final result = Uint8List(imgW * imgH);
    for (int y = 0; y < imgH; y++) {
      for (int x = 0; x < imgW; x++) {
        final srcX = (x * mScale + mPadX).clamp(0.0, lastIdx);
        final srcY = (y * mScale + mPadY).clamp(0.0, lastIdx);

        final x0 = srcX.toInt();
        final y0 = srcY.toInt();
        final x1 = (x0 + 1).clamp(0, maskSize - 1);
        final y1 = (y0 + 1).clamp(0, maskSize - 1);
        final dx = srcX - x0;
        final dy = srcY - y0;

        final v00 = mask[y0 * maskSize + x0];
        final v10 = mask[y0 * maskSize + x1];
        final v01 = mask[y1 * maskSize + x0];
        final v11 = mask[y1 * maskSize + x1];

        final v = (v00 * (1 - dx) + v10 * dx) * (1 - dy) +
                  (v01 * (1 - dx) + v11 * dx) * dy;

        result[y * imgW + x] = v > 0.5 ? 255 : 0;
      }
    }

    return result;
  }

  static (List<Detection>, Uint8List?) process(
      Float32List output0,
      Float32List output1,
      int imgW,
      int imgH,
      ) {
    debugPrint('[PROCESS] imgW=$imgW imgH=$imgH');
    final dets = decode(output0, imgW, imgH);
    if (dets.isEmpty) {
      debugPrint('[PROCESS] no detections after decode');
      return ([], null);
    }
    final survivors = nms(dets);
    if (survivors.isEmpty) {
      debugPrint('[PROCESS] no survivors after NMS');
      return ([], null);
    }
    debugPrint('[PROCESS] survivors: ${survivors.length}');
    survivors.sort((a, b) => b.score.compareTo(a.score));
    debugPrint(
        '[PROCESS] reconstructing mask for best detection '
            '(score=${survivors[0].score.toStringAsFixed(4)})...');
    final best = survivors[0];
    debugPrint('[PROCESS] best box=[${best.x1.toStringAsFixed(1)}, ${best.y1.toStringAsFixed(1)}, '
        '${best.x2.toStringAsFixed(1)}, ${best.y2.toStringAsFixed(1)}]');
    debugPrint('[PROCESS] best coefs: ${best.maskCoeffs.take(32).toList()}');
    final mask = reconstructMask(best.maskCoeffs, output1, imgW, imgH);
    debugPrint(
        '[PROCESS] mask non-zero pixels: ${mask.where((b) => b > 0).length}');
    return (survivors, mask);
  }
}