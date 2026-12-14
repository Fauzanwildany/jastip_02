import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/phone_formatter.dart';
import '../../../shared/models/customer_model.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import 'add_customer_dialog.dart';
import 'customer_controller.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key});

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  String _query = '';

  Future<void> _editCustomer(CustomerModel customer) async {
    await AddCustomerDialog.show(context, customerToEdit: customer);
  }

  Future<void> _deleteCustomer(CustomerModel customer) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Hapus Pelanggan?',
      message:
          'Data ${customer.name} akan dihapus. Pelanggan yang memiliki riwayat pesanan tidak dapat dihapus agar data pesanan tetap aman.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(customerRepositoryProvider).deleteCustomer(customer.id);
      ref.invalidate(allCustomersProvider);
      ref.invalidate(searchCustomerResultsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pelanggan berhasil dihapus.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _addCustomer() async {
    await AddCustomerDialog.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(allCustomersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Pelanggan'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCustomer,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Pelanggan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppSearchField(
              hint: 'Cari nama atau nomor telepon...',
              onSearch: (query) => setState(() => _query = query.toLowerCase()),
            ),
          ),
          Expanded(
            child: customersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Gagal memuat data pelanggan: $error'),
                ),
              ),
              data: (customers) {
                final filtered = customers.where((customer) {
                  return customer.name.toLowerCase().contains(_query) ||
                      customer.phoneNumber.contains(_query) ||
                      (customer.address?.toLowerCase().contains(_query) ??
                          false);
                }).toList();

                if (filtered.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.people_outline,
                    title: _query.isEmpty
                        ? 'Belum Ada Pelanggan'
                        : 'Pelanggan Tidak Ditemukan',
                    description: _query.isEmpty
                        ? 'Tambahkan data pelanggan atau pilih kontak dari HP.'
                        : 'Coba kata kunci nama, nomor telepon, atau alamat lain.',
                    actionLabel: _query.isEmpty ? 'Tambah Pelanggan' : null,
                    onAction: _query.isEmpty ? _addCustomer : null,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    await ref
                        .refresh(allCustomersProvider.future)
                        .then<void>((_) {});
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final customer = filtered[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.secondary,
                            child: Icon(Icons.person, color: AppColors.primary),
                          ),
                          title: Text(
                            customer.name,
                            style: AppTypography.titleMedium,
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              '${PhoneFormatter.toDisplayFormat(customer.phoneNumber)}\n'
                              '${customer.address?.isNotEmpty == true ? customer.address : 'Alamat belum diisi'}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            tooltip: 'Aksi pelanggan',
                            onSelected: (action) {
                              if (action == 'edit') {
                                _editCustomer(customer);
                              } else if (action == 'delete') {
                                _deleteCustomer(customer);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: ListTile(
                                  leading: Icon(Icons.edit_outlined),
                                  title: Text('Edit'),
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: ListTile(
                                  leading: Icon(
                                    Icons.delete_outline,
                                    color: AppColors.danger,
                                  ),
                                  title: Text('Hapus'),
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
