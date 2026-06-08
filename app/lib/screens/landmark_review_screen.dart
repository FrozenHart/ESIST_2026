import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/landmark.dart';
import '../models/analysis_result.dart';
import '../models/capture.dart';
import '../models/sync_status.dart';
import '../providers/capture_provider.dart';
import '../widgets/landmark_dot.dart';

const _pointLabels = {
  'ref1': 'Ref. 1',
  'ref2': 'Ref. 2',
  'cernelha': 'Cernelha',
  'chao_frente': 'Pata Dianteira',
  'anca': 'Garupa',
  'chao_tras': 'Pata Traseira',
  'b1_inicio': 'Ombro',
  'b1_fim': 'Ílio/Anca',
};

final _hardcodedLandmarks = [
  LandmarkPoint(id: 'ref1', x: 20, y: 30, label: 'Ref. 1', color: '#22c55e'),
  LandmarkPoint(id: 'ref2', x: 80, y: 30, label: 'Ref. 2', color: '#22c55e'),
  LandmarkPoint(id: 'cernelha', x: 65, y: 35, label: 'Cernelha', color: '#f59e0b'),
  LandmarkPoint(id: 'anca', x: 30, y: 35, label: 'Garupa', color: '#10b981'),
  LandmarkPoint(id: 'chao_frente', x: 70, y: 85, label: 'Pata Dianteira', color: '#3b82f6'),
  LandmarkPoint(id: 'chao_tras', x: 25, y: 85, label: 'Pata Traseira', color: '#8b5cf6'),
  LandmarkPoint(id: 'b1_inicio', x: 55, y: 50, label: 'Ombro', color: '#ef4444'),
  LandmarkPoint(id: 'b1_fim', x: 40, y: 40, label: 'Ílio/Anca', color: '#06b6d4'),
];

Color _parseHex(String hex) {
  final h = hex.replaceFirst('#', '');
  return Color(int.parse('FF$h', radix: 16));
}

class LandmarkReviewScreen extends StatefulWidget {
  const LandmarkReviewScreen({super.key});
  @override
  State<LandmarkReviewScreen> createState() => _LandmarkReviewScreenState();
}

class _LandmarkReviewScreenState extends State<LandmarkReviewScreen> {
  late List<LandmarkPoint> _landmarks;
  bool _initialized = false;

  int? _editingPointIndex; // Which point is currently being dragged/edited
  int? _popupPointIndex;   // Which point has the popup open
  LandmarkPoint? _backupPoint; // Backup of the point before editing started
  bool _isDragging = false; // True when dragging a dot (disables InteractiveViewer pan)
  double? _a1Cm;
  double? _a2Cm;
  double? _b1Cm;
  
  final TransformationController _transformController = TransformationController();
  final _imageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final analysisResult = args['analysisResult'] as AnalysisResult?;

    if (analysisResult != null && analysisResult.error == null) {
      final colorPalette = [
        '#f59e0b', '#10b981', '#3b82f6',
        '#8b5cf6', '#ef4444', '#06b6d4',
      ];
      _landmarks = analysisResult.points.asMap().entries.map((e) {
        final pt = e.value;
        final label = _pointLabels[pt.id] ?? pt.id;
        final color = colorPalette[e.key % colorPalette.length];
        return LandmarkPoint(
          id: pt.id,
          x: pt.x,
          y: pt.y,
          label: label,
          color: color,
        );
      }).toList();
      _a1Cm = analysisResult.measurements.a1Cm;
      _a2Cm = analysisResult.measurements.a2Cm;
      _b1Cm = analysisResult.measurements.b1Cm;
    } else {
      _landmarks = _hardcodedLandmarks.map((l) => l.copyWith(x: l.x, y: l.y)).toList();
    }
  }

  void _handleSave() {
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final animalId = args['animalId'] as String;
    final imageData = args['imageData'] as String;

    // Debug: final state before save
    final buf = StringBuffer('[REVIEW] SAVE:');
    for (final lm in _landmarks) {
      buf.write(' ${lm.id}=(${lm.x.toStringAsFixed(1)}, ${lm.y.toStringAsFixed(1)})');
    }
    debugPrint(buf.toString());
    debugPrint('[REVIEW] SAVE: a1=${_a1Cm?.toStringAsFixed(1)} a2=${_a2Cm?.toStringAsFixed(1)} b1=${_b1Cm?.toStringAsFixed(1)}');

    final capture = Capture(
      id: 'capture-${DateTime.now().millisecondsSinceEpoch}',
      animalId: animalId,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      imageData: imageData,
      landmarks: _landmarks.map((l) => LandmarkPoint(
        id: l.id, x: l.x, y: l.y, label: l.label, color: l.color,
      )).toList(),
      syncStatus: SyncStatus.pending,
      a1Cm: _a1Cm,
      a2Cm: _a2Cm,
      b1Cm: _b1Cm,
    );
    context.read<CaptureProvider>().saveCapture(capture);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Captura guardada com sucesso!'), behavior: SnackBarBehavior.floating));
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  void _confirmEditing() {
    setState(() {
      _editingPointIndex = null;
      _backupPoint = null;
      _transformController.value = Matrix4.identity();
    });
  }

  void _recalculateMeasurements() {
    LandmarkPoint? byLabel(String label) {
      try {
        return _landmarks.firstWhere((p) => p.label == label);
      } catch (_) {
        return null;
      }
    }

    final ref1 = byLabel('Ref. 1');
    final ref2 = byLabel('Ref. 2');
    final cernelha = byLabel('Cernelha');
    final chaoFrente = byLabel('Pata Dianteira');
    final anca = byLabel('Garupa');
    final chaoTras = byLabel('Pata Traseira');
    final b1Inicio = byLabel('Ombro');
    final b1Fim = byLabel('Ílio/Anca');

    if (ref1 == null || ref2 == null) return;

    final refPx = _dist(ref1, ref2);
    if (refPx <= 0) return;

    const refCm = 100.0;
    final pixelsPerCm = refPx / refCm;

    setState(() {
      if (cernelha != null && chaoFrente != null) {
        _a1Cm = _dist(cernelha, chaoFrente) / pixelsPerCm;
      }
      if (anca != null && chaoTras != null) {
        _a2Cm = _dist(anca, chaoTras) / pixelsPerCm;
      }
      if (b1Inicio != null && b1Fim != null) {
        _b1Cm = _dist(b1Inicio, b1Fim) / pixelsPerCm;
      }
    });

    // Debug: dump all current point positions + recalculated measurements
    final buf = StringBuffer('[REVIEW] points:');
    for (final lm in _landmarks) {
      buf.write(' ${lm.id}=(${lm.x.toStringAsFixed(1)}, ${lm.y.toStringAsFixed(1)})');
    }
    debugPrint(buf.toString());
    debugPrint('[REVIEW] a1=${_a1Cm?.toStringAsFixed(1)} a2=${_a2Cm?.toStringAsFixed(1)} b1=${_b1Cm?.toStringAsFixed(1)}');
    debugPrint('[REVIEW] ref dist=${refPx.toStringAsFixed(1)} ppc=${pixelsPerCm.toStringAsFixed(2)}');
  }

  double _dist(LandmarkPoint a, LandmarkPoint b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  void _onTapImage(TapUpDetails details) {
    if (_editingPointIndex == null) {
      // In read-only mode, tapping the background closes any open popup
      if (_popupPointIndex != null) {
        setState(() => _popupPointIndex = null);
      }
      return;
    }

    // In editing mode, tapping the image moves the active point to the tapped location
    final box = _imageKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    // Get tap position in the image's local coordinate space
    final localPos = box.globalToLocal(details.globalPosition);
    // Account for InteractiveViewer transform
    final transform = _transformController.value;
    final invTransform = Matrix4.inverted(transform);
    final transformed = MatrixUtils.transformPoint(invTransform, localPos);

    final x = (transformed.dx / box.size.width * 100).clamp(0.0, 100.0);
    final y = (transformed.dy / box.size.height * 100).clamp(0.0, 100.0);

    final old = _landmarks[_editingPointIndex!];
    debugPrint('[REVIEW] tap-moved ${old.id}: (${old.x.toStringAsFixed(1)}, ${old.y.toStringAsFixed(1)}) → '
        '(${x.toStringAsFixed(1)}, ${y.toStringAsFixed(1)})');

    setState(() {
      _landmarks[_editingPointIndex!] = _landmarks[_editingPointIndex!].copyWith(x: x, y: y);
    });
    _recalculateMeasurements();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final args = ModalRoute.of(context)!.settings.arguments as Map;
    final animalId = args['animalId'] as String;
    final imageData = args['imageData'] as String;

    return Scaffold(
      body: Column(
        children: [
          _header(isDark, animalId),
          _infoBanner(isDark),
          Expanded(child: _imageWithLandmarks(isDark, imageData)),
          if (_editingPointIndex == null) _estimatesCard(isDark),
          _footer(isDark, animalId),
        ],
      ),
    );
  }

  Widget _header(bool isDark, String animalId) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4))),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            GestureDetector(
              onTap: () {
                if (_editingPointIndex != null) {
                  setState(() {
                    if (_backupPoint != null) {
                      _landmarks[_editingPointIndex!] = _backupPoint!;
                      _backupPoint = null;
                    }
                    _editingPointIndex = null;
                    _transformController.value = Matrix4.identity();
                  });
                } else {
                  Navigator.of(context).pop();
                }
              },
              child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_back, size: 24, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _editingPointIndex != null ? 'Ajustar Ponto' : 'Verificar Captura',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _infoBanner(bool isDark) {
    if (_editingPointIndex != null) {
      final lm = _landmarks[_editingPointIndex!];
      final color = _parseHex(lm.color ?? '#ef4444');
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        decoration: BoxDecoration(
          color: isDark ? color.withValues(alpha: 0.15) : color.withValues(alpha: 0.08),
          border: Border.symmetric(horizontal: BorderSide(color: color, width: 2)),
        ),
        child: Row(
          children: [
            Container(
              width: 14, height: 14,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'A Editar — ${lm.label ?? 'Ponto'}',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
              ),
            ),
            Text(
              'Toque ou arraste',
              style: TextStyle(fontSize: 11, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkPrimary.withValues(alpha: 0.1) : const Color(0xFFEFF6FF),
        border: Border.symmetric(horizontal: BorderSide(color: isDark ? AppTheme.darkPrimary : const Color(0xFF93C5FD), width: 2)),
      ),
      child: Text('Toque num ponto para o ajustar manualmente', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
    );
  }

  Widget _imageWithLandmarks(bool isDark, String imageData) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            key: _imageKey,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _editingPointIndex != null ? AppTheme.blue500 : (isDark ? AppTheme.darkCardBorder : const Color(0xFFD1D5DB)),
                width: _editingPointIndex != null ? 3 : 4,
              ),
              boxShadow: _editingPointIndex != null ? [BoxShadow(color: AppTheme.blue500.withValues(alpha: 0.5), blurRadius: 15)] : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: GestureDetector(
              onTapUp: _onTapImage, // ALWAYS attach this to handle tapping the image background
              child: InteractiveViewer(
                transformationController: _transformController,
                minScale: 1.0,
                maxScale: 5.0,
                panEnabled: _editingPointIndex != null && !_isDragging,
                scaleEnabled: _editingPointIndex != null && !_isDragging,
                child: LayoutBuilder(builder: (context, constraints) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      imageData == 'asset'
                          ? Image.asset('assets/images/vaca_anexo.jpg', fit: BoxFit.fill)
                          : Image.file(File(imageData), fit: BoxFit.fill),
                      ..._buildLandmarkDots(constraints),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildLandmarkDots(BoxConstraints constraints) {
    final dots = <Widget>[];
    
    // First, draw all points so the popup can be drawn above them in z-order
    for (int i = 0; i < _landmarks.length; i++) {
      final lm = _landmarks[i];
      final isActive = _editingPointIndex == i;
      final isDimmed = _editingPointIndex != null && _editingPointIndex != i;

      final dotSize = isActive ? 16.0 : 12.0;
      final padding = isActive ? 20.0 : (_editingPointIndex == null ? 10.0 : 0.0);
      final left = lm.x / 100 * constraints.maxWidth - dotSize / 2 - padding;
      final top = lm.y / 100 * constraints.maxHeight - dotSize / 2 - padding;

      final dotWidget = LandmarkDot(
        label: lm.label,
        color: _parseHex(lm.color ?? '#ef4444'),
        showLabel: true,
        isActive: isActive,
        isDimmed: isDimmed,
      );

      Widget childWidget;

      if (isActive) {
        // Active dot is draggable
        childWidget = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) {
            setState(() => _isDragging = true);
            final lm = _landmarks[i];
            debugPrint('[REVIEW] drag-start ${lm.id} at (${lm.x.toStringAsFixed(1)}, ${lm.y.toStringAsFixed(1)})');
          },
          onPanUpdate: (d) {
            setState(() {
              final dx = (d.delta.dx / constraints.maxWidth) * 100;
              final dy = (d.delta.dy / constraints.maxHeight) * 100;
              _landmarks[i] = _landmarks[i].copyWith(
                x: (_landmarks[i].x + dx).clamp(0.0, 100.0),
                y: (_landmarks[i].y + dy).clamp(0.0, 100.0),
              );
            });
            _recalculateMeasurements();
          },
          onPanEnd: (_) {
            setState(() => _isDragging = false);
            final lm = _landmarks[i];
            debugPrint('[REVIEW] drag-end ${lm.id} at (${lm.x.toStringAsFixed(1)}, ${lm.y.toStringAsFixed(1)})');
          },
          child: Padding(padding: EdgeInsets.all(padding), child: dotWidget),
        );
      } else if (_editingPointIndex == null) {
        // Read-only mode: dot is tappable to show popup
        childWidget = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() {
              // Toggle popup
              if (_popupPointIndex == i) {
                _popupPointIndex = null;
              } else {
                _popupPointIndex = i;
              }
            });
          },
          // Padding to increase tap target
          child: Padding(padding: EdgeInsets.all(padding), child: dotWidget),
        );
      } else {
        // Editing mode, but not this dot: ignore interactions
        childWidget = IgnorePointer(child: dotWidget);
      }

      dots.add(
        Positioned(
          left: left,
          top: top,
          child: childWidget,
        ),
      );
    }

    // Now draw the popup if one is open (so it's on top of everything)
    if (_popupPointIndex != null) {
      final i = _popupPointIndex!;
      final lm = _landmarks[i];
      // We calculate the exact center of the dot to position the popup relative to it
      final centerX = lm.x / 100 * constraints.maxWidth;
      final centerY = lm.y / 100 * constraints.maxHeight;

      dots.add(
        Positioned(
          left: centerX + 5, // Slightly to the right of the dot
          top: centerY - 45, // Above the dot
          child: GestureDetector(
            onTap: () {
              setState(() {
                _editingPointIndex = i;
                _backupPoint = _landmarks[i].copyWith(x: _landmarks[i].x, y: _landmarks[i].y);
                _popupPointIndex = null;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit, size: 18, color: AppTheme.blue600),
                  const SizedBox(width: 8),
                  Text('Editar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.blue600)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return dots;
  }

  Widget _estimatesCard(bool isDark) {
    final hasMeasures = _a1Cm != null || _a2Cm != null || _b1Cm != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
        child: hasMeasures
            ? Row(children: [
                if (_a1Cm != null)
                  Expanded(child: _estItem('A1 (Alt. Cernelha)', '${_a1Cm!.toStringAsFixed(1)} cm', isDark ? AppTheme.blue400 : AppTheme.blue600, isDark)),
                if (_a1Cm != null && _a2Cm != null) const SizedBox(width: 8),
                if (_a2Cm != null)
                  Expanded(child: _estItem('A2 (Alt. Garupa)', '${_a2Cm!.toStringAsFixed(1)} cm', isDark ? AppTheme.green400 : AppTheme.green600, isDark)),
                if (_a2Cm != null && _b1Cm != null) const SizedBox(width: 8),
                if (_b1Cm != null)
                  Expanded(child: _estItem('B1 (Comp. Corpo)', '${_b1Cm!.toStringAsFixed(1)} cm', isDark ? AppTheme.red500 : AppTheme.red600, isDark)),
              ])
            : Row(children: [
                Expanded(child: _estItem('Peso Est.', '— kg', isDark ? AppTheme.blue400 : AppTheme.blue600, isDark)),
                const SizedBox(width: 8),
                Expanded(child: _estItem('Altura', '— cm', isDark ? AppTheme.green400 : AppTheme.green600, isDark)),
              ]),
      ),
    );
  }

  Widget _estItem(String label, String value, Color valueColor, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: valueColor)),
      ]),
    );
  }

  Widget _footer(bool isDark, String animalId) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(top: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 4))),
      child: SafeArea(
        top: false,
        child: _editingPointIndex != null
            ? _editingFooter(isDark)
            : _normalFooter(isDark, animalId),
      ),
    );
  }

  Widget _editingFooter(bool isDark) {
    final lm = _landmarks[_editingPointIndex!];
    final color = _parseHex(lm.color ?? '#ef4444');

    return Column(children: [
      GestureDetector(
        onTap: _confirmEditing,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.7), width: 3),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.check_circle, size: 24, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              'Confirmar ${lm.label ?? 'Ponto'}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _normalFooter(bool isDark, String animalId) {
    return Column(children: [
      Row(children: [
        Expanded(child: _dangerAction('Rejeitar', Icons.close, isDark, () {
          Navigator.of(context).pushReplacementNamed('/capture', arguments: animalId);
        })),
        const SizedBox(width: 12),
        Expanded(child: _primaryAction('Guardar', Icons.save, isDark, null, _handleSave)),
      ]),
    ]);
  }

  Widget _primaryAction(String label, IconData icon, bool isDark, Color? bg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: bg == null ? (isDark ? const LinearGradient(colors: [AppTheme.darkPrimary, AppTheme.darkPrimaryDark]) : null) : null,
          color: bg ?? (isDark ? null : AppTheme.lightPrimary),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bg != null ? AppTheme.blue400 : (isDark ? const Color(0xFFFDE047) : AppTheme.lightPrimaryDark), width: 4),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 24, color: isDark && bg == null ? const Color(0xFF09090B) : Colors.white),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark && bg == null ? const Color(0xFF09090B) : Colors.white)),
        ]),
      ),
    );
  }

  Widget _dangerAction(String label, IconData icon, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: isDark ? AppTheme.red600.withValues(alpha: 0.2) : const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.red500.withValues(alpha: 0.5) : const Color(0xFFFECACA), width: 2)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 24, color: isDark ? AppTheme.red500 : AppTheme.red600),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? AppTheme.red500 : AppTheme.red600)),
        ]),
      ),
    );
  }
}
