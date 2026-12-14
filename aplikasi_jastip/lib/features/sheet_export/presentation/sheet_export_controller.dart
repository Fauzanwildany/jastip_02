import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/models/sheet_export_model.dart';
import '../../../shared/models/trip_model.dart';
import '../../orders/data/order_repository.dart';
import '../../orders/presentation/order_controller.dart';
import '../data/google_sheets_gateway.dart';
import '../data/sheet_export_repository.dart';
import '../domain/sheet_export_mapper.dart';

final sheetExportRepositoryProvider = Provider<SheetExportRepository>((ref) {
  return SupabaseSheetExportRepository();
});

final googleSheetsGatewayProvider = Provider<GoogleSheetsGateway>((ref) {
  return GoogleApiSheetsGateway();
});

class SheetExportViewState extends Equatable {
  final String? googleEmail;
  final String? tripId;
  final SheetExportModel? exportRecord;
  final ExportSyncState syncState;
  final bool isLoadingStatus;
  final bool isExporting;
  final String? errorMessage;
  final String? successMessage;

  const SheetExportViewState({
    this.googleEmail,
    this.tripId,
    this.exportRecord,
    this.syncState = ExportSyncState.neverExported,
    this.isLoadingStatus = false,
    this.isExporting = false,
    this.errorMessage,
    this.successMessage,
  });

  SheetExportViewState copyWith({
    String? googleEmail,
    bool clearGoogleEmail = false,
    String? tripId,
    SheetExportModel? exportRecord,
    bool clearExportRecord = false,
    ExportSyncState? syncState,
    bool? isLoadingStatus,
    bool? isExporting,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return SheetExportViewState(
      googleEmail: clearGoogleEmail ? null : (googleEmail ?? this.googleEmail),
      tripId: tripId ?? this.tripId,
      exportRecord:
          clearExportRecord ? null : (exportRecord ?? this.exportRecord),
      syncState: syncState ?? this.syncState,
      isLoadingStatus: isLoadingStatus ?? this.isLoadingStatus,
      isExporting: isExporting ?? this.isExporting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        googleEmail,
        tripId,
        exportRecord,
        syncState,
        isLoadingStatus,
        isExporting,
        errorMessage,
        successMessage,
      ];
}

final sheetExportControllerProvider =
    StateNotifierProvider<SheetExportController, SheetExportViewState>((ref) {
  return SheetExportController(
    exportRepository: ref.watch(sheetExportRepositoryProvider),
    orderRepository: ref.watch(orderRepositoryProvider),
    gateway: ref.watch(googleSheetsGatewayProvider),
  );
});

class SheetExportController extends StateNotifier<SheetExportViewState> {
  final SheetExportRepository _exportRepository;
  final OrderRepository _orderRepository;
  final GoogleSheetsGateway _gateway;

  SheetExportController({
    required SheetExportRepository exportRepository,
    required OrderRepository orderRepository,
    required GoogleSheetsGateway gateway,
  })  : _exportRepository = exportRepository,
        _orderRepository = orderRepository,
        _gateway = gateway,
        super(const SheetExportViewState());

  Future<void> refreshStatus({
    required String tripId,
    required List<OrderModel> orders,
  }) async {
    state = state.copyWith(
      tripId: tripId,
      isLoadingStatus: true,
      clearError: true,
    );

    try {
      final email = state.googleEmail ?? await _gateway.restoreSignedInEmail();
      final currentHash = SheetExportMapper.computeOrdersHash(orders);

      if (email == null || email.isEmpty) {
        state = state.copyWith(
          clearGoogleEmail: true,
          clearExportRecord: true,
          syncState: ExportSyncState.neverExported,
          isLoadingStatus: false,
        );
        return;
      }

      final record = await _exportRepository.getExportRecord(
        tripId: tripId,
        googleEmail: email,
      );

      final syncState = SheetExportMapper.resolveSyncState(
        storedHash: record?.dataHash,
        currentHash: currentHash,
      );

      state = state.copyWith(
        googleEmail: email,
        exportRecord: record,
        clearExportRecord: record == null,
        syncState: syncState,
        isLoadingStatus: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingStatus: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> connectGoogleAccount({
    required String tripId,
    required List<OrderModel> orders,
  }) async {
    state = state.copyWith(clearError: true, clearSuccess: true);
    try {
      final email = await _gateway.signIn();
      state = state.copyWith(googleEmail: email);
      await refreshStatus(tripId: tripId, orders: orders);
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> disconnectGoogleAccount({
    required String tripId,
    required List<OrderModel> orders,
  }) async {
    state = state.copyWith(clearError: true, clearSuccess: true);
    try {
      await _gateway.signOut();
      state = state.copyWith(
        clearGoogleEmail: true,
        clearExportRecord: true,
        syncState: ExportSyncState.neverExported,
      );
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> exportTripOrders({required TripModel trip}) async {
    if (state.isExporting) return;

    state = state.copyWith(
      tripId: trip.id,
      isExporting: true,
      clearError: true,
      clearSuccess: true,
    );

    try {
      final email = state.googleEmail ??
          await _gateway.restoreSignedInEmail() ??
          await _gateway.signIn();
      state = state.copyWith(googleEmail: email);

      // Always load ALL orders for the trip (paginated)
      final allOrders =
          await _orderRepository.getAllOrdersByTripPaginated(trip.id);

      if (allOrders.isEmpty) {
        state = state.copyWith(
          isExporting: false,
          errorMessage: 'Trip ini belum memiliki pesanan untuk diekspor.',
        );
        return;
      }

      final currentHash = SheetExportMapper.computeOrdersHash(allOrders);

      var record = await _exportRepository.getExportRecord(
        tripId: trip.id,
        googleEmail: email,
      );

      String? existingId = record?.spreadsheetId;
      var needsNewSpreadsheet =
          existingId == null || existingId.trim().isEmpty;

      if (!needsNewSpreadsheet) {
        final accessible =
            await _gateway.isSpreadsheetAccessible(existingId);
        if (!accessible) {
          needsNewSpreadsheet = true;
        }
      }

      late final String spreadsheetId;
      if (needsNewSpreadsheet) {
        spreadsheetId = await _gateway.createSpreadsheet(
          title: 'Jastip - ${trip.tripName}',
          sheetTitle: SheetExportMapper.ordersSheetTitle,
        );

        // Save spreadsheet_id immediately BEFORE writing data to prevent duplicate files
        record = await _exportRepository.saveSpreadsheetId(
          tripId: trip.id,
          googleEmail: email,
          spreadsheetId: spreadsheetId,
        );
        state = state.copyWith(
          exportRecord: record,
          syncState: ExportSyncState.neverExported,
        );
      } else {
        spreadsheetId = existingId!;
      }

      await _gateway.overwriteOrdersSheet(
        spreadsheetId: spreadsheetId,
        sheetTitle: SheetExportMapper.ordersSheetTitle,
        orders: allOrders,
      );

      final exportedAt = DateTime.now();
      final updatedRecord = await _exportRepository.markExportSuccess(
        tripId: trip.id,
        googleEmail: email,
        spreadsheetId: spreadsheetId,
        dataHash: currentHash,
        exportedAt: exportedAt,
      );

      state = state.copyWith(
        exportRecord: updatedRecord,
        syncState: ExportSyncState.upToDate,
        isExporting: false,
        successMessage:
            'Berhasil mengekspor ${allOrders.length} pesanan ke Google Sheets.',
      );
    } on AppException catch (e) {
      state = state.copyWith(
        isExporting: false,
        errorMessage: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isExporting: false,
        errorMessage: 'Gagal mengekspor ke Google Sheets: $e',
      );
    }
  }
}
