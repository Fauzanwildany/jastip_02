import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/order_model.dart';
import '../../../../shared/widgets/risk_badge.dart';
import '../../../../shared/widgets/status_badge.dart';

class OrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onTap;
  final ValueChanged<String>? onStatusChanged;

  const OrderCard({
    super.key,
    required this.order,
    this.onTap,
    this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusMd,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 64,
                    height: 64,
                    color: AppColors.surfaceContainerLow,
                    child: order.screenshotUrl != null &&
                            order.screenshotUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: order.screenshotUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.image_not_supported_outlined,
                              color: AppColors.textMuted,
                              size: 24,
                            ),
                          )
                        : const Icon(
                            Icons.shopping_bag_outlined,
                            color: AppColors.primary,
                            size: 28,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                // Item details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.itemName,
                        style: AppTypography.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      if (order.customerName != null) ...[
                        Row(
                          children: [
                            const Icon(Icons.person_outline,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                order.customerName!,
                                style: AppTypography.caption
                                    .copyWith(fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        children: [
                          RiskBadge(riskLevel: order.riskLevel),
                          const Spacer(),
                          StatusBadge(status: order.status),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 16),
            // Price and item weight
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (order.serviceFee > 0)
                      Text(
                        'Modal: ${CurrencyFormatter.format(order.basePrice)} • Jastip: ${CurrencyFormatter.format(order.serviceFee)}',
                        style: AppTypography.caption,
                      )
                    else
                      Text('Harga Barang', style: AppTypography.caption),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.format(order.totalItemPrice),
                      style: AppTypography.numericData
                          .copyWith(color: AppColors.primary),
                    ),
                    if (order.itemWeightKg != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Berat: ${order.itemWeightKg!.toString().replaceAll('.', ',')} kg',
                        style: AppTypography.caption,
                      ),
                    ],
                  ],
                ),
                if (onStatusChanged != null)
                  PopupMenuButton<String>(
                    tooltip: 'Ubah Status',
                    icon: const Icon(Icons.more_vert,
                        size: 20, color: AppColors.textSecondary),
                    onSelected: onStatusChanged,
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(
                          value: 'Pending', child: Text('Status: Pending')),
                      const PopupMenuItem(
                          value: 'Bought',
                          child: Text('Status: Dibeli (Bought)')),
                      const PopupMenuItem(
                          value: 'Out of Stock',
                          child: Text('Status: Habis (Out of Stock)')),
                      const PopupMenuItem(
                          value: 'Packed',
                          child: Text('Status: Dipacking (Packed)')),
                    ],
                  ),
              ],
            ),
            if (order.notes != null && order.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.notes_rounded,
                        size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        order.notes!,
                        style: AppTypography.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
