import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/models/stock_movement.dart';

class StockAdjustmentInput {
  const StockAdjustmentInput({
    required this.movementType,
    required this.quantityDelta,
    this.notes,
  });

  final StockMovementType movementType;
  final int quantityDelta;
  final String? notes;
}

Future<StockAdjustmentInput?> showStockAdjustmentDialog(
  BuildContext context, {
  required String itemName,
  required int currentStock,
}) {
  return showDialog<StockAdjustmentInput>(
    context: context,
    builder: (dialogContext) =>
        _StockAdjustmentDialog(itemName: itemName, currentStock: currentStock),
  );
}

class _StockAdjustmentDialog extends StatefulWidget {
  const _StockAdjustmentDialog({
    required this.itemName,
    required this.currentStock,
  });

  final String itemName;
  final int currentStock;

  @override
  State<_StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<_StockAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();
  StockMovementType _movementType = StockMovementType.restock;

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateQuantity(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Jumlah wajib diisi.';
    }
    final quantity = int.tryParse(text);
    if (quantity == null) {
      return 'Jumlah harus berupa bilangan bulat.';
    }
    if (quantity == 0) {
      return 'Jumlah tidak boleh nol.';
    }
    if (_movementType == StockMovementType.restock && quantity < 0) {
      return 'Restock harus bernilai positif.';
    }
    if (widget.currentStock + quantity < 0) {
      return 'Stok tidak boleh negatif.';
    }
    return null;
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    final quantity = int.parse(_quantityController.text.trim());
    final notes = _notesController.text.trim();
    Navigator.of(context).pop(
      StockAdjustmentInput(
        movementType: _movementType,
        quantityDelta: quantity,
        notes: notes.isEmpty ? null : notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCorrection = _movementType == StockMovementType.correction;

    return AlertDialog(
      title: const Text('Sesuaikan Stok'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.itemName} · stok saat ini ${widget.currentStock}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              SegmentedButton<StockMovementType>(
                key: const ValueKey('stock-adjust-type-control'),
                segments: const [
                  ButtonSegment<StockMovementType>(
                    value: StockMovementType.restock,
                    label: Text('Tambah Stok'),
                    icon: Icon(Icons.add_box_outlined),
                  ),
                  ButtonSegment<StockMovementType>(
                    value: StockMovementType.correction,
                    label: Text('Koreksi'),
                    icon: Icon(Icons.tune),
                  ),
                ],
                selected: <StockMovementType>{_movementType},
                onSelectionChanged: (selection) {
                  setState(() {
                    _movementType = selection.first;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('stock-adjust-quantity-field'),
                controller: _quantityController,
                keyboardType: TextInputType.numberWithOptions(
                  signed: isCorrection,
                ),
                inputFormatters: [
                  if (isCorrection)
                    FilteringTextInputFormatter.allow(RegExp(r'^-?\d*$'))
                  else
                    FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  labelText: isCorrection
                      ? 'Perubahan stok (+/-)'
                      : 'Jumlah tambahan',
                  hintText: isCorrection ? 'Contoh: -5 atau 10' : 'Contoh: 20',
                ),
                validator: _validateQuantity,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('stock-adjust-notes-field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const ValueKey('stock-adjust-save-button'),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
