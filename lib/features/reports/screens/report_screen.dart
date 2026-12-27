import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../models/report_models.dart';
import '../providers/report_providers.dart';
import '../widgets/revenue_chart.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(reportPeriodProvider);
    final groupBy = ref.watch(reportGroupByProvider);
    final summaryAsync = ref.watch(reportSummaryProvider);
    final seriesAsync = ref.watch(reportSeriesProvider);
    final popularAsync = ref.watch(popularItemsProvider);

    return Scaffold(
      appBar: showAppBar ? AppBar(title: const Text('Laporan')) : null,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(reportSummaryProvider);
          ref.invalidate(reportSeriesProvider);
          ref.invalidate(popularItemsProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            _PeriodSelector(period: period),
            const SizedBox(height: 16),
            summaryAsync.when(
              loading: () =>
                  const AppLoadingView(message: 'Memuat ringkasan...'),
              error: (error, _) => AppErrorView(
                message: 'Gagal memuat ringkasan: $error',
                onRetry: () => ref.invalidate(reportSummaryProvider),
              ),
              data: (summary) => _SummarySection(summary: summary),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Grafik Pendapatan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                SegmentedButton<ReportGroupBy>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: ReportGroupBy.daily,
                      label: Text('Harian'),
                    ),
                    ButtonSegment(
                      value: ReportGroupBy.monthly,
                      label: Text('Bulanan'),
                    ),
                  ],
                  selected: {groupBy},
                  onSelectionChanged: (selection) {
                    ref
                        .read(reportGroupByProvider.notifier)
                        .setGroupBy(selection.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: seriesAsync.when(
                  loading: () =>
                      const AppLoadingView(message: 'Memuat grafik...'),
                  error: (error, _) => AppErrorView(
                    message: 'Gagal memuat grafik: $error',
                    onRetry: () => ref.invalidate(reportSeriesProvider),
                  ),
                  data: (points) {
                    if (points.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: AppEmptyView(
                          title: 'Belum ada pendapatan pada periode ini',
                          description:
                              'Pendapatan diakui setelah booking selesai '
                              'dikembalikan pada periode terpilih.',
                          icon: Icons.bar_chart_outlined,
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total pendapatan per '
                          '${groupBy == ReportGroupBy.daily ? 'hari' : 'bulan'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        RevenueBarChart(points: points),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 16,
                          runSpacing: 4,
                          children: [
                            _LegendDot(
                              color: Theme.of(context).colorScheme.secondary,
                              label: 'Total = sewa + denda',
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Barang Paling Banyak Disewa',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: popularAsync.when(
                loading: () =>
                    const AppLoadingView(message: 'Memuat barang...'),
                error: (error, _) => AppErrorView(
                  message: 'Gagal memuat barang terlaris: $error',
                  onRetry: () => ref.invalidate(popularItemsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: AppEmptyView(
                        title: 'Belum ada barang disewa',
                        description:
                            'Barang terlaris dihitung dari booking yang sudah '
                            'dikembalikan pada periode ini.',
                        icon: Icons.inventory_2_outlined,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (var index = 0; index < items.length; index++) ...[
                        if (index > 0) const Divider(),
                        ListTile(
                          leading: CircleAvatar(
                            radius: 16,
                            child: Text('${index + 1}'),
                          ),
                          title: Text(items[index].itemName),
                          trailing: Text(
                            '${items[index].totalQuantity} unit',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodSelector extends ConsumerWidget {
  const _PeriodSelector({required this.period});

  final ReportPeriod period;

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: DateTimeRange(
        start: period.startDate,
        end: period.endDate,
      ),
      helpText: 'Pilih Periode Laporan',
    );
    if (picked != null) {
      ref
          .read(reportPeriodProvider.notifier)
          .setRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Periode Laporan', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in ReportPeriodPreset.values)
              ChoiceChip(
                key: ValueKey('report-preset-${preset.name}'),
                label: Text(switch (preset) {
                  ReportPeriodPreset.today => 'Hari Ini',
                  ReportPeriodPreset.last7Days => '7 Hari',
                  ReportPeriodPreset.last30Days => '30 Hari',
                  ReportPeriodPreset.thisMonth => 'Bulan Ini',
                  ReportPeriodPreset.custom => 'Pilih Tanggal',
                }),
                selected: period.preset == preset,
                onSelected: (_) {
                  if (preset == ReportPeriodPreset.custom) {
                    _pickCustomRange(context, ref);
                  } else {
                    ref.read(reportPeriodProvider.notifier).setPreset(preset);
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                Icons.date_range_outlined,
                size: 18,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${formatDateIdShort(period.startDate)} – '
                  '${formatDateIdShort(period.endDate)} (inklusif)',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({required this.summary});

  final RevenueSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ringkasan Pendapatan', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Pendapatan', style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(summary.totalRevenue),
                  key: const ValueKey('report-total-revenue'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Pendapatan Sewa',
                        value: formatRupiah(summary.rentalRevenue),
                        icon: Icons.home_work_outlined,
                        color: theme.colorScheme.secondary,
                        valueKey: const ValueKey('report-rental-revenue'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricTile(
                        label: 'Pendapatan Denda',
                        value: formatRupiah(summary.penaltyRevenue),
                        icon: Icons.warning_amber_outlined,
                        color: theme.colorScheme.error,
                        valueKey: const ValueKey('report-penalty-revenue'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        label: 'Booking Selesai',
                        value: '${summary.returnedBookingCount} booking',
                        icon: Icons.task_alt_outlined,
                        color: theme.colorScheme.primary,
                        valueKey: const ValueKey('report-returned-count'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Deposit merupakan bagian dari total sewa dan tidak '
                  'ditambahkan kembali ke pendapatan.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.valueKey,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            key: valueKey,
            style: theme.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
