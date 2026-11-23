import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';

/// Tab "Pesanan": daftar pesanan user.
class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key});

  Color _statusColor(String s) => switch (s) {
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OrderService.instance,
      builder: (context, _) {
        final orders = OrderService.instance.orders;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text('Pesanan Saya',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.dark)),
            ),
            Expanded(
              child: orders.isEmpty
                  ? const Center(child: Text('Belum ada pesanan'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: orders.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final o = orders[i];
                        return Container(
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
                                          color: _statusColor(o.status), fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(o.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 4),
                              Text('Deadline: ${o.deadline}'),
                              Text(Formatters.rupiah(o.total),
                                  style: const TextStyle(fontWeight: FontWeight.bold)),
                              if (o.status == 'Menunggu')
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => _confirmCancel(context, o),
                                    child: const Text('Batalkan'),
                                  ),
                                ),
                            ],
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
