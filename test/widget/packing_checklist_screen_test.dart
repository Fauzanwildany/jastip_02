import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/features/packing/presentation/packing_checklist_screen.dart';

void main() {
  testWidgets('PackingChecklistScreen renders customer header, checklist, weight, and WA button', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: PackingChecklistScreen(
            tripId: 'b0000000-0000-0000-0000-000000000001',
            customerId: 'a0000000-0000-0000-0000-000000000001',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify presence of title and key components
    expect(find.text('Konsolidasi & Tagihan'), findsOneWidget);
    expect(find.text('Checklist Fisik Barang'), findsOneWidget);
    expect(find.text('Berat Akhir Paket Pengiriman (kg)'), findsOneWidget);
    expect(find.text('Rincian Perhitungan Tagihan'), findsOneWidget);
    expect(find.text('Kirim Tagihan WhatsApp'), findsOneWidget);
  });
}
