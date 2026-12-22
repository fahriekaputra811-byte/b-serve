import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/order_model.dart';
import '../../models/service_category.dart';
import '../../services/order_service.dart';
import '../payment/payment_screen.dart';

/// Halaman form pemesanan jasa.
class OrderFormScreen extends StatefulWidget {
  final ServiceCategory category;
  final String serviceId;
  final String sellerId;
  final String sellerName;

  const OrderFormScreen({
    super.key,
    required this.category,
    this.serviceId = '',
    this.sellerId = '',
    this.sellerName = 'B-serve Official',
  });
  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  // nama paket -> pengali harga
  static const _packages = {'Basic': 1, 'Standard': 2, 'Premium': 4};
  static const _packageDetails = {
    'Basic': '1x revisi • Estimasi pengerjaan standar',
    'Standard': '3x revisi • File master & prioritas menengah',
    'Premium': 'Revisi sepuasnya • File lengkap & prioritas utama',
  };

  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  String _package = 'Basic';
  DateTime? _deadline;
  bool _loading = false;

  int get _total => widget.category.basePrice * _packages[_package]!;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 3)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    if (widget.sellerId.trim().isEmpty && widget.serviceId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada penjual untuk jasa ini. Pesanan tidak dapat dibuat.'),
        ),
      );
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_deadline == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pilih tanggal deadline')));
      return;
    }
    setState(() => _loading = true);
    try {
      final created = await OrderService.instance.add(OrderModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        serviceId: widget.serviceId,
        service: widget.category.name,
        package: _package,
        note: _note.text.trim(),
        deadline: Formatters.date(_deadline!),
        total: _total,
        sellerId: widget.sellerId,
        sellerName: widget.sellerName,
      ));
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => PaymentScreen(order: created)),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Pesan ${widget.category.name}'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pilih Paket', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _packages.keys
                    .map((p) => ChoiceChip(
                          label: Text(
                              '$p • ${Formatters.rupiah(widget.category.basePrice * _packages[p]!)}'),
                          selected: _package == p,
                          selectedColor: AppColors.accent,
                          onSelected: (_) => setState(() => _package = p),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              Text(
                _packageDetails[_package] ?? '',
                style: const TextStyle(fontSize: 12, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text('Deskripsi Kebutuhan', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _note,
                maxLines: 4,
                validator: (v) => (v == null || v.trim().length < 10)
                    ? 'Jelaskan kebutuhanmu minimal 10 karakter'
                    : null,
                decoration: InputDecoration(
                  hintText: 'Contoh: logo minimalis untuk toko kopi...',
                  filled: true,
                  fillColor: AppColors.field,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Deadline', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(_deadline == null
                    ? 'Pilih tanggal'
                    : Formatters.date(_deadline!)),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(fontSize: 18)),
                  Text(Formatters.rupiah(_total),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Buat Pesanan', onPressed: _submit, loading: _loading),
            ],
          ),
        ),
      ),
    );
  }
}
