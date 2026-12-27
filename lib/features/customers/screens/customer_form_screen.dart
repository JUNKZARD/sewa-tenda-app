import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/customer.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../providers/customer_providers.dart';
import '../services/customer_service.dart';

class CustomerFormScreen extends ConsumerStatefulWidget {
  const CustomerFormScreen({super.key, this.customer});

  final Customer? customer;

  @override
  ConsumerState<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends ConsumerState<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;

  bool _isSaving = false;

  bool get _isEdit => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final customer = widget.customer;
    _nameController = TextEditingController(text: customer?.name ?? '');
    _phoneController = TextEditingController(text: customer?.phone ?? '');
    _addressController = TextEditingController(text: customer?.address ?? '');
    _notesController = TextEditingController(text: customer?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Nama pelanggan wajib diisi.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if ((value ?? '').trim().isEmpty) {
      return 'Nomor telepon wajib diisi.';
    }
    return null;
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final service = ref.read(customerServiceProvider);
    try {
      if (_isEdit) {
        final customerId = widget.customer!.id!;
        await service.updateCustomer(
          id: customerId,
          name: _nameController.text,
          phone: _phoneController.text,
          address: _addressController.text,
          notes: _notesController.text,
        );
        if (!mounted) {
          return;
        }
        ref.invalidate(customerListProvider);
        ref.invalidate(customerItemProvider(customerId));
        ref.invalidate(dashboardStatsProvider);
        ref.invalidate(dashboardRecentBookingsProvider);
      } else {
        await service.createCustomer(
          name: _nameController.text,
          phone: _phoneController.text,
          address: _addressController.text,
          notes: _notesController.text,
        );
        if (!mounted) {
          return;
        }
        ref.invalidate(customerListProvider);
        ref.invalidate(dashboardStatsProvider);
        ref.invalidate(dashboardRecentBookingsProvider);
      }

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on CustomerValidationException catch (error) {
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
        SnackBar(content: Text('Gagal menyimpan pelanggan: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Pelanggan' : 'Tambah Pelanggan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const ValueKey('customer-name-field'),
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nama pelanggan *',
                hintText: 'Contoh: Nadia Putri',
              ),
              validator: _validateName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('customer-phone-field'),
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nomor telepon *',
                hintText: 'Contoh: 081234567890',
              ),
              validator: _validatePhone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('customer-address-field'),
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alamat (opsional)',
                hintText: 'Alamat pelanggan',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('customer-notes-field'),
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Catatan tambahan pelanggan',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('customer-save-button'),
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Pelanggan'),
            ),
          ],
        ),
      ),
    );
  }
}
