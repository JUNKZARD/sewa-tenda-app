import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/booking.dart';
import '../../../shared/models/booking_item.dart';
import '../../bookings/providers/booking_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../inventory/providers/inventory_providers.dart';
import '../../reports/providers/report_providers.dart';
import '../providers/return_providers.dart';
import '../services/return_service.dart';

class ReturnFormScreen extends ConsumerWidget {
  const ReturnFormScreen({super.key, required this.bookingId});

  final int bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingAsync = ref.watch(bookingDetailProvider(bookingId));
    final itemsAsync = ref.watch(returnBookingItemsProvider(bookingId));

    return Scaffold(
      appBar: AppBar(title: const Text('Form Pengembalian')),
      body: bookingAsync.when(
        loading: () => const AppLoadingView(message: 'Memuat booking...'),
        error: (error, _) => AppErrorView(
          message: 'Gagal memuat booking: $error',
          onRetry: () => ref.invalidate(bookingDetailProvider(bookingId)),
        ),
        data: (booking) {
          if (booking == null) {
            return const AppEmptyView(
              title: 'Booking tidak ditemukan',
              description: 'Data booking tidak tersedia.',
              icon: Icons.search_off,
            );
          }
          return itemsAsync.when(
            loading: () => const AppLoadingView(message: 'Memuat barang...'),
            error: (error, _) => AppErrorView(
              message: 'Gagal memuat barang booking: $error',
              onRetry: () =>
                  ref.invalidate(returnBookingItemsProvider(bookingId)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const AppEmptyView(
                  title: 'Tidak ada barang booking',
                  description: 'Booking ini tidak memiliki item untuk kembali.',
                  icon: Icons.inventory_2_outlined,
                );
              }
              return _ReturnFormBody(booking: booking, items: items);
            },
          );
        },
      ),
    );
  }
}

class _ItemControllers {
  _ItemControllers({required int quantity})
    : good = TextEditingController(text: '$quantity'),
      damaged = TextEditingController(text: '0'),
      lost = TextEditingController(text: '0');

  final TextEditingController good;
  final TextEditingController damaged;
  final TextEditingController lost;

  void dispose() {
    good.dispose();
    damaged.dispose();
    lost.dispose();
  }
}

class _ReturnFormBody extends ConsumerStatefulWidget {
  const _ReturnFormBody({required this.booking, required this.items});

  final Booking booking;
  final List<BookingItem> items;

  @override
  ConsumerState<_ReturnFormBody> createState() => _ReturnFormBodyState();
}

class _ReturnFormBodyState extends ConsumerState<_ReturnFormBody> {
  final _notesController = TextEditingController();
  final Map<int, _ItemControllers> _controllers = <int, _ItemControllers>{};
  late DateTime _actualReturnDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = parseDateOnly(widget.booking.startDate);
    _actualReturnDate = todayDate.isBefore(start) ? start : todayDate;
    for (final item in widget.items) {
      final controllers = _ItemControllers(quantity: item.quantity);
      controllers.good.addListener(_onQuantityChanged);
      controllers.damaged.addListener(_onQuantityChanged);
      controllers.lost.addListener(_onQuantityChanged);
      _controllers[item.id!] = controllers;
    }
  }

  @override
  void dispose() {
    for (final controllers in _controllers.values) {
      controllers.dispose();
    }
    _notesController.dispose();
    super.dispose();
  }

  void _onQuantityChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  int? _parseInt(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) {
      return null;
    }
    return int.tryParse(text);
  }

  _ReturnPreview _preview() {
    var totalPenalty = 0;
    var allValid = true;
    String? firstError;
    for (final item in widget.items) {
      final controllers = _controllers[item.id!]!;
      final good = _parseInt(controllers.good);
      final damaged = _parseInt(controllers.damaged);
      final lost = _parseInt(controllers.lost);
      if (good == null || damaged == null || lost == null) {
        allValid = false;
        firstError ??= 'Kuantitas ${item.itemNameSnapshot} wajib diisi angka.';
        continue;
      }
      if (good < 0 || damaged < 0 || lost < 0) {
        allValid = false;
        firstError ??=
            'Kuantitas ${item.itemNameSnapshot} tidak boleh negatif.';
        continue;
      }
      final total = good + damaged + lost;
      if (total != item.quantity) {
        allValid = false;
        firstError ??=
            'Jumlah ${item.itemNameSnapshot} harus ${item.quantity} unit '
            '(saat ini $total).';
      }
      totalPenalty += (damaged + lost) * item.replacementPriceSnapshot;
    }
    return _ReturnPreview(
      isValid: allValid,
      errorMessage: firstError,
      totalPenalty: totalPenalty,
    );
  }

  Future<void> _pickReturnDate() async {
    final start = parseDateOnly(widget.booking.startDate);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDate = today.isBefore(start) ? start : today;
    final initial = _actualReturnDate.isAfter(lastDate)
        ? lastDate
        : _actualReturnDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(start) ? start : initial,
      firstDate: start,
      lastDate: lastDate,
      helpText: 'Pilih Tanggal Pengembalian',
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _actualReturnDate = picked;
    });
  }

  Future<void> _submit() async {
    final preview = _preview();
    if (!preview.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(preview.errorMessage ?? 'Data belum valid.')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pengembalian'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Simpan pengembalian booking ${widget.booking.bookingCode} '
                'tanggal ${formatDateIdShort(_actualReturnDate)}?',
              ),
              const SizedBox(height: 10),
              Text(
                'Total denda: ${formatRupiah(preview.totalPenalty)}',
                style: Theme.of(
                  dialogContext,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Setelah disimpan, status booking menjadi selesai dan tidak '
                'dapat dikembalikan dua kali.',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('return-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Simpan Pengembalian'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() {
      _isSaving = true;
    });

    final service = ref.read(returnServiceProvider);
    try {
      final record = await service.completeReturn(
        bookingId: widget.booking.id!,
        actualReturnDate: _actualReturnDate,
        items: widget.items
            .map((item) {
              final controllers = _controllers[item.id!]!;
              return ReturnItemInput(
                bookingItemId: item.id!,
                goodQuantity: _parseInt(controllers.good)!,
                damagedQuantity: _parseInt(controllers.damaged)!,
                lostQuantity: _parseInt(controllers.lost)!,
              );
            })
            .toList(growable: false),
        notes: _notesController.text,
      );
      final warnings = await service.getStockConflictWarnings(
        widget.booking.id!,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      ref.invalidate(returnableBookingsProvider);
      ref.invalidate(returnedBookingsProvider);
      ref.invalidate(bookingListProvider);
      ref.invalidate(bookingDetailProvider(widget.booking.id!));
      ref.invalidate(bookingItemsProvider(widget.booking.id!));
      ref.invalidate(inventoryListProvider);
      ref.invalidate(inventoryItemProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
      ref.invalidate(reportSummaryProvider);
      ref.invalidate(reportSeriesProvider);
      ref.invalidate(popularItemsProvider);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pengembalian Berhasil'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengembalian ${widget.booking.bookingCode} telah disimpan.',
                ),
                const SizedBox(height: 8),
                Text('Total denda: ${formatRupiah(record.damagePenaltyTotal)}'),
                if (warnings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Peringatan Konflik Stok',
                    style: Theme.of(dialogContext).textTheme.titleSmall
                        ?.copyWith(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                  ),
                  const SizedBox(height: 6),
                  for (final warning in warnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('• $warning'),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            FilledButton(
              key: const ValueKey('return-result-close-button'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on ReturnValidationException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan pengembalian: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _preview();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.booking.bookingCode,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Rentang sewa: '
                  '${formatDateIdFromIso(widget.booking.startDate)} – '
                  '${formatDateIdFromIso(widget.booking.endDate)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Tanggal Pengembalian', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('return-date-button'),
          onPressed: _isSaving ? null : _pickReturnDate,
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            backgroundColor: theme.colorScheme.surface,
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: 8),
              Text(
                formatDateIdLong(_actualReturnDate),
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Kondisi Barang', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final item in widget.items) _buildItemCard(theme, item),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 8),
                    Text('Ringkasan Denda', style: theme.textTheme.titleMedium),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Total denda',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      formatRupiah(preview.totalPenalty),
                      key: const ValueKey('return-penalty-total'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Denda dihitung dari harga ganti saat booking (snapshot). '
                  'Barang baik tidak menambah stok; barang rusak/hilang '
                  'mengurangi stok.',
                  style: theme.textTheme.bodySmall,
                ),
                if (!preview.isValid && preview.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    preview.errorMessage!,
                    key: const ValueKey('return-validation-error'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('return-notes-field'),
          controller: _notesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Catatan pengembalian (opsional)',
            hintText: 'Contoh: 2 kursi patah, 1 hilang',
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const ValueKey('return-save-button'),
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Simpan Pengembalian'),
        ),
      ],
    );
  }

  Widget _buildItemCard(ThemeData theme, BookingItem item) {
    final controllers = _controllers[item.id!]!;
    final good = _parseInt(controllers.good) ?? 0;
    final damaged = _parseInt(controllers.damaged) ?? 0;
    final lost = _parseInt(controllers.lost) ?? 0;
    final total = good + damaged + lost;
    final mismatch = total != item.quantity;
    final penalty = (damaged < 0 || lost < 0)
        ? 0
        : (damaged + lost) * item.replacementPriceSnapshot;

    return Card(
      key: ValueKey('return-item-card-${item.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.itemNameSnapshot,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  '${item.quantity} unit',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Harga ganti snapshot: '
              '${formatRupiah(item.replacementPriceSnapshot)}/unit',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuantityField(
                    key: ValueKey('return-good-${item.id}'),
                    label: 'Baik',
                    controller: controllers.good,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuantityField(
                    key: ValueKey('return-damaged-${item.id}'),
                    label: 'Rusak',
                    controller: controllers.damaged,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuantityField(
                    key: ValueKey('return-lost-${item.id}'),
                    label: 'Hilang',
                    controller: controllers.lost,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total kondisi: $total / ${item.quantity}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: mismatch
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'Denda ${formatRupiah(penalty)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField({
    super.key,
    required this.label,
    required this.controller,
  });

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      ),
    );
  }
}

class _ReturnPreview {
  const _ReturnPreview({
    required this.isValid,
    required this.errorMessage,
    required this.totalPenalty,
  });

  final bool isValid;
  final String? errorMessage;
  final int totalPenalty;
}
