import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_state_widgets.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/inventory_providers.dart';
import '../widgets/inventory_item_card.dart';
import 'inventory_detail_screen.dart';
import 'inventory_form_screen.dart';

class InventoryListScreen extends ConsumerStatefulWidget {
  const InventoryListScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  ConsumerState<InventoryListScreen> createState() =>
      _InventoryListScreenState();
}

class _InventoryListScreenState extends ConsumerState<InventoryListScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(inventoryFilterProvider).query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const InventoryFormScreen()),
    );
    if (saved == true && mounted) {
      ref.invalidate(inventoryListProvider);
      ref.invalidate(inventoryCategoriesProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
    }
  }

  Future<void> _openDetail(int id) async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => InventoryDetailScreen(itemId: id),
      ),
    );
    if (mounted) {
      ref.invalidate(inventoryListProvider);
      ref.invalidate(inventoryCategoriesProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(inventoryFilterProvider);
    final itemsAsync = ref.watch(inventoryListProvider);
    final categoriesAsync = ref.watch(inventoryCategoriesProvider);
    final notifier = ref.read(inventoryFilterProvider.notifier);

    final hasActiveFilter =
        filter.query.trim().isNotEmpty ||
        filter.category != null ||
        filter.isActive != null;

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: const Text('Inventaris'))
          : null,
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('inventory-add-fab'),
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Barang'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const ValueKey('inventory-search-field'),
              controller: _searchController,
              onChanged: notifier.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama, kategori, atau deskripsi',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filter.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          notifier.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(
                    key: const ValueKey('inventory-filter-all'),
                    label: const Text('Semua'),
                    selected: filter.isActive == null,
                    onSelected: (_) => notifier.setActiveFilter(null),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: const ValueKey('inventory-filter-active'),
                    label: const Text('Aktif'),
                    selected: filter.isActive == true,
                    onSelected: (_) => notifier.setActiveFilter(true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: const ValueKey('inventory-filter-archived'),
                    label: const Text('Arsip'),
                    selected: filter.isActive == false,
                    onSelected: (_) => notifier.setActiveFilter(false),
                  ),
                ],
              ),
            ),
          ),
          categoriesAsync.when(
            data: (categories) {
              if (categories.isEmpty) {
                return const SizedBox.shrink();
              }
              return SizedBox(
                height: 52,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      ChoiceChip(
                        key: const ValueKey('inventory-category-all'),
                        label: const Text('Semua Kategori'),
                        selected: filter.category == null,
                        onSelected: (_) => notifier.setCategory(null),
                      ),
                      for (final category in categories) ...[
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text(category),
                          selected: filter.category == category,
                          onSelected: (_) => notifier.setCategory(category),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: itemsAsync.when(
              loading: () =>
                  const AppLoadingView(message: 'Memuat data inventaris...'),
              error: (error, _) => AppErrorView(
                message: 'Gagal memuat inventaris: $error',
                onRetry: () {
                  ref.invalidate(inventoryListProvider);
                  ref.invalidate(inventoryCategoriesProvider);
                },
              ),
              data: (items) {
                if (items.isEmpty) {
                  return AppEmptyView(
                    title: hasActiveFilter
                        ? 'Barang tidak ditemukan'
                        : 'Belum ada barang',
                    description: hasActiveFilter
                        ? 'Coba ubah kata kunci atau filter pencarian.'
                        : 'Tambahkan barang inventaris untuk mulai mencatat stok.',
                    icon: Icons.inventory_2_outlined,
                    action: hasActiveFilter
                        ? OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              notifier.clear();
                            },
                            child: const Text('Reset Filter'),
                          )
                        : FilledButton.icon(
                            onPressed: _openCreate,
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Barang'),
                          ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(inventoryListProvider);
                    ref.invalidate(inventoryCategoriesProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return InventoryItemCard(
                        item: item,
                        onTap: () => _openDetail(item.id!),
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
