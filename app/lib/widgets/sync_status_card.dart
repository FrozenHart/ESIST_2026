import 'package:flutter/material.dart';
import '../config/theme.dart';

/// Shows the cloud sync state on the dashboard. Reflects the real number of
/// PENDING records, an in-progress sync, and the last successful sync time.
/// Tappable to trigger a manual sync.
class SyncStatusCard extends StatelessWidget {
  final int pendingCount;
  final bool isSyncing;
  final int lastSyncAt;
  final bool lastSyncOk;
  final String? lastSyncError;
  final VoidCallback? onTap;

  const SyncStatusCard({
    super.key,
    required this.pendingCount,
    this.isSyncing = false,
    this.lastSyncAt = 0,
    this.lastSyncOk = true,
    this.lastSyncError,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasPending = pendingCount > 0;
    final cloudFailed = !hasPending && !lastSyncOk;

    final statusColor = cloudFailed
        ? AppTheme.red500
        : hasPending
            ? (isDark ? AppTheme.darkPrimary : AppTheme.orange500)
            : (isDark ? AppTheme.green400 : AppTheme.green500);

    final String title;
    final String subtitle;
    if (isSyncing) {
      title = 'A Sincronizar…';
      subtitle = 'A contactar a cloud';
    } else if (hasPending) {
      title = 'Sincronização Pendente';
      subtitle = 'A aguardar rede ($pendingCount itens)';
    } else if (cloudFailed) {
      title = 'Cloud Indisponível';
      subtitle = '';
    } else {
      title = 'Cloud Sincronizada';
      subtitle = lastSyncAt > 0
          ? 'Última sincronização ${_formatTime(lastSyncAt)}'
          : 'Todos os dados seguros';
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkInputBg : AppTheme.lightInputBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppTheme.darkCardBorder : AppTheme.lightCardBorder,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.cloud, size: 24, color: statusColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isSyncing)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: statusColor),
              )
            else if (hasPending)
              _PulsingDot(color: statusColor),
          ],
        ),
      ),
    );
  }

  String _formatTime(int millis) {
    final t = DateTime.fromMillisecondsSinceEpoch(millis);
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => Opacity(
        opacity: 0.4 + 0.6 * _controller.value,
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
