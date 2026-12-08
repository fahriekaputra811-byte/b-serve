import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../services/order_service.dart';

/// Tab "Notifikasi": dibuat otomatis dari riwayat pesanan.
/// Nanti ganti dengan data dari server / push notification.
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  Color _statusColor(String status) => switch (status) {
        'Diproses' => Colors.orange,
        'Selesai' => Colors.green,
        'Dibatalkan' => Colors.red,
        _ => AppColors.primary,
      };

  IconData _statusIcon(String status) => switch (status) {
        'Diproses' => Icons.hourglass_top,
        'Selesai' => Icons.check_circle,
        'Dibatalkan' => Icons.cancel,
        _ => Icons.notifications,
      };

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
              child: Text('Notifikasi',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.dark)),
            ),
            Expanded(
              child: orders.isEmpty
                  ? const Center(child: Text('Belum ada notifikasi'))
                  : ListView.builder(
                      itemCount: orders.length,
                      itemBuilder: (_, i) {
                        final o = orders[i];
                        final color = _statusColor(o.status);
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color,
                            child: Icon(_statusIcon(o.status), color: Colors.white),
                          ),
                          title: Text('Pesanan ${o.service} ${o.status.toLowerCase()}'),
                          subtitle: Text(
                            'Paket ${o.package} • ${Formatters.rupiah(o.total)} • deadline ${o.deadline}',
                          ),
                          onTap: () => showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text('${o.service} (${o.package})'),
                              content: Text(
                                'Status: ${o.status}\n'
                                'Total: ${Formatters.rupiah(o.total)}\n'
                                'Deadline: ${o.deadline}\n\n'
                                'Catatan:\n${o.note}',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Tutup'),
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
