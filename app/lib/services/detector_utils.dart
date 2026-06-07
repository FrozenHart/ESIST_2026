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

  static List<Detection> decode(Float32List output0, int imgW, int imgH) {
    final detections = <Detection>[];
    debugPrint('[DECODE] output0 length=${output0.length}');

    // Check if the tensor shape matches expected stride
    if (output0.length < 4 * numAnchors) {
      debugPrint('[DECODE] ERROR: output0 too small for anchors');
      return detections;
    }

    for (int i = 0; i < numAnchors; i++) {
      final cx = output0[i];
      final cy = output0[1 * numAnchors + i];
      final w = output0[2 * numAnchors + i];
      final h = output0[3 * numAnchors + i];

      final cowScore = output0[(4 + 19) * numAnchors + i];
      if (cowScore < scoreThreshold) continue;

      final x1 = ((cx - w / 2) * imgW).clamp(0.0, imgW.toDouble()).toDouble();
      final y1 = ((cy - h / 2) * imgH).clamp(0.0, imgH.toDouble()).toDouble();
      final x2 = ((cx + w / 2) * imgW).clamp(0.0, imgW.toDouble()).toDouble();
      final y2 = ((cy + h / 2) * imgH).clamp(0.0, imgH.toDouble()).toDouble();

      final coeffs = Float32List(numMaskCoeffs);
      for (int j = 0; j < numMaskCoeffs; j++) {
        coeffs[j] = output0[(4 + numClasses + j) * numAnchors + i];
      }

      detections.add(Detection(x1, y1, x2, y2, cowScore, coeffs));
      debugPrint('[DECODE] detection #${detections.length} score=${cowScore.toStringAsFixed(4)} box=[${x1.toStringAsFixed(1)}, ${y1.toStringAsFixed(1)}, ${x2.toStringAsFixed(1)}, ${y2.toStringAsFixed(1)}]');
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

  static Uint8List reconstructMask(
    Float32List coeffs,
    Float32List prototypes,
    int imgW,
    int imgH,
  ) {
    final mask = Float32List(maskSize * maskSize);

    for (int y = 0; y < maskSize; y++) {
      for (int x = 0; x < maskSize; x++) {
        double sum = 0;
        for (int j = 0; j < numMaskCoeffs; j++) {
          sum +=
              coeffs[j] *
              prototypes[j * maskSize * maskSize + y * maskSize + x];
        }
        mask[y * maskSize + x] = _sigmoid(sum) > 0.5 ? 255.0 : 0.0;
      }
    }

    final result = Uint8List(imgW * imgH);
    for (int y = 0; y < imgH; y++) {
      for (int x = 0; x < imgW; x++) {
        final srcX = x * maskSize ~/ imgW;
        final srcY = y * maskSize ~/ imgH;
        result[y * imgW + x] = mask[srcY * maskSize + srcX].toInt();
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
    debugPrint('[PROCESS] reconstructing mask for best detection (score=${survivors[0].score.toStringAsFixed(4)})...');
    final mask = reconstructMask(survivors[0].maskCoeffs, output1, imgW, imgH);
    debugPrint('[PROCESS] mask non-zero pixels: ${mask.where((b) => b > 0).length}');
    return (survivors, mask);
  }
}
