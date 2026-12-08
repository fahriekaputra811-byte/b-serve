import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../models/service_category.dart';
import '../../services/order_service.dart';
import '../payment/payment_screen.dart';
import 'order_form_screen.dart';

/// Tab "Pesanan": daftar pesanan user dengan filter status dan detail pesanan.
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  static const _filters = ['Semua', 'Menunggu', 'Diproses', 'Selesai', 'Dibatalkan'];
  String _selectedFilter = 'Semua';

  static Color statusColor(String s) => switch (s) {
        'Diproses' => Colors.orange,
        'Selesai' => Colors.green,
        'Dibatalkan' => Colors.red,
        _ => AppColors.primary,
      };

  Future<void> _confirmCancel(BuildContext context, OrderModel o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: Text('${o.service} (${o.package}) akan dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Tidak')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ya')),
        ],
      ),
    );
    if (ok == true) await OrderService.instance.cancel(o.id);
  }

  void _showOrderDetail(BuildContext context, OrderModel o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${o.service} • ${o.package}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor(o.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    o.status,
                    style: TextStyle(
                      color: statusColor(o.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('ID Pesanan: #${o.id}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            const SizedBox(height: 12),
            const Text('Deskripsi Kebutuhan', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(o.note),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Deadline: ${o.deadline}'),
                Text(
                  Formatters.rupiah(o.total),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.payments_outlined, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Pembayaran: ${o.paymentMethod} (${o.paymentStatus})',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Status Diproses & Selesai diperbarui oleh Admin setelah verifikasi pembayaran.',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (o.status == 'Menunggu' && o.paymentStatus == 'Belum Dibayar')
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => PaymentScreen(order: o)),
                      );
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text('Bayar Sekarang'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (o.status == 'Menunggu')
                  OutlinedButton(
                    onPressed: () async {
                      Navigator.pop(sheetCtx);
                      await _confirmCancel(context, o);
                    },
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Batalkan'),
                  ),
                if (o.status == 'Selesai' || o.status == 'Dibatalkan')
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      final cat = ServiceCategory.all.firstWhere(
                        (c) => c.name == o.service,
                        orElse: () => ServiceCategory.all.first,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => OrderFormScreen(category: cat)),
                      );
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Pesan Lagi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OrderService.instance,
      builder: (context, _) {
        final allOrders = OrderService.instance.orders;
        final orders = _selectedFilter == 'Semua'
            ? allOrders
            : allOrders.where((o) => o.status == _selectedFilter).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text('Pesanan Saya',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.dark)),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final f = _filters[i];
                  return ChoiceChip(
                    label: Text(f),
                    selected: _selectedFilter == f,
                    selectedColor: AppColors.accent.withValues(alpha: 0.4),
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: orders.isEmpty
                  ? Center(
                      child: Text(
                        _selectedFilter == 'Semua'
                            ? 'Belum ada pesanan'
                            : 'Tidak ada pesanan dengan status $_selectedFilter',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final o = orders[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showOrderDetail(context, o),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.field,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text('${o.service} • ${o.package}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold, color: AppColors.primary)),
                                    ),
                                    Text(o.status,
                                        style: TextStyle(
                                            color: statusColor(o.status), fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(o.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Deadline: ${o.deadline}'),
                                    Text(Formatters.rupiah(o.total),
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pembayaran: ${o.paymentMethod} • ${o.paymentStatus}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.dark),
                                ),
                                if (o.status == 'Menunggu')
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (o.paymentStatus == 'Belum Dibayar')
                                        TextButton(
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                                builder: (_) => PaymentScreen(order: o)),
                                          ),
                                          child: const Text('Bayar Sekarang'),
                                        ),
                                      TextButton(
                                        onPressed: () => _confirmCancel(context, o),
                                        child: const Text('Batalkan',
                                            style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
