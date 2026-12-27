import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_state_widgets.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/customer_providers.dart';
import '../widgets/customer_card.dart';
import 'customer_detail_screen.dart';
import 'customer_form_screen.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  const CustomerListScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(customerFilterProvider).query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CustomerFormScreen()),
    );
    if (saved == true && mounted) {
      ref.invalidate(customerListProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
    }
  }

  Future<void> _openDetail(int id) async {
    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDetailScreen(customerId: id),
      ),
    );
    if (mounted) {
      ref.invalidate(customerListProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(customerFilterProvider);
    final customersAsync = ref.watch(customerListProvider);
    final notifier = ref.read(customerFilterProvider.notifier);

    final hasActiveFilter =
        filter.query.trim().isNotEmpty || filter.isActive != null;

    return Scaffold(
      appBar: widget.showAppBar ? AppBar(title: const Text('Pelanggan')) : null,
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('customer-add-fab'),
        onPressed: _openCreate,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Pelanggan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const ValueKey('customer-search-field'),
              controller: _searchController,
              onChanged: notifier.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama, telepon, atau alamat',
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
                    key: const ValueKey('customer-filter-all'),
                    label: const Text('Semua'),
                    selected: filter.isActive == null,
                    onSelected: (_) => notifier.setActiveFilter(null),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: const ValueKey('customer-filter-active'),
                    label: const Text('Aktif'),
                    selected: filter.isActive == true,
                    onSelected: (_) => notifier.setActiveFilter(true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    key: const ValueKey('customer-filter-archived'),
                    label: const Text('Arsip'),
                    selected: filter.isActive == false,
                    onSelected: (_) => notifier.setActiveFilter(false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: customersAsync.when(
              loading: () =>
                  const AppLoadingView(message: 'Memuat data pelanggan...'),
              error: (error, _) => AppErrorView(
                message: 'Gagal memuat pelanggan: $error',
                onRetry: () => ref.invalidate(customerListProvider),
              ),
              data: (customers) {
                if (customers.isEmpty) {
                  return AppEmptyView(
                    title: hasActiveFilter
                        ? 'Pelanggan tidak ditemukan'
                        : 'Belum ada pelanggan',
                    description: hasActiveFilter
                        ? 'Coba ubah kata kunci atau filter pencarian.'
                        : 'Tambahkan pelanggan untuk mulai mencatat booking.',
                    icon: Icons.people_outline,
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
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const Text('Tambah Pelanggan'),
                          ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(customerListProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: customers.length,
                    itemBuilder: (context, index) {
                      final customer = customers[index];
                      return CustomerCard(
                        customer: customer,
                        onTap: () => _openDetail(customer.id!),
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
