import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Selamat datang di EventRent',
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Fondasi aplikasi penyewaan tenda dan kursi acara sudah siap. '
          'Pilih modul untuk mulai bekerja.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        _ModuleCard(
          title: 'Inventaris',
          subtitle: 'Kelola barang, stok, harga sewa, dan harga ganti.',
          icon: Icons.inventory_2_outlined,
          onTap: () => context.go(AppRoutes.inventory),
        ),
        _ModuleCard(
          title: 'Pelanggan',
          subtitle: 'Kelola data pelanggan penyewaan.',
          icon: Icons.people_outline,
          onTap: () => context.go(AppRoutes.customers),
        ),
        _ModuleCard(
          title: 'Booking',
          subtitle: 'Buat booking dan cek ketersediaan stok per tanggal.',
          icon: Icons.event_available_outlined,
          onTap: () => context.go(AppRoutes.bookings),
        ),
        _ModuleCard(
          title: 'Pengembalian',
          subtitle: 'Catat barang kembali, rusak, hilang, dan denda.',
          icon: Icons.assignment_return_outlined,
          onTap: () => context.go(AppRoutes.returns),
        ),
        _ModuleCard(
          title: 'Laporan',
          subtitle: 'Lihat pendapatan sewa, denda, dan barang terlaris.',
          icon: Icons.bar_chart_outlined,
          onTap: () => context.go(AppRoutes.reports),
        ),
      ],
    );
  }
}

class ModulePlaceholderScreen extends StatelessWidget {
  const ModulePlaceholderScreen({
    super.key,
    required this.title,
    required this.description,
    required this.owner,
    required this.icon,
  });

  final String title;
  final String description;
  final String owner;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Chip(label: Text('Owner: $owner')),
          ],
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
