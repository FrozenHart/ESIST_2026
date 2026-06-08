import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:tflite_flutter/tflite_flutter.dart';

class TfliteService {
  Interpreter? _interpreter;

  Future<void> loadModel() async {
    debugPrint('[TFLITE] Loading model from asset...');
    final byteData = await rootBundle.load('assets/models/yolov8n-seg_float32.tflite');
    debugPrint('[TFLITE] Asset loaded: ${byteData.lengthInBytes} bytes');
    final tempDir = Directory.systemTemp;
    final file = File('${tempDir.path}/yolov8n-seg_float32.tflite');
    await file.writeAsBytes(byteData.buffer.asUint8List());
    debugPrint('[TFLITE] Copied to temp file: ${file.path}');

    final options = InterpreterOptions()..threads = 4;

    // XNNPack handles PAD ops correctly (fixes "Node number 157 (PAD) failed to prepare")
    try {
      options.addDelegate(XNNPackDelegate(options: XNNPackDelegateOptions(numThreads: 4)));
      debugPrint('[TFLITE] XNNPack delegate added');
    } catch (e) {
      debugPrint('[TFLITE] XNNPack unavailable, falling back to NNAPI: $e');
      options.useNnApiForAndroid = true;
    }

    _interpreter = Interpreter.fromFile(file, options: options);
    debugPrint('[TFLITE] Model loaded OK');
  }

  Future<(Float32List, Float32List)> runInference(Uint8List imageBytes) async {
    debugPrint('[TFLITE] runInference start, bytes=${imageBytes.length}');
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    debugPrint('[TFLITE] Decoded image: ${img.width}x${img.height}');
    final resized = await _resizeImage(img, 640, 640);
    final flatInput = await _imageToInput(resized);
    debugPrint('[TFLITE] Input tensor ready, length=${flatInput.length}');

    // Reshape from flat Float32List to the model's expected shape [1, 640, 640, 3]
    // Without this, getInputShapeIfDifferent returns [] → resizeInputTensor(0, [])
    // → allocateTensors fails on the PAD op (0D vs 4D mismatch)
    final inputShape = _interpreter!.getInputTensor(0).shape;
    debugPrint('[TFLITE] Expected input shape: $inputShape');
    final Object input = inputShape.length > 1
        ? flatInput.reshape<double>(inputShape)
        : flatInput;

    const detLen = 1 * 116 * 8400;
    const maskLen = 1 * 32 * 160 * 160;
    final output0 = Float32List(detLen);
    final output1 = Float32List(maskLen);

    _interpreter!.runForMultipleInputs(
      [input],
      {0: output0.buffer, 1: output1.buffer},
    );
    debugPrint('[TFLITE] Inference done, out0=${output0.length}, out1=${output1.length}');
    debugPrint('[TFLITE] out0 first 10: ${output0.take(10).toList()}');

    // Probe output tensor shapes to detect NHWC vs NCHW layout
    try {
      final out0Shape = _interpreter!.getOutputTensor(0).shape;
      final out1Shape = _interpreter!.getOutputTensor(1).shape;
      debugPrint('[TFLITE] Output0 shape: $out0Shape');
      debugPrint('[TFLITE] Output1 shape: $out1Shape');
    } catch (_) {}

    // Probe output1 (prototypes): first 32 values tell us the layout.
    // If NHWC ([1,160,160,32]), output1[0..31] = all 32 channels at pixel (0,0).
    // If NCHW ([1,32,160,160]), output1[0..31] = first 32 pixels of channel 0.
    final proto0 = output1.take(32).toList();
    debugPrint('[TFLITE] out1[0..31]: $proto0');

    // Probe all 116 channels at anchor 0 to verify output layout
    final buf = StringBuffer();
    for (int c = 0; c < 116; c++) {
      final v = output0[c * 8400];
      if (v.abs() > 0.001) {
        buf.write('ch$c=${v.toStringAsFixed(4)} ');
      }
    }
    debugPrint('[TFLITE] Non-zero channels at anchor 0: $buf');
    // Also check the max/min across all 8400 anchors for class 19
    double maxCls = -1e9, minCls = 1e9;
    for (int i = 0; i < 8400; i++) {
      final v = output0[23 * 8400 + i];
      if (v > maxCls) maxCls = v;
      if (v < minCls) minCls = v;
    }
    debugPrint('[TFLITE] Class-19 (cow) across all anchors: min=$minCls max=$maxCls');
    // Same for class 16 (dog), 17 (horse), 18 (sheep) to see if ANY class fires
    for (final cls in [16, 17, 18, 20, 21]) {
      double mx = -1e9;
      for (int i = 0; i < 8400; i++) {
        final v = output0[(4 + cls) * 8400 + i];
        if (v > mx) mx = v;
      }
      debugPrint('[TFLITE]  Class $cls max score: $mx');
    }

    return (output0, output1);
  }

  Future<(Float32List, Float32List)> runInferenceFromImage(ui.Image image) async {
    debugPrint('[TFLITE] runInferenceFromImage, image=${image.width}x${image.height}');
    final resized = await _resizeImage(image, 640, 640);
    final flatInput = await _imageToInput(resized);
    debugPrint('[TFLITE] Input tensor ready, length=${flatInput.length}');

    final inputShape = _interpreter!.getInputTensor(0).shape;
    debugPrint('[TFLITE] Expected input shape: $inputShape');
    final Object input = inputShape.length > 1
        ? flatInput.reshape<double>(inputShape)
        : flatInput;

    const detLen = 1 * 116 * 8400;
    const maskLen = 1 * 32 * 160 * 160;
    final output0 = Float32List(detLen);
    final output1 = Float32List(maskLen);

    _interpreter!.runForMultipleInputs(
      [input],
      {0: output0.buffer, 1: output1.buffer},
    );
    debugPrint('[TFLITE] Inference done, out0=${output0.length}, out1=${output1.length}');

    double maxCls = -1e9, minCls = 1e9;
    for (int i = 0; i < 8400; i++) {
      final v = output0[23 * 8400 + i];
      if (v > maxCls) maxCls = v;
      if (v < minCls) minCls = v;
    }
    debugPrint('[TFLITE] Class-19 (cow) across all anchors: min=$minCls max=$maxCls');

    return (output0, output1);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }

  static Future<ui.Image> _resizeImage(
    ui.Image source,
    int tw,
    int th,
  ) async {
    final srcW = source.width.toDouble();
    final srcH = source.height.toDouble();
    final scale = math.min(tw / srcW, th / srcH);
    final dstW = (srcW * scale).round();
    final dstH = (srcH * scale).round();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..filterQuality = ui.FilterQuality.low;
    canvas.drawImageRect(
      source,
      ui.Rect.fromLTWH(0, 0, srcW, srcH),
      ui.Rect.fromLTWH(
        ((tw - dstW) / 2).toDouble(),
        ((th - dstH) / 2).toDouble(),
        dstW.toDouble(),
        dstH.toDouble(),
      ),
      paint,
    );
    final picture = recorder.endRecording();
    return await picture.toImage(tw, th);
  }

  static Future<Float32List> _imageToInput(ui.Image image) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final pixels = byteData!.buffer.asUint8List();
    final input = Float32List(640 * 640 * 3);

    for (int i = 0; i < 640 * 640; i++) {
      final o = i * 4;
      input[i * 3] = pixels[o] / 255.0;
      input[i * 3 + 1] = pixels[o + 1] / 255.0;
      input[i * 3 + 2] = pixels[o + 2] / 255.0;
    }

    return input;
  }
}
