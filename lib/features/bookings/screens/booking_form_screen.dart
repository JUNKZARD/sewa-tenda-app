import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_dates.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../shared/models/booking_status.dart';
import '../../../shared/models/customer.dart';
import '../../../shared/models/rental_item.dart';
import '../../customers/providers/customer_providers.dart';
import '../../customers/screens/customer_form_screen.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/booking_providers.dart';
import '../services/booking_calculator.dart';
import '../services/booking_service.dart';
import '../widgets/booking_price_summary.dart';

class BookingFormScreen extends ConsumerStatefulWidget {
  const BookingFormScreen({super.key});

  @override
  ConsumerState<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends ConsumerState<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();

  int? _selectedCustomerId;
  late DateTime _startDate;
  late DateTime _endDate;
  final Map<int, int> _quantities = <int, int>{};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, now.day);
    _endDate = _startDate;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pickStartDate() async {
    final today = _today;
    final initial = _startDate.isBefore(today) ? today : _startDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: 'Pilih Tanggal Mulai Sewa',
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _startDate = picked;
      if (_endDate.isBefore(_startDate)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final today = _today;
    final initial = _endDate.isBefore(_startDate) ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _startDate,
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: 'Pilih Tanggal Selesai Sewa',
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _endDate = picked;
    });
  }

  Future<void> _addCustomer() async {
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CustomerFormScreen()),
    );
    if (saved == true && mounted) {
      ref.invalidate(bookingCustomersProvider);
      ref.invalidate(customerListProvider);
    }
  }

  void _setQuantity(int itemId, int quantity) {
    if (_quantities[itemId] == quantity && quantity > 0) {
      return;
    }
    if (quantity <= 0 && !_quantities.containsKey(itemId)) {
      return;
    }
    setState(() {
      if (quantity <= 0) {
        _quantities.remove(itemId);
      } else {
        _quantities[itemId] = quantity;
      }
    });
  }

  void _changeQuantity(int itemId, int delta) {
    _setQuantity(itemId, (_quantities[itemId] ?? 0) + delta);
  }

  _PricePreview _calculatePreview(List<RentalItem> catalog) {
    final selected = <RentalItem>[];
    for (final item in catalog) {
      if ((_quantities[item.id] ?? 0) > 0) {
        selected.add(item);
      }
    }
    if (selected.isEmpty) {
      return const _PricePreview.empty();
    }
    final days = calculateRentalDays(_startDate, _endDate);
    var subtotal = 0;
    for (final item in selected) {
      subtotal += calculateLineSubtotal(
        quantity: _quantities[item.id]!,
        dailyRentPrice: item.dailyRentPrice,
        rentalDays: days,
      );
    }
    final percent = calculateDiscountPercent(days);
    final discount = calculateDiscount(
      rentalSubtotal: subtotal,
      rentalDays: days,
    );
    final total = calculateRentalTotal(
      rentalSubtotal: subtotal,
      discountAmount: discount,
    );
    final deposit = calculateDeposit(total);
    return _PricePreview(
      days: days,
      subtotal: subtotal,
      discountPercent: percent,
      discountAmount: discount,
      total: total,
      deposit: deposit,
    );
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit(List<RentalItem> catalog) async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    if (_selectedCustomerId == null) {
      _showSnack('Pelanggan wajib dipilih.');
      return;
    }
    final selectedItems = catalog
        .where((item) => (_quantities[item.id] ?? 0) > 0)
        .toList(growable: false);
    if (selectedItems.isEmpty) {
      _showSnack('Pilih minimal satu barang untuk booking.');
      return;
    }

    final preview = _calculatePreview(catalog);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Booking'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Simpan booking untuk ${selectedItems.length} jenis barang '
                'selama ${preview.days} hari?',
              ),
              const SizedBox(height: 12),
              Text('Total sewa: ${formatRupiah(preview.total)}'),
              const SizedBox(height: 4),
              Text('Deposit: ${formatRupiah(preview.deposit)}'),
              const SizedBox(height: 8),
              Text(
                'Stok akan diperiksa untuk setiap tanggal dan setiap barang.',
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
            key: const ValueKey('booking-confirm-save-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Simpan Booking'),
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

    final service = ref.read(bookingServiceProvider);
    try {
      final booking = await service.createBooking(
        bookingCode: service.generateBookingCode(),
        customerId: _selectedCustomerId!,
        startDate: _startDate,
        endDate: _endDate,
        items: selectedItems
            .map(
              (item) => BookingItemInput(
                rentalItemId: item.id!,
                quantity: _quantities[item.id]!,
              ),
            )
            .toList(growable: false),
        notes: _notesController.text,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      ref.invalidate(bookingListProvider);
      ref.invalidate(dashboardStatsProvider);
      ref.invalidate(dashboardRecentBookingsProvider);
      final rejected = booking.status == BookingStatus.rejected;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(rejected ? 'Booking Ditolak' : 'Booking Berhasil'),
          content: Text(
            rejected
                ? (booking.rejectionReason ??
                      'Stok tidak mencukupi pada salah satu tanggal sewa.')
                : 'Booking ${booking.bookingCode} berhasil disimpan.\n\n'
                      'Total sewa: ${formatRupiah(booking.rentalTotal)}\n'
                      'Deposit: ${formatRupiah(booking.depositAmount)}',
          ),
          actions: [
            FilledButton(
              key: const ValueKey('booking-result-close-button'),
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
    } on BookingValidationException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      _showSnack(error.message);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
      });
      _showSnack('Gagal menyimpan booking: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customersAsync = ref.watch(bookingCustomersProvider);
    final catalogAsync = ref.watch(bookingCatalogProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Booking')),
      body: catalogAsync.when(
        loading: () => const AppLoadingView(message: 'Memuat data booking...'),
        error: (error, _) => AppErrorView(
          message: 'Gagal memuat data booking: $error',
          onRetry: () {
            ref.invalidate(bookingCatalogProvider);
            ref.invalidate(bookingCustomersProvider);
          },
        ),
        data: (catalog) => customersAsync.when(
          loading: () =>
              const AppLoadingView(message: 'Memuat data pelanggan...'),
          error: (error, _) => AppErrorView(
            message: 'Gagal memuat pelanggan: $error',
            onRetry: () => ref.invalidate(bookingCustomersProvider),
          ),
          data: (customers) => _buildForm(context, theme, customers, catalog),
        ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    ThemeData theme,
    List<Customer> customers,
    List<RentalItem> catalog,
  ) {
    final preview = _calculatePreview(catalog);
    final selectedIds = _quantities.keys.toSet();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text('Pelanggan', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (customers.isEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Belum ada pelanggan aktif.'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const ValueKey('booking-add-customer-button'),
                      onPressed: _addCustomer,
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Tambah Pelanggan'),
                    ),
                  ],
                ),
              ),
            )
          else
            DropdownButtonFormField<int>(
              key: const ValueKey('booking-customer-field'),
              initialValue: customers.any((c) => c.id == _selectedCustomerId)
                  ? _selectedCustomerId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pilih pelanggan *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: [
                for (final customer in customers)
                  DropdownMenuItem<int>(
                    value: customer.id,
                    child: Text(customer.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCustomerId = value;
                });
              },
              validator: (value) =>
                  value == null ? 'Pelanggan wajib dipilih.' : null,
            ),
          const SizedBox(height: 20),
          Text('Rentang Tanggal Sewa', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _DateSelector(
                  key: const ValueKey('booking-start-date'),
                  label: 'Tanggal Mulai',
                  date: _startDate,
                  onTap: _pickStartDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateSelector(
                  key: const ValueKey('booking-end-date'),
                  label: 'Tanggal Selesai',
                  date: _endDate,
                  onTap: _pickEndDate,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tanggal mulai dan tanggal selesai keduanya dihitung sebagai hari '
            'sewa (inklusif).',
            style: theme.textTheme.bodySmall,
          ),
          if (_quantities.isNotEmpty) ...[
            const SizedBox(height: 8),
            _ItemAvailabilitySummary(
              startDate: _startDate,
              endDate: _endDate,
              quantities: Map<int, int>.unmodifiable(_quantities),
              catalog: catalog,
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text('Pilih Barang', style: theme.textTheme.titleMedium),
              ),
              if (selectedIds.isNotEmpty)
                Text(
                  '${selectedIds.length} jenis dipilih',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (catalog.isEmpty)
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Belum ada barang aktif. Tambahkan barang di menu Inventaris.',
                ),
              ),
            )
          else
            for (final item in catalog)
              _CatalogItemCard(
                item: item,
                quantity: _quantities[item.id] ?? 0,
                startDate: _startDate,
                endDate: _endDate,
                onAdd: () => _changeQuantity(item.id!, 1),
                onIncrement: () => _changeQuantity(item.id!, 1),
                onDecrement: () => _changeQuantity(item.id!, -1),
                onQuantityChanged: (quantity) =>
                    _setQuantity(item.id!, quantity),
              ),
          const SizedBox(height: 16),
          TextFormField(
            key: const ValueKey('booking-notes-field'),
            controller: _notesController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: 'Contoh: pengambilan sore hari',
            ),
          ),
          const SizedBox(height: 20),
          BookingPriceSummary(
            durationDays: preview.days,
            rentalSubtotal: preview.subtotal,
            discountPercent: preview.discountPercent,
            discountAmount: preview.discountAmount,
            rentalTotal: preview.total,
            depositAmount: preview.deposit,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            key: const ValueKey('booking-save-button'),
            onPressed: _isSaving ? null : () => _submit(catalog),
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: const Text('Simpan Booking'),
          ),
        ],
      ),
    );
  }
}

class _PricePreview {
  const _PricePreview({
    required this.days,
    required this.subtotal,
    required this.discountPercent,
    required this.discountAmount,
    required this.total,
    required this.deposit,
  });

  const _PricePreview.empty()
    : days = 1,
      subtotal = 0,
      discountPercent = 0,
      discountAmount = 0,
      total = 0,
      deposit = 0;

  final int days;
  final int subtotal;
  final int discountPercent;
  final int discountAmount;
  final int total;
  final int deposit;
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(12),
        alignment: Alignment.centerLeft,
        backgroundColor: theme.colorScheme.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: theme.colorScheme.secondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  formatDateIdShort(date),
                  style: theme.textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CatalogItemCard extends ConsumerWidget {
  const _CatalogItemCard({
    required this.item,
    required this.quantity,
    required this.startDate,
    required this.endDate,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
    required this.onQuantityChanged,
  });

  final RentalItem item;
  final int quantity;
  final DateTime startDate;
  final DateTime endDate;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final ValueChanged<int> onQuantityChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = quantity > 0;
    final rangeAsync = ref.watch(
      bookingRangeAvailabilityProvider((
        itemId: item.id!,
        startDate: startDate,
        endDate: endDate,
      )),
    );

    var minAvailable = item.totalStock;
    var worstDate = normalizeDate(startDate);
    if (rangeAsync.hasValue) {
      final entries = rangeAsync.value!.entries;
      if (entries.isNotEmpty) {
        final worst = entries.reduce((a, b) => a.value <= b.value ? a : b);
        minAvailable = worst.value;
        worstDate = worst.key;
      }
    }
    final notEnough =
        selected && rangeAsync.hasValue && minAvailable < quantity;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.category_outlined,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: theme.textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        '${formatRupiah(item.dailyRentPrice)}/hari · '
                        'Stok ${item.totalStock}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (!selected)
                  FilledButton.tonalIcon(
                    key: ValueKey('booking-item-add-${item.id}'),
                    onPressed: onAdd,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah'),
                  ),
              ],
            ),
            if (selected) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Jumlah', style: theme.textTheme.bodySmall),
                  const SizedBox(width: 8),
                  Text(
                    '(bisa diketik langsung)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  _QuantityStepper(
                    itemId: item.id!,
                    quantity: quantity,
                    onDecrement: onDecrement,
                    onIncrement: onIncrement,
                    onChanged: onQuantityChanged,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (rangeAsync.isLoading)
                Text(
                  'Memeriksa ketersediaan stok...',
                  style: theme.textTheme.bodySmall,
                )
              else if (rangeAsync.hasError)
                Text(
                  'Ketersediaan belum dapat diperiksa.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                )
              else if (notEnough)
                Text(
                  'Stok tidak cukup: tersedia $minAvailable pada '
                  '${formatDateIdFromIso(worstDate)}, diminta $quantity.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                )
              else
                Text(
                  'Tersedia minimal $minAvailable unit pada seluruh tanggal sewa.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatefulWidget {
  const _QuantityStepper({
    required this.itemId,
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
    required this.onChanged,
  });

  final int itemId;
  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<int> onChanged;

  @override
  State<_QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<_QuantityStepper> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.quantity}');
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant _QuantityStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quantity != oldWidget.quantity) {
      final parsed = int.tryParse(_controller.text.trim());
      if (parsed != widget.quantity) {
        final text = widget.quantity > 0 ? '${widget.quantity}' : '';
        _controller.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      return;
    }
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null || parsed <= 0) {
      _controller.clear();
      widget.onChanged(0);
      return;
    }
    final normalized = '$parsed';
    if (_controller.text != normalized) {
      _controller.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
    widget.onChanged(parsed);
  }

  void _handleChanged(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null) {
      return;
    }
    widget.onChanged(parsed <= 0 ? 0 : parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: ValueKey('booking-item-dec-${widget.itemId}'),
          visualDensity: VisualDensity.compact,
          onPressed: widget.onDecrement,
          tooltip: 'Kurangi',
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 64,
          child: TextField(
            key: ValueKey('booking-item-qty-${widget.itemId}'),
            controller: _controller,
            focusNode: _focusNode,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            onChanged: _handleChanged,
            onSubmitted: (_) => _focusNode.unfocus(),
            onTapOutside: (_) => _focusNode.unfocus(),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        IconButton(
          key: ValueKey('booking-item-inc-${widget.itemId}'),
          visualDensity: VisualDensity.compact,
          onPressed: widget.onIncrement,
          tooltip: 'Tambah',
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

class _ItemAvailabilitySummary extends StatelessWidget {
  const _ItemAvailabilitySummary({
    required this.startDate,
    required this.endDate,
    required this.quantities,
    required this.catalog,
  });

  final DateTime startDate;
  final DateTime endDate;
  final Map<int, int> quantities;
  final List<RentalItem> catalog;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedItems = catalog
        .where((item) => (quantities[item.id] ?? 0) > 0)
        .toList(growable: false);
    if (selectedItems.isEmpty) {
      return const SizedBox.shrink();
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ketersediaan stok per barang',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            for (final item in selectedItems)
              _ItemAvailabilityRow(
                item: item,
                quantity: quantities[item.id]!,
                startDate: startDate,
                endDate: endDate,
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemAvailabilityRow extends ConsumerWidget {
  const _ItemAvailabilityRow({
    required this.item,
    required this.quantity,
    required this.startDate,
    required this.endDate,
  });

  final RentalItem item;
  final int quantity;
  final DateTime startDate;
  final DateTime endDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rangeAsync = ref.watch(
      bookingRangeAvailabilityProvider((
        itemId: item.id!,
        startDate: startDate,
        endDate: endDate,
      )),
    );
    final Widget trailing;
    if (rangeAsync.isLoading) {
      trailing = const SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else if (rangeAsync.hasError || rangeAsync.value!.isEmpty) {
      trailing = Text('-', style: theme.textTheme.bodySmall);
    } else {
      final worst = rangeAsync.value!.entries.reduce(
        (a, b) => a.value <= b.value ? a : b,
      );
      final okay = worst.value >= quantity;
      trailing = Text(
        okay
            ? 'Cukup (min ${worst.value})'
            : 'Kurang (${worst.value} < $quantity)',
        style: theme.textTheme.bodySmall?.copyWith(
          color: okay ? theme.colorScheme.primary : theme.colorScheme.error,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${item.name} × $quantity',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}
