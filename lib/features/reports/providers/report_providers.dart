import 'package:event_rental_app/core/database/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/report_models.dart';
import '../services/report_service.dart';

final reportServiceProvider = Provider<ReportService>((ref) {
  return ReportService(ref.watch(databaseProvider));
});

enum ReportPeriodPreset { today, last7Days, last30Days, thisMonth, custom }

class ReportPeriod {
  const ReportPeriod({
    required this.startDate,
    required this.endDate,
    required this.preset,
  });

  factory ReportPeriod.forPreset(ReportPeriodPreset preset, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    return switch (preset) {
      ReportPeriodPreset.today => ReportPeriod(
        startDate: today,
        endDate: today,
        preset: preset,
      ),
      ReportPeriodPreset.last7Days => ReportPeriod(
        startDate: today.subtract(const Duration(days: 6)),
        endDate: today,
        preset: preset,
      ),
      ReportPeriodPreset.last30Days => ReportPeriod(
        startDate: today.subtract(const Duration(days: 29)),
        endDate: today,
        preset: preset,
      ),
      ReportPeriodPreset.thisMonth => ReportPeriod(
        startDate: DateTime(today.year, today.month, 1),
        endDate: today,
        preset: preset,
      ),
      ReportPeriodPreset.custom => ReportPeriod(
        startDate: DateTime(today.year, today.month, 1),
        endDate: today,
        preset: preset,
      ),
    };
  }

  final DateTime startDate;
  final DateTime endDate;
  final ReportPeriodPreset preset;
}

class ReportPeriodNotifier extends Notifier<ReportPeriod> {
  @override
  ReportPeriod build() => ReportPeriod.forPreset(ReportPeriodPreset.thisMonth);

  void setPreset(ReportPeriodPreset preset) {
    if (preset == ReportPeriodPreset.custom) {
      state = ReportPeriod(
        startDate: state.startDate,
        endDate: state.endDate,
        preset: ReportPeriodPreset.custom,
      );
      return;
    }
    state = ReportPeriod.forPreset(preset);
  }

  void setRange(DateTime startDate, DateTime endDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    state = ReportPeriod(
      startDate: start.isAfter(end) ? end : start,
      endDate: start.isAfter(end) ? start : end,
      preset: ReportPeriodPreset.custom,
    );
  }
}

final reportPeriodProvider =
    NotifierProvider<ReportPeriodNotifier, ReportPeriod>(
      ReportPeriodNotifier.new,
    );

class ReportGroupByNotifier extends Notifier<ReportGroupBy> {
  @override
  ReportGroupBy build() => ReportGroupBy.daily;

  void setGroupBy(ReportGroupBy groupBy) {
    state = groupBy;
  }
}

final reportGroupByProvider =
    NotifierProvider<ReportGroupByNotifier, ReportGroupBy>(
      ReportGroupByNotifier.new,
    );

final reportSummaryProvider = FutureProvider.autoDispose<RevenueSummary>((
  ref,
) async {
  final period = ref.watch(reportPeriodProvider);
  return ref
      .watch(reportServiceProvider)
      .getRevenueSummary(period.startDate, period.endDate);
});

final reportSeriesProvider =
    FutureProvider.autoDispose<List<RevenueSeriesPoint>>((ref) async {
      final period = ref.watch(reportPeriodProvider);
      final groupBy = ref.watch(reportGroupByProvider);
      return ref
          .watch(reportServiceProvider)
          .getRevenueSeries(period.startDate, period.endDate, groupBy);
    });

final popularItemsProvider =
    FutureProvider.autoDispose<List<PopularItemReport>>((ref) async {
      final period = ref.watch(reportPeriodProvider);
      return ref
          .watch(reportServiceProvider)
          .getMostRentedItems(period.startDate, period.endDate);
    });
