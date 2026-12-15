import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/features/orders/presentation/quick_order_screen.dart';
import 'package:jastip_admin/features/trips/presentation/trip_controller.dart';
import 'package:jastip_admin/shared/models/trip_model.dart';

void main() {
  testWidgets('QuickOrderScreen renders order form fields and risk level chips',
      (WidgetTester tester) async {
    await initializeDateFormatting('id_ID');
    final testTrip = TripModel(
      id: 'trip-test-1',
      tripName: 'Trip Jepang November 2026',
      destination: 'Tokyo, Jepang',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 7),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTripsProvider.overrideWith((ref) async => [
                testTrip,
                TripModel(
                  id: 'trip-test-2',
                  tripName: 'Trip Malaysia Desember 2026',
                  destination: 'Kuala Lumpur, Malaysia',
                  startDate: DateTime(2026, 12, 1),
                  endDate: DateTime(2026, 12, 7),
                ),
              ]),
          selectedTripProvider.overrideWith((ref) => _TestSelectedTripNotifier(
                ref.watch(tripRepositoryProvider),
                testTrip,
              )),
        ],
        child: const MaterialApp(
          home: QuickOrderScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Verify presence of title
    expect(find.text('Quick Order Entry'), findsOneWidget);

    // Verify sections
    expect(find.text('Data Pemesan (Customer)'), findsOneWidget);
    expect(find.text('Foto / Screenshot Bukti'), findsOneWidget);
    expect(find.text('Rincian Barang Titipan'), findsOneWidget);
    expect(find.text('Harga Barang (Rp)'), findsOneWidget);
    expect(find.text('Berat Barang (kg)'), findsOneWidget);
    expect(find.text('Kategori Barang'), findsOneWidget);
    expect(find.text('Jastip / Fee (Rp)'), findsNothing);
    expect(find.text('Ganti Trip'), findsOneWidget);
    await tester.tap(find.text('Ganti Trip'));
    await tester.pumpAndSettle();
    expect(find.text('Trip Malaysia Desember 2026'), findsOneWidget);

    // Verify Risk Level chips
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Fragile'), findsOneWidget);
    expect(find.text('High Risk'), findsOneWidget);
    expect(find.text('Hard to Find'), findsOneWidget);

    // Verify save button
    expect(find.text('Simpan Pesanan (Quick Save)'), findsOneWidget);
  });
}

class _TestSelectedTripNotifier extends SelectedTripNotifier {
  _TestSelectedTripNotifier(super.repository, TripModel trip) {
    state = AsyncValue.data(trip);
  }
}
