import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../config/constants.dart';
import '../providers/theme_provider.dart';
import '../providers/capture_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/animal_provider.dart';
import '../data/local/app_database.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeProvider = context.watch<ThemeProvider>();
    final cp = context.watch<CaptureProvider>();
    final total = cp.captures.length;
    final synced = cp.captures.where((c) => c.synced).length;
    final pending = total - synced;

    return Scaffold(
      body: Column(
        children: [
          _header(context, isDark),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                // Theme toggle
                _card(isDark, child: Row(children: [
                  Icon(isDark ? Icons.dark_mode : Icons.light_mode, size: 32, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Tema da Aplicação', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))),
                  GestureDetector(
                    onTap: () => themeProvider.toggleTheme(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(12), border: Border.all(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 2)),
                      child: Text(isDark ? 'Mudar para Claro' : 'Mudar para Escuro', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                    ),
                  ),
                ])),
                const SizedBox(height: 16),
                // App info
                _card(isDark, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Icon(Icons.info, size: 32, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary), const SizedBox(width: 12), Text('Informação da App', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))]),
                  const SizedBox(height: 16),
                  _infoRow('Versão:', appVersion, isDark),
                  _infoRow('Capturas Totais:', '$total', isDark),
                  _infoRow('Sincronizadas:', '$synced', isDark, valueColor: isDark ? AppTheme.green400 : AppTheme.green600),
                  _infoRow('Pendentes:', '$pending', isDark, valueColor: isDark ? AppTheme.darkPrimary : AppTheme.orange500),
                ])),
                const SizedBox(height: 16),
                // Sync
                _card(isDark, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Icon(Icons.cloud_sync, size: 32, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary), const SizedBox(width: 12), Text('Sincronização', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))]),
                  const SizedBox(height: 8),
                  Text('A app sincroniza automaticamente com a cloud. Pode forçar uma sincronização agora.', style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFD4D4D8) : AppTheme.lightTextSecondary)),
                  const SizedBox(height: 16),
                  // Connection status indicator
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: !cp.lastSyncOk
                          ? AppTheme.red500.withValues(alpha: 0.1)
                          : (isDark ? AppTheme.darkInputBg : const Color(0xFFEFF6FF)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: !cp.lastSyncOk
                            ? AppTheme.red500.withValues(alpha: 0.5)
                            : (isDark ? AppTheme.darkCardBorder : const Color(0xFFBFDBFE)),
                        width: 2,
                      ),
                    ),
                    child: Row(children: [
                      Icon(
                        cp.lastSyncOk ? Icons.cloud_done : Icons.cloud_off,
                        size: 22,
                        color: cp.lastSyncOk ? AppTheme.green500 : AppTheme.red500,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          cp.lastSyncOk
                              ? (cp.lastSyncAt > 0
                                  ? 'Cloud acessível (última sincronização OK)'
                                  : 'Cloud acessível')
                              : 'Cloud indisponível',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: cp.lastSyncOk
                                ? (isDark ? AppTheme.green400 : AppTheme.green600)
                                : AppTheme.red500,
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: cp.isSyncing ? null : () => _syncNow(context),
                    child: Opacity(
                      opacity: cp.isSyncing ? 0.6 : 1.0,
                      child: Container(
                        width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          cp.isSyncing
                              ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))
                              : Icon(Icons.sync, size: 28, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                          const SizedBox(width: 12),
                          Text(cp.isSyncing ? 'A sincronizar…' : 'Sincronizar agora', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                        ]),
                      ),
                    ),
                  ),
                ])),
                const SizedBox(height: 16),
                // Storage
                _card(isDark, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Armazenamento', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                  const SizedBox(height: 8),
                  Text('Todos os dados são armazenados localmente no dispositivo e sincronizados automaticamente quando houver conexão à internet.', style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFD4D4D8) : AppTheme.lightTextSecondary)),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => _clearData(context),
                    child: Container(
                      width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 24),
                      decoration: BoxDecoration(color: AppTheme.red600, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFB91C1C), width: 4)),
                      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.delete, size: 28, color: Colors.white),
                        SizedBox(width: 16),
                        Text('Apagar Todos os Dados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      ]),
                    ),
                  ),
                ])),
                const SizedBox(height: 16),
                // Instructions
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkPrimary.withValues(alpha: 0.1) : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 2),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Instruções de Uso', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
                    const SizedBox(height: 12),
                    ...[
                      '• Mantenha uma distância de 2.5m a 5.0m do animal',
                      '• Alinhe os pontos laser no corpo do bovino',
                      '• Ajuste os landmarks após a captura',
                      '• A sincronização com a cloud é automática',
                    ].map((t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFFD4D4D8) : const Color(0xFF374151))))),
                  ]),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext ctx, bool isDark) {
    return Container(
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4))),
      child: SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        GestureDetector(onTap: () => Navigator.of(ctx).pop(), child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)), child: Icon(Icons.arrow_back, size: 24, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary))),
        const SizedBox(width: 12),
        Text('Definições', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
      ]))),
    );
  }

  Widget _card(bool isDark, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2)),
      child: child,
    );
  }

  Widget _infoRow(String label, String value, bool isDark, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(fontSize: 16, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: valueColor ?? (isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary))),
      ]),
    );
  }

  Future<void> _syncNow(BuildContext ctx) async {
    final result = await ctx.read<CaptureProvider>().syncAll();
    if (!ctx.mounted) return;
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(result.ok
          ? 'Sincronização concluída (${result.pushed} enviados, ${result.pulled} recebidos).'
          : 'Falha na sincronização. Tente novamente.'),
      behavior: SnackBarBehavior.floating,
    ));
  }

  void _clearData(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (c) => AlertDialog(
        title: const Text('Apagar Dados'),
        content: const Text('Tem certeza que deseja apagar todos os dados locais? Esta ação não pode ser desfeita.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              // Capture everything we need up front so we don't touch `ctx` across awaits.
              final db = ctx.read<AppDatabase>();
              final auth = ctx.read<AuthProvider>();
              final animals = ctx.read<AnimalProvider>();
              final captures = ctx.read<CaptureProvider>();
              final messenger = ScaffoldMessenger.of(ctx);
              final navigator = Navigator.of(ctx);
              Navigator.pop(c);
              // Wipe the local SQLite tables, end the session, and refresh caches.
              await db.clearAll();
              await auth.logout();
              await animals.load();
              await captures.load();
              messenger.showSnackBar(const SnackBar(content: Text('Dados apagados com sucesso!'), behavior: SnackBarBehavior.floating));
              navigator.pushNamedAndRemoveUntil('/auth', (_) => false);
            },
            child: const Text('Apagar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
