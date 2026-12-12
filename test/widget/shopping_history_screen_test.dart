import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jastip_admin/core/theme/app_theme.dart';
import 'package:jastip_admin/features/orders/data/order_repository.dart';
import 'package:jastip_admin/features/orders/presentation/order_controller.dart';
import 'package:jastip_admin/features/sheet_export/data/google_sheets_gateway.dart';
import 'package:jastip_admin/features/sheet_export/data/sheet_export_repository.dart';
import 'package:jastip_admin/features/sheet_export/domain/sheet_export_mapper.dart';
import 'package:jastip_admin/features/sheet_export/presentation/sheet_export_controller.dart';
import 'package:jastip_admin/features/sheet_export/presentation/shopping_history_screen.dart';
import 'package:jastip_admin/features/trips/presentation/trip_controller.dart';
import 'package:jastip_admin/shared/models/order_model.dart';
import 'package:jastip_admin/shared/models/sheet_export_model.dart';
import 'package:jastip_admin/shared/models/trip_model.dart';
import 'package:mocktail/mocktail.dart';

class MockSheetExportRepository extends Mock implements SheetExportRepository {}

class MockOrderRepository extends Mock implements OrderRepository {}

class MockGoogleSheetsGateway extends Mock implements GoogleSheetsGateway {}

void main() async {
  await initializeDateFormatting('id_ID');

  final trip = TripModel(
    id: 'trip-1',
    tripName: 'Trip Jepang Nov 2026',
    destination: 'Tokyo',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 7),
  );

  final order1 = OrderModel(
    id: 'ord-1',
    tripId: 'trip-1',
    customerId: 'cust-1',
    customerName: 'Siti Aisyah',
    itemName: 'Tas Coach',
    basePrice: 1500000,
    serviceFee: 100000,
    itemWeightKg: 0.8,
    status: 'Bought',
    liveDate: DateTime(2026, 11, 1),
  );

  Widget buildTestApp({
    required List<OrderModel> orders,
    SheetExportModel? existingExport,
  }) {
    final exportRepo = MockSheetExportRepository();
    final orderRepo = MockOrderRepository();
    final gateway = MockGoogleSheetsGateway();

    when(() => gateway.restoreSignedInEmail())
        .thenAnswer((_) async => 'admin@gmail.com');
    when(() => orderRepo.getAllOrdersByTripPaginated('trip-1'))
        .thenAnswer((_) async => orders);
    when(() => exportRepo.getExportRecord(
          tripId: 'trip-1',
          googleEmail: 'admin@gmail.com',
        )).thenAnswer((_) async => existingExport);

    return ProviderScope(
      overrides: [
        allTripsProvider.overrideWith((ref) async => [trip]),
        orderRepositoryProvider.overrideWithValue(orderRepo),
        sheetExportRepositoryProvider.overrideWithValue(exportRepo),
        googleSheetsGatewayProvider.overrideWithValue(gateway),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ShoppingHistoryScreen(),
      ),
    );
  }

  testWidgets('disables export button when trip has no orders', (tester) async {
    await tester.pumpWidget(buildTestApp(orders: const []));
    await tester.pumpAndSettle();

    expect(find.text('Belum diekspor'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Ekspor ke Google Sheets'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('shows up-to-date label and Buka Sheets button when hash matches', (tester) async {
    final hash = SheetExportMapper.computeOrdersHash([order1]);
    await tester.pumpWidget(
      buildTestApp(
        orders: [order1],
        existingExport: SheetExportModel(
          id: 'exp-1',
          tripId: 'trip-1',
          googleEmail: 'admin@gmail.com',
          spreadsheetId: 'sheet-123',
          dataHash: hash,
          lastExportedAt: DateTime(2026, 11, 2, 14, 30),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Sudah diekspor'), findsOneWidget);
    expect(find.text('Buka Sheets'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Ekspor ke Google Sheets'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('shows outdated label when order data changed since last export', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        orders: [order1],
        existingExport: SheetExportModel(
          id: 'exp-1',
          tripId: 'trip-1',
          googleEmail: 'admin@gmail.com',
          spreadsheetId: 'sheet-123',
          dataHash: 'old-hash-before-change',
          lastExportedAt: DateTime(2026, 11, 2, 14, 30),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ada perubahan, belum diekspor'), findsOneWidget);
  });
}
