import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../config/theme.dart';
import '../providers/animal_provider.dart';
import '../providers/capture_provider.dart';
import '../widgets/animal_card.dart';

class AnimalListScreen extends StatefulWidget {
  const AnimalListScreen({super.key});
  @override
  State<AnimalListScreen> createState() => _AnimalListScreenState();
}

class _AnimalListScreenState extends State<AnimalListScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final animals = context.watch<AnimalProvider>().animals;
    final captures = context.watch<CaptureProvider>().captures;

    // Build latest capture map
    final Map<String, int> latest = {};
    for (final c in captures) {
      if (!latest.containsKey(c.animalId) || latest[c.animalId]! < c.timestamp) {
        latest[c.animalId] = c.timestamp;
      }
    }

    // Group by location
    final Map<String, List<MapEntry<dynamic, int>>> grouped = {};
    for (final a in animals) {
      if (_search.isNotEmpty && !a.id.toLowerCase().contains(_search.toLowerCase())) continue;
      final loc = a.location.isEmpty ? 'Sem Local' : a.location;
      grouped.putIfAbsent(loc, () => []);
      grouped[loc]!.add(MapEntry(a, latest[a.id] ?? a.createdAt));
    }
    for (final g in grouped.values) {
      g.sort((a, b) => b.value.compareTo(a.value));
    }
    final locations = grouped.keys.toList()..sort();

    return Scaffold(
      body: Column(
        children: [
          _header(isDark),
          Expanded(
            child: locations.isEmpty
                ? Center(child: Text('Nenhum animal encontrado', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: locations.length,
                    itemBuilder: (_, i) {
                      final loc = locations[i];
                      final items = grouped[loc]!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (i > 0) const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2))),
                            child: Row(children: [
                              Icon(Icons.location_on, size: 24, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                              const SizedBox(width: 8),
                              Expanded(child: Text(loc, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFFD4D4D8) : const Color(0xFF374151)))),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightCardBorder, borderRadius: BorderRadius.circular(12)),
                                child: Text('${items.length}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 12),
                          ...items.map((item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AnimalCard(
                              animalId: item.key.id,
                              subtitle: 'Último registo: ${DateFormat('dd/MM/yyyy').format(DateTime.fromMillisecondsSinceEpoch(item.value))}',
                              onTap: () => Navigator.of(context).pushNamed('/animal', arguments: item.key.id),
                            ),
                          )),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _header(bool isDark) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4))),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_back, size: 28, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                ),
                const SizedBox(width: 16),
                Text('Base de Dados', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
              ]),
              const SizedBox(height: 16),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
                decoration: InputDecoration(
                  hintText: 'Procurar ID...',
                  prefixIcon: Icon(Icons.search, size: 28, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
                  filled: true,
                  fillColor: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
