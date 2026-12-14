import 'dart:io';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis/sheets/v4.dart' as sheets;
import '../../../core/errors/app_exceptions.dart';
import '../../../shared/models/order_model.dart';
import '../domain/sheet_export_mapper.dart';

abstract class GoogleSheetsGateway {
  String? get currentGoogleEmail;
  Future<String?> restoreSignedInEmail();
  Future<String> signIn();
  Future<void> signOut();
  Future<bool> isSpreadsheetAccessible(String spreadsheetId);
  Future<String> createSpreadsheet({
    required String title,
    required String sheetTitle,
  });
  Future<void> overwriteOrdersSheet({
    required String spreadsheetId,
    required String sheetTitle,
    required List<OrderModel> orders,
  });
}

class GoogleApiSheetsGateway implements GoogleSheetsGateway {
  static const List<String> _requiredScopes = [
    drive.DriveApi.driveFileScope,
  ];

  late final GoogleSignIn _googleSignIn;

  GoogleApiSheetsGateway({GoogleSignIn? googleSignIn}) {
    final webClientId = _resolveWebClientId();
    _googleSignIn = googleSignIn ??
        GoogleSignIn(
          scopes: _requiredScopes,
          serverClientId: webClientId,
        );
  }

  static String? _resolveWebClientId() {
    String? fromEnv;
    try {
      fromEnv = dotenv.env['GOOGLE_WEB_CLIENT_ID'];
    } catch (_) {
      fromEnv = null;
    }
    const fromDefine = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    final value = (fromEnv?.isNotEmpty == true ? fromEnv : fromDefine)?.trim();
    if (value == null ||
        value.isEmpty ||
        value.contains('your-web-client-id')) {
      return null;
    }
    return value;
  }

  @override
  String? get currentGoogleEmail => _googleSignIn.currentUser?.email;

  @override
  Future<String?> restoreSignedInEmail() async {
    try {
      final account =
          _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
      return account?.email;
    } catch (e) {
      debugPrint('[GoogleSheetsGateway] signInSilently gagal: $e');
      return null;
    }
  }

  @override
  Future<String> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        throw const AppException(
          'Login Google dibatalkan.',
          code: 'GOOGLE_SIGN_IN_CANCELLED',
        );
      }

      final hasScope = await _googleSignIn.requestScopes(_requiredScopes);
      if (!hasScope) {
        throw const AppException(
          'Izin akses Google Drive (drive.file) diperlukan untuk mengekspor.',
          code: 'GOOGLE_SCOPE_DENIED',
        );
      }

      return account.email;
    } on AppException {
      rethrow;
    } on PlatformException catch (e) {
      throw AppException(
        'Gagal login Google (${e.code}): ${e.message ?? 'Periksa konfigurasi OAuth / SHA-1.'}',
        code: 'GOOGLE_SIGN_IN_ERROR',
      );
    } catch (e) {
      throw AppException('Gagal login Google: $e', code: 'GOOGLE_SIGN_IN_ERROR');
    }
  }

  @override
  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }

  Future<({drive.DriveApi driveApi, sheets.SheetsApi sheetsApi})>
      _getApis() async {
    var account = _googleSignIn.currentUser;
    account ??= await _googleSignIn.signInSilently();
    if (account == null) {
      throw const AppException(
        'Silakan hubungkan akun Google terlebih dahulu.',
        code: 'GOOGLE_NOT_SIGNED_IN',
      );
    }

    final client = await _googleSignIn.authenticatedClient();
    if (client == null) {
      throw const AppException(
        'Sesi Google berakhir atau izin belum diberikan. Silakan login ulang.',
        code: 'GOOGLE_AUTH_EXPIRED',
      );
    }

    return (
      driveApi: drive.DriveApi(client),
      sheetsApi: sheets.SheetsApi(client),
    );
  }

  @override
  Future<bool> isSpreadsheetAccessible(String spreadsheetId) async {
    return _wrapGoogleApiCall(() async {
      final apis = await _getApis();
      try {
        final file = await apis.driveApi.files.get(
          spreadsheetId,
          $fields: 'id,trashed',
        ) as drive.File;
        return file.trashed != true;
      } on drive.DetailedApiRequestError catch (e) {
        if (e.status == 404) {
          return false;
        }
        rethrow;
      }
    });
  }

  @override
  Future<String> createSpreadsheet({
    required String title,
    required String sheetTitle,
  }) async {
    return _wrapGoogleApiCall(() async {
      final apis = await _getApis();
      final spreadsheet = sheets.Spreadsheet(
        properties: sheets.SpreadsheetProperties(title: title),
        sheets: [
          sheets.Sheet(
            properties: sheets.SheetProperties(
              title: sheetTitle,
              gridProperties: sheets.GridProperties(
                rowCount: 1,
                columnCount: SheetExportMapper.headers.length,
              ),
            ),
          ),
        ],
      );

      final created = await apis.sheetsApi.spreadsheets.create(spreadsheet);
      final id = created.spreadsheetId;
      if (id == null || id.isEmpty) {
        throw const ServerException('Google Sheets tidak mengembalikan ID file.');
      }
      return id;
    });
  }

  @override
  Future<void> overwriteOrdersSheet({
    required String spreadsheetId,
    required String sheetTitle,
    required List<OrderModel> orders,
  }) async {
    return _wrapGoogleApiCall(() async {
      final apis = await _getApis();
      final metadata = await apis.sheetsApi.spreadsheets.get(
        spreadsheetId,
        $fields: 'sheets.properties(sheetId,title,gridProperties)',
      );

      final existingSheets = metadata.sheets ?? [];
      sheets.Sheet? targetSheet;
      var maxSheetId = 0;
      for (final s in existingSheets) {
        final sid = s.properties?.sheetId ?? 0;
        if (sid > maxSheetId) maxSheetId = sid;
        if (s.properties?.title == sheetTitle) {
          targetSheet = s;
        }
      }

      final sortedOrders = SheetExportMapper.sortOrdersDeterministically(orders);
      final isNewSheet = targetSheet == null;
      final targetSheetId =
          targetSheet?.properties?.sheetId ?? (maxSheetId + 1);

      final batchRequest = buildOverwriteBatchUpdateRequest(
        sheetId: targetSheetId,
        sheetTitle: sheetTitle,
        createSheetIfMissing: isNewSheet,
        orders: sortedOrders,
      );

      await apis.sheetsApi.spreadsheets.batchUpdate(
        batchRequest,
        spreadsheetId,
      );
    });
  }

  /// Builds a single atomic batchUpdate request that:
  /// - Ensures the target tab exists
  /// - Adjusts rowCount & columnCount to match header + orders
  /// - Writes all cells with explicit types (DATE yyyy-mm-dd, stringValue, numberValue)
  @visibleForTesting
  static sheets.BatchUpdateSpreadsheetRequest buildOverwriteBatchUpdateRequest({
    required int sheetId,
    required String sheetTitle,
    required bool createSheetIfMissing,
    required List<OrderModel> orders,
  }) {
    final totalRows = orders.length + 1;
    final totalColumns = SheetExportMapper.headers.length;
    final requests = <sheets.Request>[];

    if (createSheetIfMissing) {
      requests.add(
        sheets.Request(
          addSheet: sheets.AddSheetRequest(
            properties: sheets.SheetProperties(
              sheetId: sheetId,
              title: sheetTitle,
              gridProperties: sheets.GridProperties(
                rowCount: totalRows,
                columnCount: totalColumns,
              ),
            ),
          ),
        ),
      );
    } else {
      requests.add(
        sheets.Request(
          updateSheetProperties: sheets.UpdateSheetPropertiesRequest(
            properties: sheets.SheetProperties(
              sheetId: sheetId,
              gridProperties: sheets.GridProperties(
                rowCount: totalRows,
                columnCount: totalColumns,
              ),
            ),
            fields: 'gridProperties(rowCount,columnCount)',
          ),
        ),
      );
    }

    final rows = <sheets.RowData>[
      sheets.RowData(
        values: SheetExportMapper.headers
            .map(
              (h) => sheets.CellData(
                userEnteredValue: sheets.ExtendedValue(stringValue: h),
              ),
            )
            .toList(),
      ),
      ...orders.map((order) {
        final dateSerial =
            SheetExportMapper.toSheetsDateSerial(order.liveDate).toDouble();
        final customerName = order.customerName?.trim().isNotEmpty == true
            ? order.customerName!.trim()
            : '-';

        return sheets.RowData(
          values: [
            // 1. Tanggal (Date type yyyy-mm-dd)
            sheets.CellData(
              userEnteredValue: sheets.ExtendedValue(numberValue: dateSerial),
              userEnteredFormat: sheets.CellFormat(
                numberFormat: sheets.NumberFormat(
                  type: 'DATE',
                  pattern: 'yyyy-mm-dd',
                ),
              ),
            ),
            // 2. Pelanggan (Text)
            sheets.CellData(
              userEnteredValue: sheets.ExtendedValue(stringValue: customerName),
            ),
            // 3. Barang (Text)
            sheets.CellData(
              userEnteredValue:
                  sheets.ExtendedValue(stringValue: order.itemName),
            ),
            // 4. Harga Barang (Number)
            sheets.CellData(
              userEnteredValue:
                  sheets.ExtendedValue(numberValue: order.basePrice),
            ),
            // 5. Biaya Jasa (Number)
            sheets.CellData(
              userEnteredValue:
                  sheets.ExtendedValue(numberValue: order.serviceFee),
            ),
            // 6. Total (Number)
            sheets.CellData(
              userEnteredValue:
                  sheets.ExtendedValue(numberValue: order.totalItemPrice),
            ),
            // 7. Berat (kg) (Number or empty)
            sheets.CellData(
              userEnteredValue: order.itemWeightKg != null
                  ? sheets.ExtendedValue(numberValue: order.itemWeightKg)
                  : sheets.ExtendedValue(),
            ),
            // 8. Status (Text)
            sheets.CellData(
              userEnteredValue: sheets.ExtendedValue(stringValue: order.status),
            ),
            // 9. Catatan (Text)
            sheets.CellData(
              userEnteredValue:
                  sheets.ExtendedValue(stringValue: order.notes ?? ''),
            ),
          ],
        );
      }),
    ];

    requests.add(
      sheets.Request(
        updateCells: sheets.UpdateCellsRequest(
          range: sheets.GridRange(
            sheetId: sheetId,
            startRowIndex: 0,
            endRowIndex: totalRows,
            startColumnIndex: 0,
            endColumnIndex: totalColumns,
          ),
          rows: rows,
          fields: 'userEnteredValue,userEnteredFormat.numberFormat',
        ),
      ),
    );

    return sheets.BatchUpdateSpreadsheetRequest(requests: requests);
  }

  Future<T> _wrapGoogleApiCall<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppException {
      rethrow;
    } on SocketException {
      throw const NetworkException();
    } on drive.DetailedApiRequestError catch (e) {
      if (e.status == 401 || e.status == 403) {
        throw AppException(
          'Izin akses Google Drive/Sheets ditolak atau sesi berakhir (${e.status}).',
          code: 'GOOGLE_PERMISSION_DENIED',
        );
      }
      throw ServerException(
        'Gagal berkomunikasi dengan Google API (${e.status}): ${e.message ?? ''}',
      );
    } catch (e) {
      throw ServerException('Terjadi kesalahan Google API: $e');
    }
  }
}
