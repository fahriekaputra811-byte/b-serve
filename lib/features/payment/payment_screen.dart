import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/order_model.dart';
import '../../services/app_config_service.dart';
import '../../services/order_service.dart';
import 'widgets/qr_payment_template.dart';

class _PaymentOption {
  final String id;
  final String name;
  final String category; // QRIS | E-Wallet | Bank
  final String accountNumber;
  final String accountOwner;
  final IconData icon;

  const _PaymentOption({
    required this.id,
    required this.name,
    required this.category,
    required this.accountNumber,
    required this.accountOwner,
    required this.icon,
  });

  factory _PaymentOption.fromConfig(PaymentMethodConfig c) => _PaymentOption(
        id: c.id,
        name: c.name,
        category: c.category,
        accountNumber: c.accountNumber,
        accountOwner: c.accountOwner,
        icon: switch (c.category) {
          'QRIS' => Icons.qr_code_scanner,
          'Bank' => Icons.account_balance,
          _ => Icons.account_balance_wallet,
        },
      );
}

class PaymentScreen extends StatefulWidget {
  final OrderModel order;
  const PaymentScreen({super.key, required this.order});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _selectedCategory = 'QRIS';
  String _selectedId = 'QRIS';
  bool _submitting = false;

  List<_PaymentOption> get _enabledOptions => AppConfigService
      .instance.config.paymentMethods
      .where((m) => m.enabled)
      .map(_PaymentOption.fromConfig)
      .toList();

  @override
  void initState() {
    super.initState();
    AppConfigService.instance.load();
    final options = _enabledOptions;
    if (options.isNotEmpty) {
      final existing = widget.order.paymentMethod;
      final matched = options.where((o) => o.id == existing).toList();
      final chosen = matched.isNotEmpty ? matched.first : options.first;
      _selectedCategory = chosen.category;
      _selectedId = chosen.id;
    }
  }

  _PaymentOption get _selectedOption {
    final opts = _enabledOptions;
    if (opts.isEmpty) {
      return _PaymentOption.fromConfig(defaultPaymentMethods.first);
    }
    return opts.firstWhere((o) => o.id == _selectedId, orElse: () => opts.first);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Disalin: $text')),
    );
  }

  Future<void> _confirmPayment() async {
    setState(() => _submitting = true);
    try {
      final result = await OrderService.instance.processAutomaticPayment(
        orderId: widget.order.id,
        method: _selectedOption.id,
      );
      if (!mounted) return;
      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.green.shade700,
            content: Text(result.message),
          ),
        );
        Navigator.pop(context, true);
      } else {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.error_outline, color: Colors.red),
                SizedBox(width: 8),
                Expanded(child: Text('Pembayaran Belum Masuk')),
              ],
            ),
            content: Text(result.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppConfigService.instance,
      builder: (context, _) {
        final opts = _enabledOptions;
        final categories = ['QRIS', 'E-Wallet', 'Bank']
            .where((cat) => opts.any((o) => o.category == cat))
            .toList();
        if (categories.isNotEmpty && !categories.contains(_selectedCategory)) {
          _selectedCategory = categories.first;
        }
        final filtered =
            opts.where((o) => o.category == _selectedCategory).toList();
        final activeOption = _selectedOption;
        final qrisImageData = AppConfigService.instance.config.qrisImageData;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text('Pembayaran Pesanan'),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          body: opts.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Metode pembayaran sedang dinonaktifkan oleh Admin. Silakan coba lagi nanti.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${widget.order.service} • ${widget.order.package}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('ID Pesanan: #${widget.order.id}'),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Pembayaran',
                                  style: TextStyle(fontWeight: FontWeight.w500)),
                              Text(
                                Formatters.rupiah(widget.order.total),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Pilih Jenis Pembayaran',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: categories.map((cat) {
                        final selected = _selectedCategory == cat;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              label: Center(child: Text(cat)),
                              selected: selected,
                              selectedColor: AppColors.accent.withValues(alpha: 0.45),
                              onSelected: (_) {
                                final first = opts.firstWhere((o) => o.category == cat);
                                setState(() {
                                  _selectedCategory = cat;
                                  _selectedId = first.id;
                                });
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    ...filtered.map(
                      (opt) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        color: activeOption.id == opt.id
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : AppColors.field.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: activeOption.id == opt.id
                                ? AppColors.primary
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(opt.icon, color: Colors.white, size: 20),
                          ),
                          title: Text(opt.name,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${opt.accountOwner} • ${opt.accountNumber}'),
                          trailing: Icon(
                            activeOption.id == opt.id
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: AppColors.primary,
                          ),
                          onTap: () => setState(() => _selectedId = opt.id),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (activeOption.category == 'QRIS') ...[
                      QrPaymentTemplate(
                        amount: widget.order.total,
                        merchantName: '${activeOption.accountOwner} (QRIS)',
                        nmid: activeOption.accountNumber,
                        imageData: qrisImageData,
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.field.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Instruksi Pembayaran ${activeOption.name}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.dark),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activeOption.category == 'Bank'
                                          ? 'Nomor Virtual Account'
                                          : 'Nomor ${activeOption.name}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700),
                                    ),
                                    Text(
                                      activeOption.accountNumber,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Text(
                                      'a.n. ${activeOption.accountOwner}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                                TextButton.icon(
                                  onPressed: () => _copy(activeOption.accountNumber),
                                  icon: const Icon(Icons.copy, size: 18),
                                  label: const Text('Salin'),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            Text(
                              '1. Buka aplikasi ${activeOption.name} Anda.\n'
                              '2. Transfer tepat sebesar ${Formatters.rupiah(widget.order.total)} ke nomor di atas.\n'
                              '3. Tekan tombol "Bayar & Cek Otomatis" di bawah. Jika dana masuk, pesanan otomatis Lunas dan langsung diteruskan ke Penjual.',
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: 'Bayar & Cek Otomatis',
                      onPressed: _confirmPayment,
                      loading: _submitting,
                    ),
                  ],
                ),
        );
      },
    );
  }
}
