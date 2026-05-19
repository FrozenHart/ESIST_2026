import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../services/storage_service.dart';
import 'package:provider/provider.dart';

class AnimalIdentificationScreen extends StatefulWidget {
  const AnimalIdentificationScreen({super.key});

  @override
  State<AnimalIdentificationScreen> createState() => _AnimalIdentificationScreenState();
}

class _AnimalIdentificationScreenState extends State<AnimalIdentificationScreen> {
  final _manualController = TextEditingController();

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  void _processId(String id) {
    final storage = context.read<StorageService>();
    final animal = storage.getAnimalById(id);
    if (animal != null) {
      Navigator.of(context).pushNamed('/capture', arguments: id);
    } else {
      Navigator.of(context).pushNamed('/register', arguments: id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Column(
        children: [
          _header(isDark),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _manualMode(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4)),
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
                  decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.arrow_back, size: 24, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                ),
              ),
              const SizedBox(width: 12),
              Text('Identificar Bovino', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _manualMode(bool isDark) {
    return Column(
      children: [
        Align(alignment: Alignment.centerLeft, child: Text('ID do Animal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))),
        const SizedBox(height: 8),
        TextField(
          controller: _manualController,
          textCapitalization: TextCapitalization.characters,
          autofocus: true,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'BV1234',
            filled: true,
            fillColor: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface,
            contentPadding: const EdgeInsets.all(20),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: isDark ? AppTheme.green400 : AppTheme.green500, width: 4)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: isDark ? AppTheme.green400 : AppTheme.green500, width: 4)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4)),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightInputBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2),
            ),
            child: Center(child: Text('Use o teclado do dispositivo para inserir o ID', style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary))),
          ),
        ),
        const SizedBox(height: 16),
        _actionBtn('Continuar', isDark, true, _manualController.text.trim().isNotEmpty ? () => _processId(_manualController.text.trim()) : null),
      ],
    );
  }

  Widget _actionBtn(String label, bool isDark, bool primary, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1.0,
        child: Container(
          width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            gradient: isDark ? const LinearGradient(colors: [AppTheme.darkPrimary, AppTheme.darkPrimaryDark]) : null,
            color: isDark ? null : AppTheme.lightPrimary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFFFDE047) : AppTheme.lightPrimaryDark, width: 4),
          ),
          child: Center(child: Text(label, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? const Color(0xFF09090B) : Colors.white))),
        ),
      ),
    );
  }
}
