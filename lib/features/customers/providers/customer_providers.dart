import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/shared/models/customer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/customer_service.dart';

final customerServiceProvider = Provider<CustomerService>((ref) {
  return CustomerService(ref.watch(databaseProvider));
});

class CustomerFilter {
  const CustomerFilter({this.query = '', this.isActive});

  final String query;

  /// `null` = semua, `true` = aktif, `false` = arsip.
  final bool? isActive;
}

class CustomerFilterNotifier extends Notifier<CustomerFilter> {
  @override
  CustomerFilter build() => const CustomerFilter();

  void setQuery(String query) {
    state = CustomerFilter(query: query, isActive: state.isActive);
  }

  void setActiveFilter(bool? isActive) {
    state = CustomerFilter(query: state.query, isActive: isActive);
  }

  void clear() {
    state = const CustomerFilter();
  }
}

final customerFilterProvider =
    NotifierProvider<CustomerFilterNotifier, CustomerFilter>(
      CustomerFilterNotifier.new,
    );

final customerListProvider = FutureProvider.autoDispose<List<Customer>>((
  ref,
) async {
  final filter = ref.watch(customerFilterProvider);
  final service = ref.watch(customerServiceProvider);
  return service.getCustomers(query: filter.query, isActive: filter.isActive);
});

final customerItemProvider = FutureProvider.autoDispose.family<Customer?, int>((
  ref,
  id,
) async {
  final service = ref.watch(customerServiceProvider);
  return service.getCustomerById(id);
});
