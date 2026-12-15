import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/order_model.dart';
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
}

class PaymentScreen extends StatefulWidget {
  final OrderModel order;
  const PaymentScreen({super.key, required this.order});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const _options = [
    _PaymentOption(
      id: 'QRIS',
      name: 'QRIS (Scan Barcode)',
      category: 'QRIS',
      accountNumber: 'ID102026000000001',
      accountOwner: 'B-serve Official',
      icon: Icons.qr_code_scanner,
    ),
    _PaymentOption(
      id: 'DANA',
      name: 'DANA',
      category: 'E-Wallet',
      accountNumber: '0811-0000-0001',
      accountOwner: 'B-serve Official',
      icon: Icons.account_balance_wallet,
    ),
    _PaymentOption(
      id: 'OVO',
      name: 'OVO',
      category: 'E-Wallet',
      accountNumber: '0811-0000-0001',
      accountOwner: 'B-serve Official',
      icon: Icons.account_balance_wallet,
    ),
    _PaymentOption(
      id: 'GoPay',
      name: 'GoPay',
      category: 'E-Wallet',
      accountNumber: '0811-0000-0001',
      accountOwner: 'B-serve Official',
      icon: Icons.account_balance_wallet,
    ),
    _PaymentOption(
      id: 'ShopeePay',
      name: 'ShopeePay',
      category: 'E-Wallet',
      accountNumber: '0811-0000-0001',
      accountOwner: 'B-serve Official',
      icon: Icons.account_balance_wallet,
    ),
    _PaymentOption(
      id: 'BCA VA',
      name: 'BCA Virtual Account',
      category: 'Bank',
      accountNumber: '8801081100000001',
      accountOwner: 'B-serve Indonesia',
      icon: Icons.account_balance,
    ),
    _PaymentOption(
      id: 'BRI VA',
      name: 'BRI Virtual Account (BRIVA)',
      category: 'Bank',
      accountNumber: '8881081100000001',
      accountOwner: 'B-serve Indonesia',
      icon: Icons.account_balance,
    ),
    _PaymentOption(
      id: 'Mandiri VA',
      name: 'Mandiri Virtual Account',
      category: 'Bank',
      accountNumber: '89508081100000001',
      accountOwner: 'B-serve Indonesia',
      icon: Icons.account_balance,
    ),
    _PaymentOption(
      id: 'BNI VA',
      name: 'BNI Virtual Account',
      category: 'Bank',
      accountNumber: '8277081100000001',
      accountOwner: 'B-serve Indonesia',
      icon: Icons.account_balance,
    ),
  ];

  String _selectedCategory = 'QRIS';
  String _selectedId = 'QRIS';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.order.paymentMethod;
    for (final opt in _options) {
      if (opt.id == existing) {
        _selectedCategory = opt.category;
        _selectedId = opt.id;
        break;
      }
    }
  }

  _PaymentOption get _selectedOption =>
      _options.firstWhere((o) => o.id == _selectedId, orElse: () => _options.first);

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
      await OrderService.instance.submitPayment(
        orderId: widget.order.id,
        method: _selectedOption.id,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pembayaran via ${_selectedOption.id} dikirim! Menunggu verifikasi Admin.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered =
        _options.where((o) => o.category == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Pembayaran Pesanan'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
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
                    const Text('Total Pembayaran', style: TextStyle(fontWeight: FontWeight.w500)),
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
            children: ['QRIS', 'E-Wallet', 'Bank'].map((cat) {
              final selected = _selectedCategory == cat;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Center(child: Text(cat)),
                    selected: selected,
                    selectedColor: AppColors.accent.withValues(alpha: 0.45),
                    onSelected: (_) {
                      final first = _options.firstWhere((o) => o.category == cat);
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
              color: _selectedId == opt.id
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : AppColors.field.withValues(alpha: 0.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: _selectedId == opt.id ? AppColors.primary : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Icon(opt.icon, color: Colors.white, size: 20),
                ),
                title: Text(opt.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${opt.accountOwner} • ${opt.accountNumber}'),
                trailing: Icon(
                  _selectedId == opt.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: AppColors.primary,
                ),
                onTap: () => setState(() => _selectedId = opt.id),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_selectedOption.category == 'QRIS') ...[
            QrPaymentTemplate(amount: widget.order.total),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.field.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Instruksi Pembayaran ${_selectedOption.name}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.dark),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedOption.category == 'Bank'
                                ? 'Nomor Virtual Account'
                                : 'Nomor ${_selectedOption.name}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                          ),
                          Text(
                            _selectedOption.accountNumber,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'a.n. ${_selectedOption.accountOwner}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () => _copy(_selectedOption.accountNumber),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Salin'),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Text(
                    '1. Buka aplikasi ${_selectedOption.name} Anda.\n'
                    '2. Transfer tepat sebesar ${Formatters.rupiah(widget.order.total)} ke nomor di atas.\n'
                    '3. Tekan tombol "Saya Sudah Bayar" di bawah agar Admin memverifikasi pesanan Anda.',
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Saya Sudah Bayar',
            onPressed: _confirmPayment,
            loading: _submitting,
          ),
        ],
      ),
    );
  }
}
