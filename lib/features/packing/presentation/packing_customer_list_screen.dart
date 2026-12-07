import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/router/route_names.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/phone_formatter.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../trips/presentation/trip_controller.dart';
import 'packing_controller.dart';

class PackingCustomerListScreen extends ConsumerStatefulWidget {
  const PackingCustomerListScreen({super.key});

  @override
  ConsumerState<PackingCustomerListScreen> createState() =>
      _PackingCustomerListScreenState();
}

class _PackingCustomerListScreenState
    extends ConsumerState<PackingCustomerListScreen> {
  bool _hideCompleted = false;

  @override
  Widget build(BuildContext context) {
    final selectedTripAsync = ref.watch(selectedTripProvider);
    final allTripsAsync = ref.watch(allTripsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsolidasi & Packing'),
      ),
      body: selectedTripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (trip) {
          if (trip == null) {
            return AppEmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Pilih Trip Terlebih Dahulu',
              description:
                  'Pilih trip aktif di dashboard untuk mengelola konsolidasi packing.',
              actionLabel: 'Buka Dashboard',
              onAction: () => context.go(RouteNames.dashboard),
            );
          }

          final trips = [...?allTripsAsync.valueOrNull]
            ..sort((a, b) => b.startDate.compareTo(a.startDate));
          final recentTrips = trips.take(3).toList();
          final customersAsync =
              ref.watch(customerPackingOverviewProvider(trip.id));

          return Column(
            children: [
              if (recentTrips.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recentTrips.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final currentTrip = recentTrips[index];
                        final isSelected = currentTrip.id == trip.id;

                        return ChoiceChip(
                          label: Text(
                            currentTrip.tripName,
                            style: AppTypography.labelMedium.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                          onSelected: (_) {
                            ref
                                .read(selectedTripProvider.notifier)
                                .selectTrip(currentTrip);
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
              if (trips.length > 3)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Card(
                    margin: const EdgeInsets.only(top: 8),
                    color: AppColors.surface,
                    child: ExpansionTile(
                      leading: const Icon(Icons.list_alt_rounded,
                          color: AppColors.primary),
                      title: const Text('Semua daftar trip'),
                      subtitle: recentTrips
                              .any((recentTrip) => recentTrip.id == trip.id)
                          ? null
                          : Text('Trip dipilih: ${trip.tripName}'),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: trips.map((currentTrip) {
                              final isSelected = currentTrip.id == trip.id;
                              return ChoiceChip(
                                label: Text(currentTrip.tripName),
                                selected: isSelected,
                                selectedColor: AppColors.primary,
                                labelStyle: AppTypography.labelSmall.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                                onSelected: (_) {
                                  ref
                                      .read(selectedTripProvider.notifier)
                                      .selectTrip(currentTrip);
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Sembunyikan pelanggan yang sudah selesai'),
                    ),
                    Switch(
                      value: _hideCompleted,
                      activeThumbColor: AppColors.primary,
                      activeTrackColor:
                          AppColors.primary.withValues(alpha: 0.4),
                      onChanged: (value) =>
                          setState(() => _hideCompleted = value),
                    ),
                  ],
                ),
              ),

              // Customer packing list
              Expanded(
                child: customersAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) =>
                      Center(child: Text('Gagal memuat pelanggan: $err')),
                  data: (overviewList) {
                    final visibleItems = overviewList
                        .where((item) => !_hideCompleted || !item.isFullyPacked)
                        .toList();

                    if (visibleItems.isEmpty) {
                      return const AppEmptyState(
                        icon: Icons.people_outline_rounded,
                        title: 'Tidak Ada Pelanggan',
                        description:
                            'Belum ada pelanggan yang perlu dipacking pada trip ini.',
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      itemCount: visibleItems.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = visibleItems[index];
                        final isDone = item.isFullyPacked;
                        final shippingPreference =
                            item.customer.shippingPreference;

                        return InkWell(
                          onTap: () {
                            context.push(
                              RouteNames.packingDetail
                                  .replaceFirst(':tripId', trip.id)
                                  .replaceFirst(
                                      ':customerId', item.customer.id),
                            );
                          },
                          borderRadius: AppDimensions.borderRadiusMd,
                          child: Container(
                            padding: const EdgeInsets.all(16.0),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppDimensions.borderRadiusMd,
                              border: Border.all(
                                color: isDone
                                    ? AppColors.success.withValues(alpha: 0.5)
                                    : AppColors.border,
                                width: isDone ? 1.5 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? AppColors.successLight
                                        : AppColors.secondary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    isDone
                                        ? Icons.check_circle
                                        : Icons.inventory_2_outlined,
                                    color: isDone
                                        ? AppColors.success
                                        : AppColors.primary,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(item.customer.name,
                                          style: AppTypography.titleMedium),
                                      const SizedBox(height: 2),
                                      Text(
                                        PhoneFormatter.toDisplayFormat(
                                            item.customer.phoneNumber),
                                        style: AppTypography.caption,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.local_shipping_outlined,
                                            size: 14,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              shippingPreference == null ||
                                                      shippingPreference
                                                          .trim()
                                                          .isEmpty
                                                  ? 'Ekspedisi belum dipilih'
                                                  : shippingPreference,
                                              style: AppTypography.caption,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Text(
                                            '${item.packedItems}/${item.totalItems} Terpacking',
                                            style:
                                                AppTypography.caption.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: isDone
                                                  ? AppColors.success
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text('•',
                                              style: AppTypography.caption),
                                          const SizedBox(width: 8),
                                          Text(
                                            CurrencyFormatter.format(
                                                item.grandTotal),
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right,
                                    color: AppColors.textMuted),
                              ],
                            ),
                          ),
                        );
                      },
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
