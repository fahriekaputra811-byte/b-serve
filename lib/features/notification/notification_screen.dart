import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/order_service.dart';

/// Tab "Notifikasi": dibuat otomatis dari riwayat pesanan.
/// Nanti ganti dengan data dari server / push notification.
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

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
                        return ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.primary,
                            child: Icon(Icons.notifications, color: Colors.white),
                          ),
                          title: Text('Pesanan ${o.service} ${o.status.toLowerCase()}'),
                          subtitle: Text('Paket ${o.package} • deadline ${o.deadline}'),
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
