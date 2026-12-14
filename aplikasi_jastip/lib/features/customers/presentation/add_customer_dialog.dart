import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/phone_formatter.dart';
import '../../../core/services/phone_contacts_service.dart';
import '../../../shared/models/customer_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import 'customer_controller.dart';

class AddCustomerDialog extends ConsumerStatefulWidget {
  final String? initialName;
  final String? initialPhone;
  final CustomerModel? customerToEdit;

  const AddCustomerDialog({
    super.key,
    this.initialName,
    this.initialPhone,
    this.customerToEdit,
  });

  static Future<CustomerModel?> show(
    BuildContext context, {
    String? initialName,
    String? initialPhone,
    CustomerModel? customerToEdit,
  }) {
    return showDialog<CustomerModel>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AddCustomerDialog(
        initialName: initialName,
        initialPhone: initialPhone,
        customerToEdit: customerToEdit,
      ),
    );
  }

  @override
  ConsumerState<AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends ConsumerState<AddCustomerDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  String _shippingPreference = 'JNE Regular';
  bool _isLoading = false;

  final List<String> _shippingOptions = [
    'JNE Regular',
    'JNE YES',
    'SiCepat BEST',
    'SiCepat Regular',
    'J&T Express',
    'AnterAja',
    'Ambil Sendiri',
  ];

  @override
  void initState() {
    super.initState();
    final customer = widget.customerToEdit;
    _nameController = TextEditingController(
      text: customer?.name ?? widget.initialName ?? '',
    );
    _phoneController = TextEditingController(
      text: customer?.phoneNumber ?? widget.initialPhone ?? '',
    );
    _addressController = TextEditingController(text: customer?.address ?? '');
    _shippingPreference = customer?.shippingPreference ?? _shippingPreference;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(customerRepositoryProvider);
      final customer = CustomerModel(
        id: widget.customerToEdit?.id ?? const Uuid().v4(),
        name: _nameController.text.trim(),
        phoneNumber:
            PhoneFormatter.toWhatsAppFormat(_phoneController.text.trim()),
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        shippingPreference: _shippingPreference,
        createdAt: widget.customerToEdit?.createdAt ?? DateTime.now(),
      );

      final saved = widget.customerToEdit == null
          ? await repo.createCustomer(customer)
          : await repo.updateCustomer(customer);
      ref.invalidate(allCustomersProvider);
      ref.invalidate(searchCustomerResultsProvider);

      if (mounted) {
        Navigator.of(context).pop(saved);
      }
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
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectFromPhoneContacts() async {
    try {
      final contacts = await PhoneContactsService.getContacts();
      contacts.sort((a, b) => a.name.compareTo(b.name));

      if (!mounted) return;
      final selected = await showDialog<PhoneContactSuggestion>(
        context: context,
        builder: (context) => _PhoneContactPicker(contacts: contacts),
      );
      if (selected == null || !mounted) return;

      _nameController.text = selected.name.trim();
      _phoneController.text = selected.phoneNumber.trim();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is PlatformException &&
                    error.code == 'contacts_permission_denied'
                ? 'Izin kontak ditolak. Aktifkan izin kontak di pengaturan aplikasi.'
                : 'Tidak dapat membaca kontak HP: $error',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.customerToEdit != null;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLg),
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing
                          ? 'Edit Data Pelanggan'
                          : 'Tambah Pelanggan Baru',
                      style: AppTypography.headlineSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _selectFromPhoneContacts,
                  icon: const Icon(Icons.contacts_outlined),
                  label: const Text('Pilih dari kontak HP'),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Nama Lengkap',
                  hint: 'contoh: Siti Aisyah',
                  controller: _nameController,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Nomor WhatsApp',
                  hint: 'contoh: 0812-3456-7890',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  prefixIcon: const Icon(Icons.phone_iphone_rounded,
                      color: AppColors.textSecondary, size: 20),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Nomor WhatsApp wajib diisi';
                    }
                    if (!PhoneFormatter.isValidIndonesianPhone(v)) {
                      return 'Format nomor tidak valid (contoh: 081234567890)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Alamat Pengiriman',
                  hint: 'contoh: Jl. Sudirman No. 45, Jakarta Selatan',
                  controller: _addressController,
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                Text('Ekspedisi Pilihan', style: AppTypography.labelMedium),
                const SizedBox(height: AppDimensions.space2xs),
                DropdownButtonFormField<String>(
                  initialValue: _shippingPreference,
                  decoration: const InputDecoration(
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  items: _shippingOptions.map((opt) {
                    return DropdownMenuItem(
                        value: opt,
                        child: Text(opt, style: AppTypography.bodyMedium));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _shippingPreference = val);
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Batal',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: isEditing ? 'Simpan Perubahan' : 'Simpan',
                        isLoading: _isLoading,
                        onPressed: _saveCustomer,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneContactPicker extends StatefulWidget {
  final List<PhoneContactSuggestion> contacts;

  const _PhoneContactPicker({required this.contacts});

  @override
  State<_PhoneContactPicker> createState() => _PhoneContactPickerState();
}

class _PhoneContactPickerState extends State<_PhoneContactPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.toLowerCase();
    final contacts = widget.contacts.where((contact) {
      return contact.name.toLowerCase().contains(query) ||
          contact.phoneNumber.contains(query);
    }).toList();

    return AlertDialog(
      title: const Text('Pilih kontak HP'),
      content: SizedBox(
        width: double.maxFinite,
        height: 420,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari nama atau nomor telepon',
              ),
              onChanged: (value) => setState(() => _query = value.trim()),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: contacts.isEmpty
                  ? const Center(
                      child: Text('Tidak ada kontak dengan nomor telepon.'))
                  : ListView.builder(
                      itemCount: contacts.length,
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        return ListTile(
                          title: Text(contact.name),
                          subtitle: Text(contact.phoneNumber),
                          onTap: () => Navigator.of(context).pop(contact),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
