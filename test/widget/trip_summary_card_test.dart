import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jastip_admin/core/theme/app_theme.dart';
import 'package:jastip_admin/features/dashboard/presentation/widgets/trip_summary_card.dart';
import 'package:jastip_admin/shared/models/trip_model.dart';

void main() async {
  await initializeDateFormatting('id_ID');

  testWidgets('TripSummaryCard lays out its select button with app theme', (
    WidgetTester tester,
  ) async {
    final trip = TripModel(
      id: 'trip-1',
      tripName: 'Trip Jepang',
      destination: 'Tokyo',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 7),
      status: 'completed',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: TripSummaryCard(
            trip: trip,
            onSelect: () {},
            onEdit: () {},
            onStatusChange: (_) {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Jadikan Trip Aktif'), findsOneWidget);
  });
}
