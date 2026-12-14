import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/phone_formatter.dart';
import '../../../shared/models/customer_model.dart';
import '../../../shared/widgets/app_search_field.dart';
import 'add_customer_dialog.dart';
import 'customer_controller.dart';

class CustomerAutocompleteWidget extends ConsumerStatefulWidget {
  final CustomerModel? selectedCustomer;
  final ValueChanged<CustomerModel?> onCustomerSelected;

  const CustomerAutocompleteWidget({
    super.key,
    required this.selectedCustomer,
    required this.onCustomerSelected,
  });

  @override
  ConsumerState<CustomerAutocompleteWidget> createState() => _CustomerAutocompleteWidgetState();
}

class _CustomerAutocompleteWidgetState extends ConsumerState<CustomerAutocompleteWidget> {
  String _currentQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openAddCustomerModal() async {
    final newCust = await AddCustomerDialog.show(
      context,
      initialName: _currentQuery.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(_currentQuery)
          ? _currentQuery
          : null,
      initialPhone: _currentQuery.isNotEmpty && RegExp(r'^[0-9]+$').hasMatch(_currentQuery)
          ? _currentQuery
          : null,
    );

    if (newCust != null) {
      widget.onCustomerSelected(newCust);
      _searchController.clear();
      setState(() => _currentQuery = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedCustomer != null) {
      final cust = widget.selectedCustomer!;
      return Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cust.name, style: AppTypography.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        PhoneFormatter.toDisplayFormat(cust.phoneNumber),
                        style: AppTypography.bodySmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => widget.onCustomerSelected(null),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  child: const Text('Ganti'),
                ),
              ],
            ),
            if (cust.address != null || cust.shippingPreference != null) ...[
              const Divider(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${cust.shippingPreference ?? "Reguler"} • ${cust.address ?? "Belum ada alamat"}',
                      style: AppTypography.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    final searchAsync = ref.watch(searchCustomerResultsProvider(_currentQuery));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchField(
          controller: _searchController,
          hint: 'Ketik nama / WhatsApp pemesan...',
          onSearch: (query) => setState(() => _currentQuery = query),
        ),
        if (_currentQuery.trim().length >= 2) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppDimensions.borderRadiusMd,
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: searchAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text('Gagal memuat: $err', style: AppTypography.bodySmall),
              ),
              data: (customers) {
                if (customers.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Pelanggan "$_currentQuery" belum terdaftar.',
                          style: AppTypography.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _openAddCustomerModal,
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                          label: const Text('+ Tambah Pelanggan Baru'),
                          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: customers.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final customer = customers[index];
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                      title: Text(customer.name, style: AppTypography.titleMedium),
                      subtitle: Text(
                        PhoneFormatter.toDisplayFormat(customer.phoneNumber),
                        style: AppTypography.bodySmall,
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
                      onTap: () {
                        widget.onCustomerSelected(customer);
                        _searchController.clear();
                        setState(() => _currentQuery = '');
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
