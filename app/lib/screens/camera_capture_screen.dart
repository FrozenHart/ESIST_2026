import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/theme.dart';
import '../models/analysis_result.dart';
import '../services/tflite_service.dart';
import '../services/detector_utils.dart';
import '../services/image_processing.dart' as proc;

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});
  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isAnalyzing = false;

  Future<void> _analyzeImage(String imagePath, String animalId) async {
    setState(() => _isAnalyzing = true);
    try {
      final file = File(imagePath);
      final bytes = await file.readAsBytes();
      debugPrint('[CAMERA] Loaded image: ${bytes.length} bytes');

      // 1. TFLite inference on original image (portrait or landscape, model handles any)
      debugPrint('[CAMERA] Starting TFLite inference...');
      final tflite = TfliteService();
      await tflite.loadModel();
      final (rawOut0, rawOut1) = await tflite.runInference(bytes);
      tflite.dispose();
      debugPrint('[CAMERA] TFLite inference done');

      // Decode image dimensions and RGBA for mask + heuristics
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      var imgW = frame.image.width;
      var imgH = frame.image.height;
      var rgba = await _imageToRgba(frame.image);
      debugPrint('[CAMERA] Image dims: ${imgW}x$imgH, rgba=${rgba.length}');

      // 2. YOLOv8 decode + mask reconstruction
      debugPrint('[CAMERA] Running YOLOv8 decode...');
      final procResult = YOLOv8SegDecoder.process(rawOut0, rawOut1, imgW, imgH);
      final detections = procResult.$1;
      var maskBytes = procResult.$2;
      debugPrint('[CAMERA] YOLO detections: ${detections.length}, mask: ${maskBytes != null}');

      if (maskBytes == null) {
        debugPrint('[CAMERA] No mask → no cow detected');
        if (!mounted) return;
        setState(() => _isAnalyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nenhuma vaca detetada na imagem'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.of(context).pushNamed('/review', arguments: {
          'animalId': animalId,
          'imageData': imagePath,
          'analysisResult': AnalysisResult(
            points: [],
            measurements: const Measurements(a1Cm: 0, a2Cm: 0, b1Cm: 0),
            imageSize: [imgW, imgH],
            error: 'Nenhuma vaca detetada na imagem',
          ),
        });
        return;
      }

      // 3. Rotate portrait images to landscape before heuristics
      final origW = imgW;
      final origH = imgH;
      if (imgH > imgW) {
        debugPrint('[CAMERA] Rotating 90° to landscape for heuristics...');
        rgba = _rotateRgba90(rgba, imgW, imgH);
        maskBytes = _rotateMask90(maskBytes, imgW, imgH);
        final temp = imgW;
        imgW = imgH;
        imgH = temp;
        debugPrint('[CAMERA] Rotated dims: ${imgW}x$imgH');
      }

      // 4. Reference point detection (green ruler first, fallback laser)
      debugPrint('[CAMERA] Detecting green ruler points...');
      var refs = proc.detectGreenRulerPoints(rgba, imgW, imgH);
      bool isRuler = refs.length >= 2;
      debugPrint('[CAMERA] Green ruler points found: ${refs.length}');
      if (refs.length < 2) {
        refs = proc.detectLaserPoints(rgba, imgW, imgH);
        isRuler = false;
        debugPrint('[CAMERA] Laser points found: ${refs.length}');
      }

      // 5. Heuristic anatomical points
      debugPrint('[CAMERA] Detecting anatomical points...');
      final anat = proc.detectAnatomicalPoints(maskBytes, imgW, imgH);
      debugPrint('[CAMERA] Anatomical keys found: ${anat.keys}');

      // 6. Convert landscape points back to portrait for all distance calculations
      //    90° CW rotation: portrait (px,py) → landscape (origH-1-py, px)
      //    Reverse: landscape (lx,ly) → portrait (ly, origH-1-lx)
      (double, double) toPortrait(double lx, double ly) {
        if (origW == imgW && origH == imgH) return (lx, ly); // already landscape
        return (ly, (origH - 1) - lx);
      }

      final refsP = refs.map((r) => toPortrait(r.$1, r.$2)).toList();
      final anatP = anat.map((key, value) => MapEntry(key, toPortrait(value.$1, value.$2)));

      // 7. Measurements (in portrait coordinate space)
      final measurements = refs.length >= 2
          ? proc.calculateMeasurements(refsP, anatP, isRuler)
          : const Measurements(a1Cm: 0, a2Cm: 0, b1Cm: 0);
      debugPrint('[CAMERA] Measurements: a1=${measurements.a1Cm}, a2=${measurements.a2Cm}, b1=${measurements.b1Cm}');

      // 8. Build point list in portrait coordinate space
      final points = <AnalyzedPoint>[];
      for (int i = 0; i < refsP.length && i < 2; i++) {
        final (px, py) = refsP[i];
        points.add(AnalyzedPoint(
          id: i == 0 ? 'ref1' : 'ref2',
          x: px / origW * 100,
          y: py / origH * 100,
        ));
      }
      for (final key in ['cernelha', 'chao_frente', 'anca', 'chao_tras', 'b1_inicio', 'b1_fim']) {
        final pt = anatP[key];
        if (pt != null) {
          final (px, py) = pt;
          points.add(AnalyzedPoint(
            id: key,
            x: px / origW * 100,
            y: py / origH * 100,
          ));
        }
      }
      debugPrint('[CAMERA] Total points built: ${points.length}');

      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      Navigator.of(context).pushNamed('/review', arguments: {
        'animalId': animalId,
        'imageData': imagePath,
        'analysisResult': AnalysisResult(
          points: points,
          measurements: measurements,
          imageSize: [origW, origH],
        ),
      });
    } catch (e, stack) {
      debugPrint('[CAMERA] ERROR: $e');
      debugPrint('[CAMERA] Stack: $stack');
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro na análise: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
      Navigator.of(context).pushNamed('/review', arguments: {
        'animalId': animalId,
        'imageData': imagePath,
        'analysisResult': AnalysisResult(
          points: [],
          measurements: const Measurements(a1Cm: 0, a2Cm: 0, b1Cm: 0),
          imageSize: [0, 0],
          error: 'Erro na análise: $e',
        ),
      });
    }
  }

  // Convert ui.Image to RGBA bytes
  static Future<Uint8List> _imageToRgba(ui.Image image) async {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return byteData!.buffer.asUint8List();
  }

  // Rotate RGBA bytes 90° clockwise (portrait → landscape)
  static Uint8List _rotateRgba90(Uint8List src, int w, int h) {
    final dst = Uint8List(w * h * 4);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final si = (y * w + x) * 4;
        final di = (x * h + (h - 1 - y)) * 4;
        dst[di] = src[si];
        dst[di + 1] = src[si + 1];
        dst[di + 2] = src[si + 2];
        dst[di + 3] = src[si + 3];
      }
    }
    return dst;
  }

  // Rotate binary mask bytes 90° clockwise (portrait → landscape)
  // Verified: pixel (x,y) in src → (h-1-y, x) in dst. No shear.
  static Uint8List _rotateMask90(Uint8List src, int w, int h) {
    final dst = Uint8List(w * h);
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        dst[x * h + (h - 1 - y)] = src[y * w + x];
      }
    }
    debugPrint('[ROTATE] mask ${w}x$h → ${h}x$w, non-zero in: ${src.where((b) => b > 0).length} out: ${dst.where((b) => b > 0).length}');
    return dst;
  }

  Future<void> _handleCapture() async {
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file != null && mounted) {
      await _analyzeImage(file.path, animalId);
    }
  }

  Future<void> _handleGallery() async {
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file != null && mounted) {
      await _analyzeImage(file.path, animalId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animalId = ModalRoute.of(context)!.settings.arguments as String;

    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              _header(isDark, animalId),
              Expanded(
                child: Container(
                  color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
                  child: Center(
                    child: Icon(Icons.camera_alt_outlined,
                        size: 80,
                        color: isDark
                            ? AppTheme.darkCardBorder
                            : AppTheme.lightCardBorder),
                  ),
                ),
              ),
              _bottomButtons(isDark),
            ],
          ),
          if (_isAnalyzing)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      'A analisar bovino...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rede neural + pontos anatómicos',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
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

  Widget _header(bool isDark, String animalId) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(bottom: BorderSide(
            color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary,
            width: 4)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.arrow_back,
                      size: 28,
                      color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                ),
              ),
              Expanded(
                child: Column(children: [
                  Text('ID do Animal',
                      style: TextStyle(
                          fontSize: 14,
                          color: isDark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary)),
                  Text(animalId,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                ]),
              ),
              const SizedBox(width: 52),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomButtons(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(top: BorderSide(
            color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder,
            width: 4)),
      ),
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            GestureDetector(
              onTap: _isAnalyzing ? null : _handleCapture,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32),
                decoration: BoxDecoration(
                  gradient: isDark
                      ? const LinearGradient(colors: [
                          AppTheme.darkPrimary,
                          AppTheme.darkPrimaryDark
                        ])
                      : null,
                  color: isDark ? null : AppTheme.lightPrimary,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: isDark
                          ? const Color(0xFFFDE047)
                          : AppTheme.lightPrimaryDark,
                      width: 4),
                  boxShadow: [
                    BoxShadow(
                        color: (isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)
                            .withValues(alpha: 0.3),
                        blurRadius: 20)
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.circle,
                        size: 48,
                        color: isDark ? const Color(0xFF09090B) : Colors.white),
                    const SizedBox(width: 16),
                    Text('Capturar Foto',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFF09090B) : Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _isAnalyzing ? null : _handleGallery,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: isDark ? AppTheme.green400 : AppTheme.green500,
                      width: 4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.image,
                        size: 36,
                        color: isDark ? AppTheme.green400 : AppTheme.green500),
                    const SizedBox(width: 16),
                    Text('Importar da Galeria',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppTheme.darkTextPrimary
                                : AppTheme.lightTextPrimary)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
