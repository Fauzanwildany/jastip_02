import '../../../core/errors/app_exceptions.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/models/customer_model.dart';

abstract class CustomerRepository {
  Future<List<CustomerModel>> searchCustomers(String query);
  Future<List<CustomerModel>> getAllCustomers();
  Future<CustomerModel?> getCustomerById(String id);
  Future<CustomerModel> createCustomer(CustomerModel customer);
  Future<CustomerModel> updateCustomer(CustomerModel customer);
  Future<void> deleteCustomer(String customerId);
}

class SupabaseCustomerRepository implements CustomerRepository {
  final SupabaseService _supabaseService;

  static final List<CustomerModel> _devCustomers = [
    CustomerModel(
      id: 'a0000000-0000-0000-0000-000000000001',
      name: 'Siti Aisyah',
      phoneNumber: '081234567890',
      address: 'Jl. Sudirman No. 45, Jakarta Selatan',
      shippingPreference: 'JNE YES',
      createdAt: DateTime.now(),
    ),
    CustomerModel(
      id: 'a0000000-0000-0000-0000-000000000002',
      name: 'Budi Santoso',
      phoneNumber: '085712345678',
      address: 'Jl. Riau No. 12, Bandung',
      shippingPreference: 'SiCepat BEST',
      createdAt: DateTime.now(),
    ),
    CustomerModel(
      id: 'a0000000-0000-0000-0000-000000000003',
      name: 'Zahra Amalia',
      phoneNumber: '087890123456',
      address: 'Pakuwon City Laguna Blok B-4, Surabaya',
      shippingPreference: 'J&T Express',
      createdAt: DateTime.now(),
    ),
    CustomerModel(
      id: 'a0000000-0000-0000-0000-000000000004',
      name: 'Dewi Sartika',
      phoneNumber: '081398765432',
      address: 'Jl. Kaliurang KM 5, Yogyakarta',
      shippingPreference: 'JNE Regular',
      createdAt: DateTime.now(),
    ),
    CustomerModel(
      id: 'a0000000-0000-0000-0000-000000000005',
      name: 'Kevin Wijaya',
      phoneNumber: '082155667788',
      address: 'Komplek Cemara Asri Blok G, Medan',
      shippingPreference: 'SiCepat Cargo',
      createdAt: DateTime.now(),
    ),
  ];

  SupabaseCustomerRepository({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService.instance;

  @override
  Future<List<CustomerModel>> searchCustomers(String query) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.length < 2) return [];

    if (!_supabaseService.isInitialized) {
      return _devCustomers.where((c) {
        return c.name.toLowerCase().contains(cleanQuery) ||
            c.phoneNumber.contains(cleanQuery);
      }).toList();
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('customers')
          .select()
          .or('name.ilike.%$cleanQuery%,phone_number.ilike.%$cleanQuery%')
          .limit(10);

      return (response as List)
          .map((row) => CustomerModel.fromMap(row))
          .toList();
    });
  }

  @override
  Future<List<CustomerModel>> getAllCustomers() async {
    if (!_supabaseService.isInitialized) {
      return List.unmodifiable(_devCustomers);
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('customers')
          .select()
          .order('name', ascending: true);

      return (response as List)
          .map((row) => CustomerModel.fromMap(row))
          .toList();
    });
  }

  @override
  Future<CustomerModel?> getCustomerById(String id) async {
    if (!_supabaseService.isInitialized) {
      final index = _devCustomers.indexWhere((c) => c.id == id);
      return index != -1 ? _devCustomers[index] : null;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('customers')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      return CustomerModel.fromMap(response);
    });
  }

  @override
  Future<CustomerModel> createCustomer(CustomerModel customer) async {
    if (customer.name.trim().isEmpty) {
      throw const ValidationException('Nama pelanggan wajib diisi.');
    }
    if (customer.phoneNumber.trim().isEmpty) {
      throw const ValidationException('Nomor WhatsApp wajib diisi.');
    }

    if (!_supabaseService.isInitialized) {
      final existing =
          _devCustomers.any((c) => c.phoneNumber == customer.phoneNumber);
      if (existing) {
        throw const DuplicateDataException(
            'Nomor WhatsApp ini sudah terdaftar.');
      }
      _devCustomers.insert(0, customer);
      return customer;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('customers')
          .insert(customer.toMap())
          .select()
          .single();

      return CustomerModel.fromMap(response);
    });
  }

  @override
  Future<CustomerModel> updateCustomer(CustomerModel customer) async {
    if (!_supabaseService.isInitialized) {
      final index = _devCustomers.indexWhere((c) => c.id == customer.id);
      if (index != -1) {
        _devCustomers[index] = customer;
        return customer;
      }
      throw const NotFoundException('Pelanggan tidak ditemukan.');
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('customers')
          .update(customer.toMap())
          .eq('id', customer.id)
          .select()
          .single();

      return CustomerModel.fromMap(response);
    });
  }

  @override
  Future<void> deleteCustomer(String customerId) async {
    if (!_supabaseService.isInitialized) {
      _devCustomers.removeWhere((customer) => customer.id == customerId);
      return;
    }

    return SupabaseService.safeCall(() async {
      final orders = await _supabaseService.client
          .from('orders')
          .select('id')
          .eq('customer_id', customerId)
          .limit(1);

      if ((orders as List).isNotEmpty) {
        throw const ValidationException(
          'Pelanggan tidak dapat dihapus karena memiliki riwayat pesanan.',
        );
      }

      await _supabaseService.client
          .from('customers')
          .delete()
          .eq('id', customerId);
    });
  }
}
