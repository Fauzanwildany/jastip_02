import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/customer_model.dart';
import '../data/customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return SupabaseCustomerRepository();
});

final allCustomersProvider = FutureProvider<List<CustomerModel>>((ref) async {
  final repo = ref.watch(customerRepositoryProvider);
  return repo.getAllCustomers();
});

final customerSearchQueryProvider = StateProvider<String>((ref) => '');

final searchCustomerResultsProvider = FutureProvider.family<List<CustomerModel>, String>((ref, query) async {
  if (query.trim().length < 2) return [];
  final repo = ref.watch(customerRepositoryProvider);
  return repo.searchCustomers(query);
});
