import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/capture_provider.dart';
import '../widgets/sync_status_card.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // README: sync is automatic — try to flush pending records when the app opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CaptureProvider>().syncAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cp = context.watch<CaptureProvider>();
    final today = cp.todaysCaptures;

    return Scaffold(
      body: Column(
        children: [
          _buildHeader(context, isDark, cp),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  PrimaryButton(
                    label: 'Nova Captura de Animal',
                    icon: Icons.camera_alt,
                    verticalPadding: 28,
                    iconSize: 36,
                    onPressed: () => Navigator.of(context).pushNamed('/identify'),
                  ),
                  const SizedBox(height: 16),
                  SecondaryButton(
                    label: 'Consultar Base de Dados',
                    icon: Icons.storage,
                    verticalPadding: 24,
                    onPressed: () => Navigator.of(context).pushNamed('/animals'),
                  ),
                  const SizedBox(height: 16),
                  _buildTodaysList(context, isDark, today),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext ctx, bool isDark, CaptureProvider cp) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(bottom: BorderSide(color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary, width: 4)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.camera_alt, size: 32, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Pecuária Precisão', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary))),
                  _hdrBtn(ctx, Icons.person, isDark, () => Navigator.of(ctx).pushNamed('/profile')),
                  const SizedBox(width: 8),
                  _hdrBtn(ctx, Icons.settings, isDark, () => Navigator.of(ctx).pushNamed('/settings')),
                ],
              ),
              SyncStatusCard(
                pendingCount: cp.pendingSyncCount,
                isSyncing: cp.isSyncing,
                lastSyncAt: cp.lastSyncAt,
                lastSyncOk: cp.lastSyncOk,
                lastSyncError: cp.lastSyncError,
                onTap: () => cp.syncAll(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hdrBtn(BuildContext ctx, IconData icon, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 28, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary),
      ),
    );
  }

  Widget _buildTodaysList(BuildContext ctx, bool isDark, List today) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Capturas de Hoje', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkPrimary : AppTheme.lightPrimary)),
            ),
            Expanded(
              child: today.isEmpty
                  ? Center(child: Text('Nenhuma captura registada hoje', style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: today.length,
                      itemBuilder: (_, i) {
                        final c = today[i];
                        final t = DateTime.fromMillisecondsSinceEpoch(c.timestamp);
                        return GestureDetector(
                          onTap: () => Navigator.of(ctx).pushNamed('/animal', arguments: c.animalId),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder, width: 2),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('ID: ${c.animalId}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkTextPrimary : AppTheme.lightTextPrimary)),
                                    Text('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}', style: TextStyle(fontSize: 13, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                                  ]),
                                ),
                                c.synced
                                    ? Icon(Icons.check_circle, color: isDark ? AppTheme.green400 : AppTheme.green500, size: 24)
                                    : Container(width: 24, height: 24, decoration: BoxDecoration(color: isDark ? AppTheme.darkPrimary : AppTheme.orange500, shape: BoxShape.circle)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
