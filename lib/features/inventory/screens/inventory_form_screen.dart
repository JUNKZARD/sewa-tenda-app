import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/rental_item.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/inventory_providers.dart';
import '../services/inventory_service.dart';

class InventoryFormScreen extends ConsumerStatefulWidget {
  const InventoryFormScreen({super.key, this.item});

  final RentalItem? item;

  @override
  ConsumerState<InventoryFormScreen> createState() =>
      _InventoryFormScreenState();
}

class _InventoryFormScreenState extends ConsumerState<InventoryFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _stockController;
  late final TextEditingController _dailyPriceController;
  late final TextEditingController _replacementPriceController;
  late final TextEditingController _descriptionController;

  bool _isSaving = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item?.name ?? '');
    _categoryController = TextEditingController(text: item?.category ?? '');
    _stockController = TextEditingController(
      text: item?.totalStock.toString() ?? '0',
    );
    _dailyPriceController = TextEditingController(
      text: item?.dailyRentPrice.toString() ?? '',
    );
    _replacementPriceController = TextEditingController(
      text: item?.replacementPrice.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _stockController.dispose();
    _dailyPriceController.dispose();
    _replacementPriceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Nama barang wajib diisi.';
    }
    return null;
  }

  String? _validateStock(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Stok wajib diisi.';
    }
    final stock = int.tryParse(text);
    if (stock == null) {
      return 'Stok harus berupa bilangan bulat.';
    }
    if (stock < 0) {
      return 'Stok tidak boleh negatif.';
    }
    return null;
  }

  String? _validatePrice(String? value, String label) {
    final text = (value ?? '').trim();
    if (text.isEmpty) {
      return '$label wajib diisi.';
    }
    final price = int.tryParse(text);
    if (price == null) {
      return '$label harus berupa bilangan bulat rupiah.';
    }
    if (price < 0) {
      return '$label tidak boleh negatif.';
    }
    return null;
  }

  void _invalidateInventory(int? itemId) {
    ref.invalidate(inventoryListProvider);
    ref.invalidate(inventoryCategoriesProvider);
    ref.invalidate(dashboardStatsProvider);
    ref.invalidate(dashboardRecentBookingsProvider);
    if (itemId != null) {
      ref.invalidate(inventoryItemProvider(itemId));
      ref.invalidate(stockMovementsProvider(itemId));
    }
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final service = ref.read(inventoryServiceProvider);
    try {
      if (_isEdit) {
        final itemId = widget.item!.id!;
        await service.updateRentalItem(
          id: itemId,
          name: _nameController.text,
          category: _categoryController.text,
          dailyRentPrice: int.parse(_dailyPriceController.text.trim()),
          replacementPrice: int.parse(_replacementPriceController.text.trim()),
          description: _descriptionController.text,
        );
        if (!mounted) {
          return;
        }
        _invalidateInventory(itemId);
      } else {
        await service.createRentalItem(
          name: _nameController.text,
          category: _categoryController.text,
          totalStock: int.parse(_stockController.text.trim()),
          dailyRentPrice: int.parse(_dailyPriceController.text.trim()),
          replacementPrice: int.parse(_replacementPriceController.text.trim()),
          description: _descriptionController.text,
        );
        if (!mounted) {
          return;
        }
        _invalidateInventory(null);
      }

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on InventoryValidationException catch (error) {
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menyimpan barang: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Barang' : 'Tambah Barang')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const ValueKey('inventory-name-field'),
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama barang *',
                hintText: 'Contoh: Kursi Plastik',
              ),
              validator: _validateName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('inventory-category-field'),
              controller: _categoryController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Kategori (opsional)',
                hintText: 'Contoh: Kursi',
              ),
            ),
            const SizedBox(height: 12),
            if (!_isEdit) ...[
              TextFormField(
                key: const ValueKey('inventory-stock-field'),
                controller: _stockController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Stok awal *',
                  hintText: 'Contoh: 300',
                ),
                validator: _validateStock,
              ),
            ] else ...[
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Stok saat ini: ${item!.totalStock}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Stok tidak diubah lewat form ini. Gunakan tombol '
                        'Sesuaikan Stok di halaman detail agar tercatat di '
                        'riwayat pergerakan stok.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('inventory-daily-price-field'),
              controller: _dailyPriceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Harga sewa per hari *',
                prefixText: 'Rp ',
                hintText: 'Contoh: 5000',
              ),
              validator: (value) => _validatePrice(value, 'Harga sewa'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('inventory-replacement-price-field'),
              controller: _replacementPriceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Harga ganti per barang *',
                prefixText: 'Rp ',
                hintText: 'Contoh: 35000',
              ),
              validator: (value) => _validatePrice(value, 'Harga ganti'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('inventory-description-field'),
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (opsional)',
                hintText: 'Catatan kondisi atau spesifikasi barang',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('inventory-save-button'),
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Barang'),
            ),
          ],
        ),
      ),
    );
  }
}
