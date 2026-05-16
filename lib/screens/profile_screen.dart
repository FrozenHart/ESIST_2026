import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/location.dart';
import '../providers/auth_provider.dart';
import '../services/storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<FarmLocation> _locations = [];
  final _newLocController = TextEditingController();
  final _accessCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  @override
  void dispose() {
    _newLocController.dispose();
    _accessCodeController.dispose();
    super.dispose();
  }

  void _loadLocations() {
    final user = context.read<AuthProvider>().currentUser;
    if (user != null) {
      setState(() => _locations = context.read<StorageService>().getUserLocations(user));
    }
  }

  void _addLocation() async {
    final name = _newLocController.text.trim();
    if (name.isEmpty) return;
    final user = context.read<AuthProvider>().currentUser!;
    final storage = context.read<StorageService>();
    final code = Random().nextInt(1000000).toRadixString(36).toUpperCase().padLeft(6, '0').substring(0, 6);
    await storage.saveLocation(FarmLocation(id: 'loc-${DateTime.now().millisecondsSinceEpoch}', name: name, criadorId: user.id, accessCode: code));
    _newLocController.clear();
    _loadLocations();
  }

  void _deleteLocation(String id) async {
    await context.read<StorageService>().deleteLocation(id);
    _loadLocations();
  }

  void _renameLocation(FarmLocation loc) async {
    final controller = TextEditingController(text: loc.name);
    final storage = context.read<StorageService>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Renomear Local'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Guardar')),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      await storage.saveLocation(loc.copyWith(name: result.trim()));
      _loadLocations();
    }
  }

  void _addAccess() async {
    final code = _accessCodeController.text.trim().toUpperCase();
    if (code.isEmpty) return;
    final user = context.read<AuthProvider>().currentUser!;
    final storage = context.read<StorageService>();
    final allLocs = storage.getLocations();
    final loc = allLocs.where((l) => l.accessCode == code).firstOrNull;
    if (loc != null) {
      await storage.addAccess(user.id, loc.id);
      _accessCodeController.clear();
      _loadLocations();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Acesso adicionado com sucesso!'), behavior: SnackBarBehavior.floating));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Código inválido.'), behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();

    return Scaffold(
      body: Column(
        children: [
          _header(isDark),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // User info
                _card(isDark, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('SESSÃO INICIADA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                  const SizedBox(height: 4),
                  Text(user.email, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: isDark ? AppTheme.darkPrimary.withValues(alpha: 0.2) : const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkPrimary.withValues(alpha: 0.5) : const Color(0xFFBFDBFE))),
                    child: Text('Perfil: ${user.role == 'criador' ? 'Criador' : 'Técnico'}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                  ),
                ])),
                const SizedBox(height: 24),
                // Locations
                Row(children: [
                  Icon(Icons.location_on, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                  const SizedBox(width: 8),
                  Text('Locais de Exploração', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
                ]),
                const SizedBox(height: 12),
                if (_locations.isEmpty)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Center(child: Text('Nenhum local disponível.', style: TextStyle(color: isDark ? const Color(0xFF71717A) : const Color(0xFF9CA3AF))))),
                ..._locations.map((loc) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(loc.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
                      if (user.role == 'criador') Text('Cód: ${loc.accessCode}', style: TextStyle(fontSize: 13, fontFamily: 'monospace', color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                    ])),
                    if (user.role == 'criador') ...[
                      GestureDetector(onTap: () => _renameLocation(loc), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(8)), child: Icon(Icons.edit, size: 20, color: isDark ? const Color(0xFFD4D4D8) : AppTheme.lightTextSecondary))),
                      const SizedBox(width: 8),
                      GestureDetector(onTap: () => _deleteLocation(loc.id), child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: AppTheme.red500.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete, size: 20, color: AppTheme.red500))),
                    ],
                  ]),
                )),
                const SizedBox(height: 8),
                user.role == 'criador' ? _addLocCard(isDark) : _accessCodeCard(isDark),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(bool isDark) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4))),
      child: SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        GestureDetector(onTap: () => Navigator.of(context).pop(), child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_back, size: 24, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))),
        const SizedBox(width: 12),
        Expanded(child: Text('Meu Perfil', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary))),
        GestureDetector(
          onTap: () { context.read<AuthProvider>().logout(); Navigator.of(context).pushNamedAndRemoveUntil('/auth', (_) => false); },
          child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppTheme.red500.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.logout, size: 24, color: AppTheme.red500)),
        ),
      ]))),
    );
  }

  Widget _card(bool isDark, {required Widget child}) => Container(width: double.infinity, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)), child: child);

  Widget _addLocCard(bool isDark) {
    return _card(isDark, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Adicionar Novo Local', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: TextField(
          controller: _newLocController,
          style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
          decoration: InputDecoration(hintText: 'Nome do local', filled: true, fillColor: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2))),
        )),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _addLocation,
          child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkPrimaryDark : AppTheme.lightPrimary, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.add, size: 24, color: isDark ? const Color(0xFF09090B) : Colors.white)),
        ),
      ]),
    ]));
  }

  Widget _accessCodeCard(bool isDark) {
    return _card(isDark, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Adicionar Acesso por Código', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: TextField(
          controller: _accessCodeController,
          textCapitalization: TextCapitalization.characters,
          style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary),
          decoration: InputDecoration(hintText: 'EX: X7B9K2', filled: true, fillColor: isDark ? AppTheme.darkInputBg : AppTheme.lightSurface, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2))),
        )),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: _addAccess,
          child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkPrimaryDark : AppTheme.lightPrimary, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.vpn_key, size: 24, color: isDark ? const Color(0xFF09090B) : Colors.white)),
        ),
      ]),
    ]));
  }
}
