import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/notification_model.dart';
import '../../models/order_model.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/order_service.dart';
import '../chat/chat_screen.dart';
import '../payment/payment_screen.dart';

/// Tab "Notifikasi": menampilkan riwayat notifikasi dinamis per user,
/// penanda belum dibaca, dan navigasi langsung ke Pembayaran / Pesanan / Chat saat diketuk.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String? _email;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final email = await AuthService.instance.currentEmail();
    await NotificationService.instance.load();
    await OrderService.instance.load();
    if (!mounted) return;
    setState(() => _email = email);
  }

  IconData _iconForType(String type) => switch (type) {
        'payment' => Icons.payments,
        'withdrawal' => Icons.account_balance_wallet,
        'dispute' => Icons.report_problem,
        'verification' => Icons.verified_user,
        'review' => Icons.star,
        _ => Icons.notifications,
      };

  Color _colorForType(String type) => switch (type) {
        'payment' => Colors.green,
        'withdrawal' => Colors.teal,
        'dispute' => Colors.deepOrange,
        'verification' => Colors.blue,
        'review' => Colors.amber.shade700,
        _ => AppColors.primary,
      };

  String _formatTime(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month} $hh:$mm';
  }

  OrderModel? _findOrder(String orderId) {
    for (final o in OrderService.instance.allOrders) {
      if (o.id == orderId) return o;
    }
    return null;
  }

  Future<void> _onTapNotification(AppNotificationModel n) async {
    await NotificationService.instance.markAsRead(n.id);
    if (!mounted) return;

    // Jika notifikasi terkait pesan chat
    if (n.title.startsWith('Pesan Baru dari') && n.relatedId.contains('@')) {
      final peerName = n.title.replaceFirst('Pesan Baru dari ', '').trim();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            peerEmail: n.relatedId,
            peerName: peerName.isEmpty ? n.relatedId : peerName,
          ),
        ),
      );
      return;
    }

    // Jika notifikasi terkait pesanan / pembayaran
    final order = _findOrder(n.relatedId);
    if (order != null) {
      if (order.status == 'Menunggu' &&
          (order.paymentStatus == 'Belum Dibayar' ||
              order.paymentStatus == 'Menunggu Verifikasi')) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PaymentScreen(order: order)),
        );
        return;
      }

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('${order.service} (${order.package})'),
          content: Text(
            'Status: ${order.status}\n'
            'Pembayaran: ${order.paymentMethod} (${order.paymentStatus})\n'
            'Total: ${Formatters.rupiah(order.total)}\n'
            'Deadline: ${order.deadline}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: NotificationService.instance,
      builder: (context, _) {
        final email = _email ?? '';
        final items = email.isEmpty
            ? const <AppNotificationModel>[]
            : NotificationService.instance.forUser(email);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Notifikasi',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                  if (items.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          NotificationService.instance.markAllAsRead(email),
                      child: const Text('Tandai semua dibaca'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('Belum ada notifikasi'))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final n = items[i];
                        final color = _colorForType(n.type);
                        return ListTile(
                          tileColor: n.isRead
                              ? null
                              : AppColors.primary.withValues(alpha: 0.06),
                          leading: CircleAvatar(
                            backgroundColor: color,
                            child: Icon(_iconForType(n.type), color: Colors.white),
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.normal : FontWeight.bold,
                            ),
                          ),
                          subtitle: Text('${n.message}\n${_formatTime(n.createdAt)}'),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!n.isRead)
                                const Padding(
                                  padding: EdgeInsets.only(right: 6),
                                  child: Icon(Icons.circle, size: 10, color: AppColors.primary),
                                ),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                          onTap: () => _onTapNotification(n),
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
