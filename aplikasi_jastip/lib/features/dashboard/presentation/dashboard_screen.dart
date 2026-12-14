import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/router/route_names.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../trips/presentation/create_trip_dialog.dart';
import '../../trips/presentation/trip_controller.dart';
import 'dashboard_controller.dart';
import 'widgets/stat_card.dart';
import 'widgets/trip_summary_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final selectedTripAsync = ref.watch(selectedTripProvider);
    final currentUserEmail = ref.watch(authRepositoryProvider).currentUserEmail ?? 'Admin';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jastip Admin', style: AppTypography.headlineSmall),
            Text(
              currentUserEmail,
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
            onPressed: () async {
              final confirm = await ConfirmationDialog.show(
                context,
                title: 'Konfirmasi Keluar',
                message: 'Apakah Anda yakin ingin keluar dari akun admin ini?',
                confirmLabel: 'Ya, Keluar',
                isDestructive: true,
              );
              if (confirm == true) {
                await ref.read(authStateProvider.notifier).signOut();
                if (context.mounted) {
                  context.go(RouteNames.login);
                }
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardSummaryProvider);
          ref.invalidate(allTripsProvider);
          ref.invalidate(activeTripsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Operational Status Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: AppDimensions.borderRadiusMd,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Mode Belanja & Operasional Aktif',
                      style: AppTypography.labelMedium.copyWith(color: AppColors.textPrimary),
                    ),
                    const Spacer(),
                    const Icon(Icons.sync_rounded, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text('Real-time DB', style: AppTypography.caption),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick Access: Riwayat Belanja & Ekspor Sheets
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push(RouteNames.shoppingHistory),
                  icon: const Icon(Icons.history_rounded,
                      color: AppColors.primary),
                  label: const Text('Riwayat Belanja & Ekspor Sheets'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMd,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Summary Statistics Grid
              summaryAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Container(
                  padding: const EdgeInsets.all(16),
                  color: AppColors.dangerLight,
                  child: Text('Gagal memuat ringkasan: $err'),
                ),
                data: (summary) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              label: 'Trip Aktif',
                              value: summary.activeTripsCount.toString(),
                              icon: Icons.flight_takeoff_rounded,
                              iconColor: AppColors.primary,
                              iconBgColor: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              label: 'Total Pesanan',
                              value: summary.totalOrdersCount.toString(),
                              icon: Icons.shopping_bag_outlined,
                              iconColor: AppColors.info,
                              iconBgColor: AppColors.infoLight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              label: 'Belum Dibeli',
                              value: summary.pendingOrdersCount.toString(),
                              icon: Icons.hourglass_top_rounded,
                              iconColor: AppColors.warning,
                              iconBgColor: AppColors.warningLight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              label: 'Sudah Dibeli',
                              value: summary.boughtOrdersCount.toString(),
                              icon: Icons.check_circle_outline,
                              iconColor: AppColors.success,
                              iconBgColor: AppColors.successLight,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Section Header: Trip Aktif
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Daftar Trip Aktif', style: AppTypography.titleLarge),
                          TextButton.icon(
                            onPressed: () => CreateTripDialog.show(context),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Buat Trip'),
                            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (summary.activeTrips.isEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppDimensions.borderRadiusMd,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.flight, size: 36, color: AppColors.textMuted),
                              const SizedBox(height: 8),
                              Text('Belum ada trip aktif saat ini.', style: AppTypography.bodySmall),
                              const SizedBox(height: 12),
                              AppButton(
                                label: '+ Buat Trip Baru',
                                width: 180,
                                onPressed: () => CreateTripDialog.show(context),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: summary.activeTrips.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final trip = summary.activeTrips[index];
                            final isSelected = selectedTripAsync.valueOrNull?.id == trip.id;

                            return TripSummaryCard(
                              trip: trip,
                              isSelected: isSelected,
                              onSelect: () {
                                ref.read(selectedTripProvider.notifier).selectTrip(trip);
                              },
                              onEdit: () => CreateTripDialog.show(context, tripToEdit: trip),
                              onStatusChange: (newStatus) async {
                                await ref.read(tripRepositoryProvider).updateTripStatus(trip.id, newStatus);
                                ref.invalidate(dashboardSummaryProvider);
                                ref.invalidate(allTripsProvider);
                                ref.invalidate(activeTripsProvider);
                              },
                            );
                          },
                        ),
                      ],

                      if (summary.completedTrips.isNotEmpty) ...[
                        const SizedBox(height: 28),
                        Text('Riwayat Trip Selesai', style: AppTypography.titleLarge),
                        const SizedBox(height: 10),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: summary.completedTrips.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final trip = summary.completedTrips[index];
                            return TripSummaryCard(
                              trip: trip,
                              isSelected: false,
                              onSelect: () {
                                ref.read(selectedTripProvider.notifier).selectTrip(trip);
                              },
                              onEdit: () => CreateTripDialog.show(context, tripToEdit: trip),
                              onStatusChange: (newStatus) async {
                                await ref.read(tripRepositoryProvider).updateTripStatus(trip.id, newStatus);
                                ref.invalidate(dashboardSummaryProvider);
                                ref.invalidate(allTripsProvider);
                                ref.invalidate(activeTripsProvider);
                              },
                            );
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
