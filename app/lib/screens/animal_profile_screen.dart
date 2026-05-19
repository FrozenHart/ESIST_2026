import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../config/theme.dart';
import '../providers/animal_provider.dart';
import '../providers/capture_provider.dart';
import '../models/landmark.dart';
import '../widgets/landmark_dot.dart';

class AnimalProfileScreen extends StatefulWidget {
  const AnimalProfileScreen({super.key});
  @override
  State<AnimalProfileScreen> createState() => _AnimalProfileScreenState();
}

class _AnimalProfileScreenState extends State<AnimalProfileScreen> {
  String _tab = 'info';

  List<Map<String, dynamic>> _mockHistory(int baseDate) {
    final data = <Map<String, dynamic>>[];
    final rng = Random(baseDate);
    double w = 400 + rng.nextDouble() * 100;
    double h = 130 + rng.nextDouble() * 20;
    for (int i = 5; i >= 0; i--) {
      final d = DateTime.fromMillisecondsSinceEpoch(baseDate).subtract(Duration(days: i * 30));
      w += rng.nextDouble() * 10 + 5;
      h += rng.nextDouble() * 2 + 0.5;
      data.add({'date': d, 'weight': w.round(), 'height': h.round()});
    }
    return data;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animalId = ModalRoute.of(context)!.settings.arguments as String;
    final animal = context.watch<AnimalProvider>().getAnimalById(animalId);
    final captures = context.watch<CaptureProvider>().getCapturesForAnimal(animalId);

    if (captures.isEmpty) {
      return Scaffold(
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.monitor_heart, size: 64, color: (isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary).withValues(alpha: 0.5)),
          const SizedBox(height: 24),
          Text('Animal Não Encontrado', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
          const SizedBox(height: 16),
          GestureDetector(onTap: () => Navigator.of(context).pushNamed('/animals'), child: Container(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)), child: Text('Voltar à Lista', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)))),
        ])),
      );
    }

    final latest = captures.first;
    final chartData = _mockHistory(latest.timestamp);

    return Scaffold(
      body: Column(
        children: [
          _header(isDark, animalId),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _tab == 'info' ? _infoTab(isDark, animal, captures, latest) : _chartsTab(isDark, chartData),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(bool isDark, String id) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4))),
      child: SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: [
          GestureDetector(onTap: () => Navigator.of(context).pop(), child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_back, size: 28, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))),
          const SizedBox(width: 16),
          Text('Perfil ID: $id', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            _tabBtn('Info', Icons.info_outline, 'info', isDark),
            const SizedBox(width: 8),
            _tabBtn('Evolução', Icons.trending_up, 'charts', isDark),
          ]),
        ),
      ]))),
    );
  }

  Widget _tabBtn(String label, IconData icon, String key, bool isDark) {
    final active = _tab == key;
    return Expanded(child: GestureDetector(
      onTap: () => setState(() => _tab = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: active ? (isDark ? AppTheme.darkPrimary : Colors.white) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: active ? [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)] : null,
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 22, color: active ? (isDark ? const Color(0xFF09090B) : AppTheme.lightPrimary) : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: active ? (isDark ? const Color(0xFF09090B) : AppTheme.lightPrimary) : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary))),
        ]),
      ),
    ));
  }

  Widget _infoTab(bool isDark, dynamic animal, List captures, dynamic latest) {
    return Column(children: [
      if (animal != null) _animalInfoCard(isDark, animal),
      const SizedBox(height: 16),
      _latestCaptureCard(isDark, latest),
      const SizedBox(height: 16),
      _historyList(isDark, captures),
    ]);
  }

  Widget _animalInfoCard(bool isDark, dynamic animal) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
      child: Column(children: [
        _infoRow('Local de Pasto', animal.location, isDark, icon: Icons.location_on),
        const SizedBox(height: 8),
        _infoRow('Objetivo', animal.purpose == 'milk' ? 'Extração de Leite' : 'Carne', isDark),
        const SizedBox(height: 8),
        _infoRow('Género', animal.gender == 'fêmea' ? 'Fêmea' : 'Macho', isDark),
        if (animal.breed.isNotEmpty) ...[
          const SizedBox(height: 8),
          Divider(color: Colors.grey.withValues(alpha: 0.3), indent: 0),
          const SizedBox(height: 8),
          _infoRow('Raça', animal.breed, isDark, icon: Icons.label),
        ],
      ]),
    );
  }

  Widget _infoRow(String label, String value, bool isDark, {IconData? icon}) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
      Row(children: [
        if (icon != null) ...[Icon(icon, size: 16, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary), const SizedBox(width: 4)],
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
      ]),
    ]);
  }

  Color _parseHex(String hex) {
    final h = hex.replaceFirst('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }

  Widget _latestCaptureCard(bool isDark, dynamic latest) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Última Captura', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
            Row(children: [Icon(Icons.calendar_today, size: 18, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary), const SizedBox(width: 4), Text(DateFormat('dd/MM/yyyy').format(DateTime.fromMillisecondsSinceEpoch(latest.timestamp)), style: TextStyle(fontSize: 13, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary))]),
          ]),
        ),
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            color: Colors.black,
            child: LayoutBuilder(builder: (_, constraints) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  latest.imageData == 'asset'
                      ? Image.asset('assets/images/vaca_anexo.jpg', fit: BoxFit.fill)
                      : Image.file(File(latest.imageData), fit: BoxFit.fill),
                  ...(latest.landmarks as List<dynamic>).map((lm) {
                    const dotSize = 12.0;
                    final left = lm.x / 100 * constraints.maxWidth - dotSize / 2;
                    final top = lm.y / 100 * constraints.maxHeight - dotSize / 2;
                    return Positioned(
                      left: left,
                      top: top,
                      child: LandmarkDot(
                        label: lm.label,
                        color: _parseHex(lm.color ?? '#ef4444'),
                        showLabel: true,
                      ),
                    );
                  }),
                ],
              );
            }),
          ),
        ),
      ]),
    );
  }

  Widget _historyList(bool isDark, List captures) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Histórico de Registos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
      const SizedBox(height: 12),
      ...captures.asMap().entries.map((e) {
        final i = e.key;
        final c = e.value;
        final d = DateTime.fromMillisecondsSinceEpoch(c.timestamp);
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(DateFormat('dd/MM/yyyy').format(d), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
              Text('${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}', style: TextStyle(fontSize: 13, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
            ]),
            if (i == 0) Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: isDark ? AppTheme.darkPrimary.withValues(alpha: 0.2) : const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkPrimary.withValues(alpha: 0.5) : const Color(0xFFBFDBFE))),
              child: Text('Mais Recente', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
            ),
          ]),
        );
      }),
    ]);
  }

  Widget _chartsTab(bool isDark, List<Map<String, dynamic>> data) {
    return Column(children: [
      _chartCard('Evolução do Peso', Icons.scale, isDark ? AppTheme.blue400 : AppTheme.blue500, isDark, data, 'weight', 'Peso (kg)', AppTheme.blue500),
      const SizedBox(height: 24),
      _chartCard('Evolução da Altura', Icons.straighten, isDark ? AppTheme.green400 : AppTheme.green500, isDark, data, 'height', 'Altura (cm)', AppTheme.green500),
    ]);
  }

  Widget _chartCard(String title, IconData icon, Color iconColor, bool isDark, List<Map<String, dynamic>> data, String key, String label, Color lineColor) {
    final spots = data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), (e.value[key] as int).toDouble())).toList();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 24, color: iconColor),
          const SizedBox(width: 12),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
        ]),
        const SizedBox(height: 24),
        SizedBox(
          height: 220,
          child: LineChart(LineChartData(
            gridData: FlGridData(show: true, drawVerticalLine: true, getDrawingHorizontalLine: (_) => FlLine(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE5E7EB), strokeWidth: 1), getDrawingVerticalLine: (_) => FlLine(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE5E7EB), strokeWidth: 1)),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (v, _) => Text(v.toInt().toString(), style: TextStyle(fontSize: 11, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)))),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i >= 0 && i < data.length) {
                  return Padding(padding: const EdgeInsets.only(top: 8), child: Text(DateFormat('MMM').format(data[i]['date']), style: TextStyle(fontSize: 11, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)));
                }
                return const Text('');
              })),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [LineChartBarData(spots: spots, isCurved: true, color: lineColor, barWidth: 4, dotData: FlDotData(show: true, getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(radius: 5, color: isDark ? AppTheme.darkSurface : Colors.white, strokeWidth: 3, strokeColor: lineColor)), belowBarData: BarAreaData(show: true, color: lineColor.withValues(alpha: 0.1)))],
          )),
        ),
      ]),
    );
  }
}
