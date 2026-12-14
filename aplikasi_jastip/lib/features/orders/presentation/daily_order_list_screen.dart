import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/models/trip_model.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/trip_selector_button.dart';
import '../../trips/presentation/trip_controller.dart';
import 'order_controller.dart';
import 'widgets/order_card.dart';

class DailyOrderListScreen extends ConsumerStatefulWidget {
  const DailyOrderListScreen({super.key});

  @override
  ConsumerState<DailyOrderListScreen> createState() =>
      _DailyOrderListScreenState();
}

class _DailyOrderListScreenState extends ConsumerState<DailyOrderListScreen> {
  DateTime? _selectedDate;
  String _selectedStatus = 'Semua';

  final List<String> _statusFilters = [
    'Semua',
    'Pending',
    'Bought',
    'Out of Stock',
    'Packed',
  ];

  @override
  Widget build(BuildContext context) {
    final selectedTripAsync = ref.watch(selectedTripProvider);
    final allTripsAsync = ref.watch(allTripsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sesi Belanja Harian'),
        actions: [
          IconButton(
            tooltip: 'Data Pelanggan',
            icon: const Icon(Icons.people_outline, color: AppColors.primary),
            onPressed: () => context.push(RouteNames.customers),
          ),
          IconButton(
            tooltip: 'Tambah Pesanan',
            icon: const Icon(Icons.add_shopping_cart, color: AppColors.primary),
            onPressed: () => context.go(RouteNames.quickOrder),
          ),
        ],
      ),
      body: selectedTripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (trip) {
          if (trip == null) {
            return AppEmptyState(
              icon: Icons.flight_takeoff,
              title: 'Tidak Ada Trip Aktif',
              description:
                  'Buat atau pilih trip terlebih dahulu untuk melihat daftar barang belanja.',
              actionLabel: 'Pilih Trip',
              onAction: () => context.go(RouteNames.dashboard),
            );
          }

          // Generate day sessions between startDate and endDate
          final int totalDays =
              trip.endDate.difference(trip.startDate).inDays + 1;
          final List<DateTime> sessionDates = List.generate(
            totalDays > 0 ? totalDays : 1,
            (index) => trip.startDate.add(Duration(days: index)),
          );

          final filter = OrderFilter(
            tripId: trip.id,
            liveDate: _selectedDate,
            status: _selectedStatus == 'Semua' ? null : _selectedStatus,
          );

          final ordersAsync = ref.watch(ordersByTripProvider(filter));
          final trips = allTripsAsync.valueOrNull ?? <TripModel>[];

          return Column(
            children: [
              // Trip Header Bar
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 10.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.flight_takeoff_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(trip.tripName, style: AppTypography.titleMedium),
                          Text(
                            '${trip.destination} • ${DateFormatter.formatRange(trip.startDate, trip.endDate)}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (trips.length > 1)
                Container(
                  width: double.infinity,
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TripSelectorButton(
                      trips: trips,
                      selectedTrip: trip,
                      onSelected: (selectedTrip) {
                        ref
                            .read(selectedTripProvider.notifier)
                            .selectTrip(selectedTrip);
                        setState(() => _selectedDate = null);
                      },
                    ),
                  ),
                ),

              // Horizontal Date Sessions Selector
              Container(
                height: 52,
                color: AppColors.surface,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 8.0),
                  itemCount: sessionDates.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final isSelected = _selectedDate == null;
                      return ChoiceChip(
                        label: Text('Semua Hari',
                            style: AppTypography.labelSmall.copyWith(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary)),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceContainerLow,
                        side: BorderSide.none,
                        onSelected: (_) => setState(() => _selectedDate = null),
                      );
                    }
                    final date = sessionDates[index - 1];
                    final isSelected = _selectedDate != null &&
                        _selectedDate!.year == date.year &&
                        _selectedDate!.month == date.month &&
                        _selectedDate!.day == date.day;

                    final dayNumber = index;
                    return ChoiceChip(
                      label: Text(
                          'Hari $dayNumber (${DateFormatter.formatShort(date)})',
                          style: AppTypography.labelSmall.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary)),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surfaceContainerLow,
                      side: BorderSide.none,
                      onSelected: (_) => setState(() => _selectedDate = date),
                    );
                  },
                ),
              ),

              // Status Filter Chips
              Container(
                height: 44,
                color: AppColors.surface,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 4.0),
                  itemCount: _statusFilters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final status = _statusFilters[index];
                    final isSelected = _selectedStatus == status;
                    return FilterChip(
                      label: Text(status,
                          style: AppTypography.caption.copyWith(
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500)),
                      selected: isSelected,
                      selectedColor: AppColors.secondary,
                      backgroundColor: Colors.transparent,
                      side: BorderSide(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.border),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      onSelected: (_) =>
                          setState(() => _selectedStatus = status),
                    );
                  },
                ),
              ),
              const Divider(height: 1),

              // Orders List Body
              Expanded(
                child: ordersAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) =>
                      Center(child: Text('Gagal memuat barang: $err')),
                  data: (orders) {
                    if (orders.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.checklist_rtl_rounded,
                        title: 'Tidak Ada Belanjaan',
                        description:
                            'Belum ada catatan barang belanja untuk filter ini.',
                        actionLabel: '+ Catat Pesanan Baru',
                        onAction: () => context.go(RouteNames.quickOrder),
                      );
                    }

                    final uniqueCustomers =
                        orders.map((o) => o.customerId).toSet().length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Summary strip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          color: AppColors.background,
                          child: Row(
                            children: [
                              Text(
                                '${orders.length} Barang',
                                style: AppTypography.labelMedium
                                    .copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 8),
                              Text('•', style: AppTypography.bodySmall),
                              const SizedBox(width: 8),
                              Text(
                                '$uniqueCustomers Pelanggan',
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16.0),
                            itemCount: orders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final order = orders[index];
                              return OrderCard(
                                order: order,
                                onStatusChanged: (newStatus) {
                                  ref
                                      .read(orderControllerProvider.notifier)
                                      .updateOrderStatus(order.id, newStatus);
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
