import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:precision_livestock/widgets/sync_status_card.dart';

void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('SyncStatusCard surfaces pending records', (tester) async {
    await tester.pumpWidget(host(const SyncStatusCard(pendingCount: 3)));

    expect(find.text('Sincronização Pendente'), findsOneWidget);
    expect(find.textContaining('3 itens'), findsOneWidget);
  });

  testWidgets('SyncStatusCard shows the synced state when nothing is pending',
      (tester) async {
    await tester.pumpWidget(host(const SyncStatusCard(pendingCount: 0)));

    expect(find.text('Cloud Sincronizada'), findsOneWidget);
  });

  testWidgets('SyncStatusCard shows progress while syncing', (tester) async {
    await tester.pumpWidget(
      host(const SyncStatusCard(pendingCount: 2, isSyncing: true)),
    );

    expect(find.text('A Sincronizar…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
