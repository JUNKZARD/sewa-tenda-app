import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:event_rental_app/shared/models/rental_item.dart';
import 'package:event_rental_app/shared/models/stock_movement.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/inventory_service.dart';

final inventoryServiceProvider = Provider<InventoryService>((ref) {
  return InventoryService(ref.watch(databaseProvider));
});

class InventoryFilter {
  const InventoryFilter({this.query = '', this.category, this.isActive});

  final String query;
  final String? category;

  /// `null` = semua, `true` = aktif, `false` = arsip.
  final bool? isActive;
}

class InventoryFilterNotifier extends Notifier<InventoryFilter> {
  @override
  InventoryFilter build() => const InventoryFilter();

  void setQuery(String query) {
    state = InventoryFilter(
      query: query,
      category: state.category,
      isActive: state.isActive,
    );
  }

  void setCategory(String? category) {
    state = InventoryFilter(
      query: state.query,
      category: category,
      isActive: state.isActive,
    );
  }

  void setActiveFilter(bool? isActive) {
    state = InventoryFilter(
      query: state.query,
      category: state.category,
      isActive: isActive,
    );
  }

  void clear() {
    state = const InventoryFilter();
  }
}

final inventoryFilterProvider =
    NotifierProvider<InventoryFilterNotifier, InventoryFilter>(
      InventoryFilterNotifier.new,
    );

final inventoryListProvider = FutureProvider.autoDispose<List<RentalItem>>((
  ref,
) async {
  final filter = ref.watch(inventoryFilterProvider);
  final service = ref.watch(inventoryServiceProvider);
  return service.getRentalItems(
    query: filter.query,
    category: filter.category,
    isActive: filter.isActive,
  );
});

final inventoryCategoriesProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final service = ref.watch(inventoryServiceProvider);
  return service.getCategories();
});

final inventoryItemProvider = FutureProvider.autoDispose
    .family<RentalItem?, int>((ref, id) async {
      final service = ref.watch(inventoryServiceProvider);
      return service.getRentalItemById(id);
    });

final stockMovementsProvider = FutureProvider.autoDispose
    .family<List<StockMovement>, int>((ref, itemId) async {
      final service = ref.watch(inventoryServiceProvider);
      return service.getStockMovements(itemId);
    });
