import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/core/errors/app_exceptions.dart';
import 'package:jastip_admin/features/orders/data/order_repository.dart';
import 'package:jastip_admin/features/sheet_export/data/google_sheets_gateway.dart';
import 'package:jastip_admin/features/sheet_export/data/sheet_export_repository.dart';
import 'package:jastip_admin/features/sheet_export/domain/sheet_export_mapper.dart';
import 'package:jastip_admin/features/sheet_export/presentation/sheet_export_controller.dart';
import 'package:jastip_admin/shared/models/order_model.dart';
import 'package:jastip_admin/shared/models/sheet_export_model.dart';
import 'package:jastip_admin/shared/models/trip_model.dart';
import 'package:mocktail/mocktail.dart';

class MockSheetExportRepository extends Mock implements SheetExportRepository {}

class MockOrderRepository extends Mock implements OrderRepository {}

class MockGoogleSheetsGateway extends Mock implements GoogleSheetsGateway {}

void main() {
  final trip = TripModel(
    id: 'trip-1',
    tripName: 'Jepang Nov 2026',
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
    notes: '=SUM(A1:A2) catatan',
    liveDate: DateTime(2026, 11, 1),
    createdAt: DateTime(2026, 11, 1, 10, 0),
  );

  final order2 = OrderModel(
    id: 'ord-2',
    tripId: 'trip-1',
    customerId: 'cust-2',
    customerName: 'Budi',
    itemName: 'KitKat Matcha',
    basePrice: 100000,
    serviceFee: 25000,
    itemWeightKg: null,
    status: 'Pending',
    notes: null,
    liveDate: DateTime(2026, 11, 2),
    createdAt: DateTime(2026, 11, 2, 9, 0),
  );

  group('SheetExportMapper', () {
    test('produces identical hash regardless of input order', () {
      final h1 = SheetExportMapper.computeOrdersHash([order1, order2]);
      final h2 = SheetExportMapper.computeOrdersHash([order2, order1]);
      expect(h1, equals(h2));
    });

    test('hash changes when order is added, updated, or deleted', () {
      final baseHash = SheetExportMapper.computeOrdersHash([order1]);
      final addedHash = SheetExportMapper.computeOrdersHash([order1, order2]);
      final updatedHash = SheetExportMapper.computeOrdersHash([
        order1.copyWith(status: 'Packed'),
      ]);

      expect(addedHash, isNot(equals(baseHash)));
      expect(updatedHash, isNot(equals(baseHash)));
    });

    test('resolveSyncState treats null or empty hash as neverExported', () {
      final hash = SheetExportMapper.computeOrdersHash([order1]);

      expect(
        SheetExportMapper.resolveSyncState(storedHash: null, currentHash: hash),
        ExportSyncState.neverExported,
      );
      expect(
        SheetExportMapper.resolveSyncState(storedHash: '', currentHash: hash),
        ExportSyncState.neverExported,
      );
      expect(
        SheetExportMapper.resolveSyncState(storedHash: hash, currentHash: hash),
        ExportSyncState.upToDate,
      );
      expect(
        SheetExportMapper.resolveSyncState(
          storedHash: 'different-hash',
          currentHash: hash,
        ),
        ExportSyncState.outdated,
      );
    });

    test('toSheetsDateSerial converts 2026-11-01 accurately', () {
      expect(
        SheetExportMapper.toSheetsDateSerial(DateTime(2026, 11, 1)),
        46327,
      );
    });
  });

  group('GoogleApiSheetsGateway.buildOverwriteBatchUpdateRequest', () {
    test('builds single batchUpdate with date format, text as stringValue, numbers as numberValue, and rowCount', () {
      final batch = GoogleApiSheetsGateway.buildOverwriteBatchUpdateRequest(
        sheetId: 0,
        sheetTitle: 'Pesanan',
        createSheetIfMissing: false,
        orders: [order1, order2],
      );

      expect(batch.requests, hasLength(2));

      final resize = batch.requests![0].updateSheetProperties!;
      expect(resize.properties!.gridProperties!.rowCount, 3);
      expect(resize.properties!.gridProperties!.columnCount, 9);

      final updateCells = batch.requests![1].updateCells!;
      final rows = updateCells.rows!;
      expect(rows, hasLength(3));

      // Header row
      expect(rows[0].values![0].userEnteredValue!.stringValue, 'Tanggal');
      expect(rows[0].values![3].userEnteredValue!.stringValue, 'Harga Barang');
      expect(rows[0].values![4].userEnteredValue!.stringValue, 'Biaya Jasa');
      expect(rows[0].values![5].userEnteredValue!.stringValue, 'Total');

      // Data row 1
      final row1 = rows[1].values!;
      expect(row1[0].userEnteredValue!.numberValue, 46327.0);
      expect(row1[0].userEnteredFormat!.numberFormat!.type, 'DATE');
      expect(row1[0].userEnteredFormat!.numberFormat!.pattern, 'yyyy-mm-dd');
      expect(row1[1].userEnteredValue!.stringValue, 'Siti Aisyah');
      expect(row1[2].userEnteredValue!.stringValue, 'Tas Coach');
      expect(row1[3].userEnteredValue!.numberValue, 1500000.0);
      expect(row1[4].userEnteredValue!.numberValue, 100000.0);
      expect(row1[5].userEnteredValue!.numberValue, 1600000.0);
      expect(row1[6].userEnteredValue!.numberValue, 0.8);
      expect(row1[7].userEnteredValue!.stringValue, 'Bought');
      // Text starting with '=' must stay stringValue (not formulaValue)
      expect(row1[8].userEnteredValue!.stringValue, '=SUM(A1:A2) catatan');
      expect(row1[8].userEnteredValue!.formulaValue, isNull);
    });
  });

  group('SheetExportController', () {
    late MockSheetExportRepository exportRepo;
    late MockOrderRepository orderRepo;
    late MockGoogleSheetsGateway gateway;
    late SheetExportController controller;

    setUpAll(() {
      registerFallbackValue(<OrderModel>[]);
    });

    setUp(() {
      exportRepo = MockSheetExportRepository();
      orderRepo = MockOrderRepository();
      gateway = MockGoogleSheetsGateway();
      controller = SheetExportController(
        exportRepository: exportRepo,
        orderRepository: orderRepo,
        gateway: gateway,
      );
    });

    test('first export saves spreadsheet_id BEFORE writing data and sets upToDate on success', () async {
      final callOrder = <String>[];
      final expectedHash = SheetExportMapper.computeOrdersHash([order1]);

      when(() => gateway.restoreSignedInEmail())
          .thenAnswer((_) async => 'admin@gmail.com');
      when(() => orderRepo.getAllOrdersByTripPaginated('trip-1'))
          .thenAnswer((_) async => [order1]);
      when(() => exportRepo.getExportRecord(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
          )).thenAnswer((_) async => null);
      when(() => gateway.createSpreadsheet(
            title: 'Jastip - Jepang Nov 2026',
            sheetTitle: 'Pesanan',
          )).thenAnswer((_) async {
        callOrder.add('createSpreadsheet');
        return 'sheet-123';
      });
      when(() => exportRepo.saveSpreadsheetId(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
          )).thenAnswer((_) async {
        callOrder.add('saveSpreadsheetId');
        return const SheetExportModel(
          id: 'exp-1',
          tripId: 'trip-1',
          googleEmail: 'admin@gmail.com',
          spreadsheetId: 'sheet-123',
        );
      });
      when(() => gateway.overwriteOrdersSheet(
            spreadsheetId: 'sheet-123',
            sheetTitle: 'Pesanan',
            orders: [order1],
          )).thenAnswer((_) async {
        callOrder.add('overwriteOrdersSheet');
      });
      when(() => exportRepo.markExportSuccess(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
            dataHash: expectedHash,
            exportedAt: any(named: 'exportedAt'),
          )).thenAnswer((invocation) async {
        callOrder.add('markExportSuccess');
        return SheetExportModel(
          id: 'exp-1',
          tripId: 'trip-1',
          googleEmail: 'admin@gmail.com',
          spreadsheetId: 'sheet-123',
          dataHash: expectedHash,
          lastExportedAt: invocation.namedArguments[#exportedAt] as DateTime,
        );
      });

      await controller.exportTripOrders(trip: trip);

      expect(callOrder, [
        'createSpreadsheet',
        'saveSpreadsheetId',
        'overwriteOrdersSheet',
        'markExportSuccess',
      ]);
      expect(controller.state.syncState, ExportSyncState.upToDate);
      expect(controller.state.exportRecord?.spreadsheetId, 'sheet-123');
      expect(controller.state.errorMessage, isNull);
    });

    test('if write fails after creating spreadsheet, spreadsheet_id is kept and status stays neverExported', () async {
      when(() => gateway.restoreSignedInEmail())
          .thenAnswer((_) async => 'admin@gmail.com');
      when(() => orderRepo.getAllOrdersByTripPaginated('trip-1'))
          .thenAnswer((_) async => [order1]);
      when(() => exportRepo.getExportRecord(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
          )).thenAnswer((_) async => null);
      when(() => gateway.createSpreadsheet(
            title: 'Jastip - Jepang Nov 2026',
            sheetTitle: 'Pesanan',
          )).thenAnswer((_) async => 'sheet-123');
      when(() => exportRepo.saveSpreadsheetId(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
          )).thenAnswer((_) async => const SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
          ));
      when(() => gateway.overwriteOrdersSheet(
            spreadsheetId: 'sheet-123',
            sheetTitle: 'Pesanan',
            orders: [order1],
          )).thenThrow(const NetworkException('Timeout'));

      await controller.exportTripOrders(trip: trip);

      expect(controller.state.exportRecord?.spreadsheetId, 'sheet-123');
      expect(controller.state.exportRecord?.dataHash, isNull);
      expect(controller.state.syncState, ExportSyncState.neverExported);
      expect(controller.state.errorMessage, contains('Timeout'));
      verifyNever(() => exportRepo.markExportSuccess(
            tripId: any(named: 'tripId'),
            googleEmail: any(named: 'googleEmail'),
            spreadsheetId: any(named: 'spreadsheetId'),
            dataHash: any(named: 'dataHash'),
            exportedAt: any(named: 'exportedAt'),
          ));
    });

    test('re-export reuses existing spreadsheet when accessible', () async {
      final updatedOrders = [order1, order2];
      final newHash = SheetExportMapper.computeOrdersHash(updatedOrders);

      when(() => gateway.restoreSignedInEmail())
          .thenAnswer((_) async => 'admin@gmail.com');
      when(() => orderRepo.getAllOrdersByTripPaginated('trip-1'))
          .thenAnswer((_) async => updatedOrders);
      when(() => exportRepo.getExportRecord(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
          )).thenAnswer((_) async => const SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
            dataHash: 'old-hash',
          ));
      when(() => gateway.isSpreadsheetAccessible('sheet-123'))
          .thenAnswer((_) async => true);
      when(() => gateway.overwriteOrdersSheet(
            spreadsheetId: 'sheet-123',
            sheetTitle: 'Pesanan',
            orders: updatedOrders,
          )).thenAnswer((_) async {});
      when(() => exportRepo.markExportSuccess(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
            dataHash: newHash,
            exportedAt: any(named: 'exportedAt'),
          )).thenAnswer((_) async => SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
            dataHash: newHash,
            lastExportedAt: DateTime.now(),
          ));

      await controller.exportTripOrders(trip: trip);

      verifyNever(() => gateway.createSpreadsheet(
            title: any(named: 'title'),
            sheetTitle: any(named: 'sheetTitle'),
          ));
      expect(controller.state.syncState, ExportSyncState.upToDate);
    });

    test('creates new spreadsheet ONLY when old file is deleted or trashed', () async {
      final hash = SheetExportMapper.computeOrdersHash([order1]);

      when(() => gateway.restoreSignedInEmail())
          .thenAnswer((_) async => 'admin@gmail.com');
      when(() => orderRepo.getAllOrdersByTripPaginated('trip-1'))
          .thenAnswer((_) async => [order1]);
      when(() => exportRepo.getExportRecord(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
          )).thenAnswer((_) async => const SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'deleted-sheet',
            dataHash: 'old-hash',
          ));
      when(() => gateway.isSpreadsheetAccessible('deleted-sheet'))
          .thenAnswer((_) async => false);
      when(() => gateway.createSpreadsheet(
            title: 'Jastip - Jepang Nov 2026',
            sheetTitle: 'Pesanan',
          )).thenAnswer((_) async => 'new-sheet-456');
      when(() => exportRepo.saveSpreadsheetId(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'new-sheet-456',
          )).thenAnswer((_) async => const SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'new-sheet-456',
          ));
      when(() => gateway.overwriteOrdersSheet(
            spreadsheetId: 'new-sheet-456',
            sheetTitle: 'Pesanan',
            orders: [order1],
          )).thenAnswer((_) async {});
      when(() => exportRepo.markExportSuccess(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'new-sheet-456',
            dataHash: hash,
            exportedAt: any(named: 'exportedAt'),
          )).thenAnswer((_) async => SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'new-sheet-456',
            dataHash: hash,
            lastExportedAt: DateTime.now(),
          ));

      await controller.exportTripOrders(trip: trip);

      expect(controller.state.exportRecord?.spreadsheetId, 'new-sheet-456');
      expect(controller.state.syncState, ExportSyncState.upToDate);
    });

    test('does NOT create new spreadsheet on network or permission error', () async {
      when(() => gateway.restoreSignedInEmail())
          .thenAnswer((_) async => 'admin@gmail.com');
      when(() => orderRepo.getAllOrdersByTripPaginated('trip-1'))
          .thenAnswer((_) async => [order1]);
      when(() => exportRepo.getExportRecord(
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
          )).thenAnswer((_) async => const SheetExportModel(
            id: 'exp-1',
            tripId: 'trip-1',
            googleEmail: 'admin@gmail.com',
            spreadsheetId: 'sheet-123',
            dataHash: 'old-hash',
          ));
      when(() => gateway.isSpreadsheetAccessible('sheet-123'))
          .thenThrow(const NetworkException('Tidak ada koneksi internet.'));

      await controller.exportTripOrders(trip: trip);

      verifyNever(() => gateway.createSpreadsheet(
            title: any(named: 'title'),
            sheetTitle: any(named: 'sheetTitle'),
          ));
      expect(controller.state.errorMessage, contains('Tidak ada koneksi internet'));
    });
  });
}
