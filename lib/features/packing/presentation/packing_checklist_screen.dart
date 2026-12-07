import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/services/whatsapp_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/phone_formatter.dart';
import '../../../shared/models/billing_summary_model.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/risk_badge.dart';
import 'packing_controller.dart';

class PackingChecklistScreen extends ConsumerStatefulWidget {
  final String tripId;
  final String customerId;

  const PackingChecklistScreen({
    super.key,
    required this.tripId,
    required this.customerId,
  });

  @override
  ConsumerState<PackingChecklistScreen> createState() => _PackingChecklistScreenState();
}

class _PackingChecklistScreenState extends ConsumerState<PackingChecklistScreen> {
  final _weightController = TextEditingController();
  bool _isSavingWeight = false;
  bool _isSendingWA = false;

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _saveWeight() async {
    final weightStr = _weightController.text.replaceAll(',', '.').trim();
    final weight = double.tryParse(weightStr);
    if (weight == null || weight < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan angka berat yang valid (contoh: 2.5)'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isSavingWeight = true);
    try {
      await ref.read(packingControllerProvider.notifier).updateFinalWeight(
            tripId: widget.tripId,
            customerId: widget.customerId,
            weight: weight,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Berat akhir berhasil disimpan.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingWeight = false);
    }
  }

  Future<void> _sendWhatsAppBill(BillingSummaryModel summary) async {
    setState(() => _isSendingWA = true);
    try {
      final message = summary.generateWhatsAppMessage();
      await WhatsAppService.instance.sendBillingMessage(
        phoneNumber: summary.customer.phoneNumber,
        messageText: message,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingWA = false);
    }
  }

  String _formatDay({required DateTime date}) {
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Ags', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${date.day} ${monthNames[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final key = CustomerTripKey(tripId: widget.tripId, customerId: widget.customerId);
    final summaryAsync = ref.watch(billingSummaryProvider(key));
    final packingDetailAsync = ref.watch(packingDetailProvider(key));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsolidasi & Tagihan'),
      ),
      body: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat: $err')),
        data: (summary) {
          // Initialize weight controller if not yet edited
          if (_weightController.text.isEmpty && summary.finalWeight > 0) {
            _weightController.text = summary.finalWeight.toString().replaceAll('.', ',');
          }

          final cust = summary.customer;
          final groupedOrders = <DateTime, List<dynamic>>{};
          for (final order in summary.orders) {
            final dayKey = DateTime(order.liveDate.year, order.liveDate.month, order.liveDate.day);
            groupedOrders.putIfAbsent(dayKey, () => []).add(order);
          }
          final orderedDays = groupedOrders.keys.toList()..sort();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Customer Info Header Card
                Container(
                  padding: const EdgeInsets.all(16.0),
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
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.secondary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(cust.name, style: AppTypography.titleLarge),
                                Text(
                                  PhoneFormatter.toDisplayFormat(cust.phoneNumber),
                                  style: AppTypography.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: summary.isFullyPacked ? AppColors.successLight : AppColors.warningLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${summary.packedItemsCount}/${summary.totalItems} Terpacking',
                              style: AppTypography.labelSmall.copyWith(
                                color: summary.isFullyPacked ? AppColors.success : AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${cust.shippingPreference ?? "Reguler"} • ${cust.address ?? "Belum ada alamat pengiriman"}',
                              style: AppTypography.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Packing Checklist Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Checklist Fisik Barang', style: AppTypography.titleLarge),
                    Text(
                      'Trip: ${summary.trip.tripName}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Packing Checklist Items
                ...orderedDays.asMap().entries.expand((entry) {
                  final dayIndex = entry.key;
                  final day = entry.value;
                  final items = groupedOrders[day] ?? const [];

                  return [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Hari ${dayIndex + 1} • ${_formatDay(date: day)}',
                            style: AppTypography.labelMedium.copyWith(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...items.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: AppColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusMd,
                            side: BorderSide(
                              color: item.isPacked ? AppColors.success.withValues(alpha: 0.5) : AppColors.border,
                            ),
                          ),
                          child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            activeColor: AppColors.success,
                            value: item.isPacked,
                            onChanged: (bool? checked) {
                              if (checked != null) {
                                final pDetailId = packingDetailAsync.valueOrNull?.id ?? 'd0000000-0000-0000-0000-000000000001';
                                ref.read(packingControllerProvider.notifier).toggleItemPacking(
                                      tripId: widget.tripId,
                                      customerId: widget.customerId,
                                      orderId: item.id,
                                      packingDetailId: pDetailId,
                                      isPacked: checked,
                                    );
                              }
                            },
                            title: Text(
                              item.itemName,
                              style: AppTypography.titleMedium.copyWith(
                                decoration: item.isPacked ? TextDecoration.lineThrough : null,
                                color: item.isPacked ? AppColors.textSecondary : AppColors.textPrimary,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    RiskBadge(riskLevel: item.riskLevel),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Modal: ${CurrencyFormatter.format(item.basePrice)} • Fee: ${CurrencyFormatter.format(item.serviceFee)}',
                                        style: AppTypography.caption,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Catatan: ${item.notes}',
                                    style: AppTypography.caption.copyWith(fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ],
                            ),
                            secondary: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                width: 44,
                                height: 44,
                                color: AppColors.surfaceContainerLow,
                                child: item.screenshotUrl != null && item.screenshotUrl!.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: item.screenshotUrl!,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) => const Icon(Icons.image, size: 20, color: AppColors.textMuted),
                                      )
                                    : const Icon(Icons.shopping_bag_outlined, size: 20, color: AppColors.primary),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ];
                }),
                const SizedBox(height: 24),

                // 3. Final Weight Entry Section
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppDimensions.borderRadiusMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Berat Akhir Paket Pengiriman (kg)', style: AppTypography.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'Masukkan total berat timbangan paket untuk dicantumkan pada rincian tagihan.',
                        style: AppTypography.caption,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              hint: 'contoh: 2.5',
                              controller: _weightController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              prefixIcon: const Icon(Icons.scale_rounded, color: AppColors.primary, size: 20),
                            ),
                          ),
                          const SizedBox(width: 12),
                          AppButton(
                            label: 'Simpan Berat',
                            width: 130,
                            isLoading: _isSavingWeight,
                            onPressed: _saveWeight,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 4. Transparent Billing Breakdown
                Container(
                  padding: const EdgeInsets.all(18.0),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppDimensions.borderRadiusMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rincian Perhitungan Tagihan', style: AppTypography.titleLarge),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal Harga Modal (${summary.totalItems} Barang)', style: AppTypography.bodyMedium),
                          Text(
                            CurrencyFormatter.format(summary.subtotalBasePrice),
                            style: AppTypography.numericData,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal Jastip / Service Fee', style: AppTypography.bodyMedium),
                          Text(
                            CurrencyFormatter.format(summary.subtotalServiceFee),
                            style: AppTypography.numericData.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Berat Akhir', style: AppTypography.bodyMedium),
                          Text(
                            summary.formattedWeight,
                            style: AppTypography.numericData,
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'TOTAL TAGIHAN',
                            style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            CurrencyFormatter.format(summary.totalTagihan),
                            style: AppTypography.headlineMedium.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 5. WhatsApp Intent Button
                AppButton(
                  label: 'Kirim Tagihan WhatsApp',
                  icon: Icons.chat_rounded,
                  isLoading: _isSendingWA,
                  onPressed: () => _sendWhatsAppBill(summary),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}
