import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/models/trip_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../orders/presentation/order_controller.dart';
import '../../trips/presentation/trip_controller.dart';
import '../domain/sheet_export_mapper.dart';
import 'sheet_export_controller.dart';

class ShoppingHistoryScreen extends ConsumerStatefulWidget {
  const ShoppingHistoryScreen({super.key});

  @override
  ConsumerState<ShoppingHistoryScreen> createState() =>
      _ShoppingHistoryScreenState();
}

class _ShoppingHistoryScreenState extends ConsumerState<ShoppingHistoryScreen> {
  String? _selectedTripId;
  String? _lastSyncedTripId;
  String? _lastSyncedHash;

  TripModel? _resolveSelectedTrip(List<TripModel> trips) {
    if (trips.isEmpty) return null;
    if (_selectedTripId != null) {
      final match = trips.where((t) => t.id == _selectedTripId);
      if (match.isNotEmpty) return match.first;
    }
    final activeSelected = ref.read(selectedTripProvider).valueOrNull;
    if (activeSelected != null) {
      final match = trips.where((t) => t.id == activeSelected.id);
      if (match.isNotEmpty) return match.first;
    }
    return trips.first;
  }

  void _syncStatusIfNeeded(String tripId, List<OrderModel> orders) {
    final hash = SheetExportMapper.computeOrdersHash(orders);
    if (_lastSyncedTripId == tripId && _lastSyncedHash == hash) return;
    _lastSyncedTripId = tripId;
    _lastSyncedHash = hash;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(sheetExportControllerProvider.notifier).refreshStatus(
            tripId: tripId,
            orders: orders,
          );
    });
  }

  Future<void> _openSpreadsheet(String url) async {
    final uri = Uri.parse(url);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka Google Sheets di browser/aplikasi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTripsAsync = ref.watch(allTripsProvider);
    final exportState = ref.watch(sheetExportControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Belanja'),
      ),
      body: allTripsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat trip: $err')),
        data: (trips) {
          final selectedTrip = _resolveSelectedTrip(trips);
          if (selectedTrip == null) {
            return const AppEmptyState(
              icon: Icons.flight_takeoff_rounded,
              title: 'Belum Ada Trip',
              description:
                  'Buat trip terlebih dahulu di Dashboard untuk melihat riwayat belanja dan mengekspor ke Google Sheets.',
            );
          }

          final ordersAsync =
              ref.watch(shoppingHistoryOrdersProvider(selectedTrip.id));

          ordersAsync.whenData((orders) {
            _syncStatusIfNeeded(selectedTrip.id, orders);
          });

          final orders = ordersAsync.valueOrNull ?? const <OrderModel>[];
          final hasOrders = orders.isNotEmpty;

          return RefreshIndicator(
            onRefresh: () async {
              _lastSyncedHash = null;
              ref.invalidate(allTripsProvider);
              ref.invalidate(shoppingHistoryOrdersProvider(selectedTrip.id));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Trip Selector
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppDimensions.borderRadiusMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pilih Trip', style: AppTypography.labelMedium),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: selectedTrip.id,
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: AppDimensions.borderRadiusSm,
                          ),
                        ),
                        items: trips.map((trip) {
                          return DropdownMenuItem<String>(
                            value: trip.id,
                            child: Text(
                              '${trip.tripName} (${trip.status})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: exportState.isExporting
                            ? null
                            : (tripId) {
                                if (tripId == null) return;
                                setState(() {
                                  _selectedTripId = tripId;
                                  _lastSyncedTripId = null;
                                  _lastSyncedHash = null;
                                });
                              },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${selectedTrip.destination} • ${DateFormatter.formatRange(selectedTrip.startDate, selectedTrip.endDate)}',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Google Sheets Export Card
                _ExportControlCard(
                  exportState: exportState,
                  hasOrders: hasOrders,
                  isOrdersLoading: ordersAsync.isLoading,
                  onConnectGoogle: () {
                    ref
                        .read(sheetExportControllerProvider.notifier)
                        .connectGoogleAccount(
                          tripId: selectedTrip.id,
                          orders: orders,
                        );
                  },
                  onDisconnectGoogle: () {
                    ref
                        .read(sheetExportControllerProvider.notifier)
                        .disconnectGoogleAccount(
                          tripId: selectedTrip.id,
                          orders: orders,
                        );
                  },
                  onExport: () {
                    ref
                        .read(sheetExportControllerProvider.notifier)
                        .exportTripOrders(trip: selectedTrip);
                  },
                  onOpenSheets: exportState.exportRecord?.spreadsheetId != null
                      ? () => _openSpreadsheet(
                            exportState.exportRecord!.spreadsheetUrl,
                          )
                      : null,
                ),
                const SizedBox(height: 16),

                // Orders List Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Daftar Pesanan Trip', style: AppTypography.titleMedium),
                    if (!ordersAsync.isLoading)
                      Text(
                        '${orders.length} Pesanan',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Orders List
                ordersAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: AppDimensions.borderRadiusMd,
                    ),
                    child: Text('Gagal memuat pesanan: $err'),
                  ),
                  data: (tripOrders) {
                    if (tripOrders.isEmpty) {
                      return const AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum Ada Pesanan',
                        description:
                            'Trip ini belum memiliki pesanan. Tombol ekspor dinonaktifkan sampai ada pesanan.',
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: tripOrders.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        return _HistoryOrderItemCard(order: tripOrders[index]);
                      },
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ExportControlCard extends StatelessWidget {
  final SheetExportViewState exportState;
  final bool hasOrders;
  final bool isOrdersLoading;
  final VoidCallback onConnectGoogle;
  final VoidCallback onDisconnectGoogle;
  final VoidCallback onExport;
  final VoidCallback? onOpenSheets;

  const _ExportControlCard({
    required this.exportState,
    required this.hasOrders,
    required this.isOrdersLoading,
    required this.onConnectGoogle,
    required this.onDisconnectGoogle,
    required this.onExport,
    this.onOpenSheets,
  });

  @override
  Widget build(BuildContext context) {
    final canExport = hasOrders && !isOrdersLoading && !exportState.isExporting;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.table_chart_outlined,
                  color: AppColors.success, size: 20),
              const SizedBox(width: 8),
              Text('Ekspor ke Google Sheets', style: AppTypography.titleMedium),
              const Spacer(),
              _SyncStatusChip(state: exportState),
            ],
          ),
          const SizedBox(height: 10),

          // Google account row
          Row(
            children: [
              Expanded(
                child: Text(
                  exportState.googleEmail != null
                      ? 'Akun Google: ${exportState.googleEmail}'
                      : 'Akun Google: Belum terhubung',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (exportState.googleEmail == null)
                TextButton(
                  onPressed: exportState.isExporting ? null : onConnectGoogle,
                  child: const Text('Hubungkan'),
                )
              else
                TextButton(
                  onPressed:
                      exportState.isExporting ? null : onDisconnectGoogle,
                  child: const Text('Ganti Akun'),
                ),
            ],
          ),

          if (exportState.errorMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: AppDimensions.borderRadiusSm,
              ),
              child: Text(
                exportState.errorMessage!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.danger,
                ),
              ),
            ),
          ],

          if (exportState.successMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: AppDimensions.borderRadiusSm,
              ),
              child: Text(
                exportState.successMessage!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.success,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: exportState.isExporting
                      ? 'Mengekspor...'
                      : 'Ekspor ke Google Sheets',
                  icon: Icons.upload_file_rounded,
                  isLoading: exportState.isExporting,
                  onPressed: canExport ? onExport : null,
                ),
              ),
              if (onOpenSheets != null) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: exportState.isExporting ? null : onOpenSheets,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Buka Sheets'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncStatusChip extends StatelessWidget {
  final SheetExportViewState state;

  const _SyncStatusChip({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingStatus) {
      return const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    late final String label;
    late final Color bgColor;
    late final Color textColor;

    switch (state.syncState) {
      case ExportSyncState.upToDate:
        final exportedAt = state.exportRecord?.lastExportedAt?.toLocal();
        final timeStr = exportedAt != null
            ? DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(exportedAt)
            : '';
        label = timeStr.isNotEmpty
            ? 'Sudah diekspor • $timeStr'
            : 'Sudah diekspor';
        bgColor = AppColors.successLight;
        textColor = AppColors.success;
        break;
      case ExportSyncState.outdated:
        label = 'Ada perubahan, belum diekspor';
        bgColor = AppColors.warningLight;
        textColor = AppColors.warning;
        break;
      case ExportSyncState.neverExported:
        label = 'Belum diekspor';
        bgColor = AppColors.surfaceContainerLow;
        textColor = AppColors.textSecondary;
        break;
    }

    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: textColor,
            fontWeight: FontWeight.w700,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _HistoryOrderItemCard extends StatelessWidget {
  final OrderModel order;

  const _HistoryOrderItemCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.itemName,
                  style: AppTypography.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${DateFormatter.formatMedium(order.liveDate)} • ${order.customerName ?? '-'}',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Barang: ${CurrencyFormatter.format(order.basePrice)}',
                style: AppTypography.bodySmall,
              ),
              Text(
                'Jasa: ${CurrencyFormatter.format(order.serviceFee)}',
                style: AppTypography.bodySmall,
              ),
              Text(
                'Total: ${CurrencyFormatter.format(order.totalItemPrice)}',
                style: AppTypography.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (order.itemWeightKg != null)
                Text(
                  'Berat: ${order.itemWeightKg} kg',
                  style: AppTypography.bodySmall,
                ),
            ],
          ),
          if (order.notes != null && order.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan: ${order.notes}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
