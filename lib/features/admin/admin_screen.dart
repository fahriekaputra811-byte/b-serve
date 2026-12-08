import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_model.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';

/// Dashboard khusus Admin untuk mengelola seluruh pesanan, verifikasi pembayaran,
/// dan menyetujui pendaftaran penjual.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;
  String _orderFilter = 'Semua';
  List<Map<String, String>> _users = [];

  static const _filters = ['Semua', 'Menunggu', 'Diproses', 'Selesai', 'Dibatalkan'];

  @override
  void initState() {
    super.initState();
    OrderService.instance.load();
    _loadUsers();
    AuthService.instance.addListener(_loadUsers);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_loadUsers);
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final list = await AuthService.instance.allUsers();
    if (!mounted) return;
    setState(() => _users = list);
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar dari Admin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.instance.logout();
    OrderService.instance.clear();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  Color _statusColor(String s) => switch (s) {
        'Diproses' => Colors.orange,
        'Selesai' => Colors.green,
        'Dibatalkan' => Colors.red,
        _ => AppColors.primary,
      };

  Color _paymentColor(String s) => switch (s) {
        'Lunas' => Colors.green,
        'Menunggu Verifikasi' => Colors.orange,
        _ => Colors.red,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OrderService.instance,
      builder: (context, _) {
        final allOrders = OrderService.instance.allOrders;
        final pendingBadge = OrderService.instance.totalPendingAdminCount;

        return Scaffold(
          backgroundColor: const Color(0xFFF6F6FB),
          appBar: AppBar(
            backgroundColor: AppColors.dark,
            foregroundColor: Colors.white,
            title: const Row(
              children: [
                Icon(Icons.admin_panel_settings, size: 22),
                SizedBox(width: 8),
                Text('Admin Panel • B-serve'),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Logout Admin',
                icon: const Icon(Icons.logout),
                onPressed: _logout,
              ),
            ],
          ),
          body: IndexedStack(
            index: _tab,
            children: [
              _buildOverviewTab(allOrders),
              _buildOrdersTab(allOrders),
              _buildUsersTab(),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            backgroundColor: AppColors.dark,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white60,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.dashboard),
                label: 'Ringkasan',
              ),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: pendingBadge > 0,
                  label: Text('$pendingBadge'),
                  child: const Icon(Icons.receipt_long),
                ),
                label: 'Kelola Pesanan',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.storefront),
                label: 'Penjual & User',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab(List<OrderModel> orders) {
    final lunasOrders = orders.where((o) => o.paymentStatus == 'Lunas').toList();
    final lunasTotal = lunasOrders.fold<int>(0, (sum, o) => sum + o.total);
    final totalAdminFee = lunasOrders.fold<int>(0, (sum, o) => sum + o.adminFee);
    final totalSellerPool =
        lunasOrders.fold<int>(0, (sum, o) => sum + o.sellerAmount);

    final menungguVerif =
        orders.where((o) => o.paymentStatus == 'Menunggu Verifikasi').length;
    final diproses = orders.where((o) => o.status == 'Diproses').length;
    final selesai = orders.where((o) => o.status == 'Selesai').length;
    final pendingSellers = _users
        .where((u) => u['role'] == 'seller' && u['sellerStatus'] == 'pending')
        .length;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.dark, AppColors.primary],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Komisi Platform Admin (10%)',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                Formatters.rupiah(totalAdminFee),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Gross Lunas: ${Formatters.rupiah(lunasTotal)} • Bagian Seller (90%): ${Formatters.rupiah(totalSellerPool)}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                'Antrean verifikasi bayar: $menungguVerif • Pengajuan penjual: $pendingSellers',
                style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _MetricCard('Perlu Verifikasi', '$menungguVerif', Icons.verified_user, AppColors.primary),
            _MetricCard('Dikerjakan Seller', '$diproses', Icons.sync, Colors.orange),
            _MetricCard('Selesai & Cair', '$selesai', Icons.check_circle, Colors.green),
            _MetricCard('Total Akun', '${_users.length}', Icons.people, AppColors.dark),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Antrean Verifikasi Pembayaran',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Admin memverifikasi dana masuk, memotong komisi 10%, lalu meneruskan pesanan ke Penjual.',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 10),
        if (orders.where((o) => o.paymentStatus == 'Menunggu Verifikasi').isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('Tidak ada pembayaran yang menunggu verifikasi')),
            ),
          )
        else
          ...orders
              .where((o) => o.paymentStatus == 'Menunggu Verifikasi')
              .map(_buildOrderCard),
      ],
    );
  }

  Widget _buildOrdersTab(List<OrderModel> allOrders) {
    final filtered = _orderFilter == 'Semua'
        ? allOrders
        : allOrders.where((o) => o.status == _orderFilter).toList();

    return Column(
      children: [
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final f = _filters[i];
              return ChoiceChip(
                label: Text(f),
                selected: _orderFilter == f,
                selectedColor: AppColors.accent.withValues(alpha: 0.4),
                onSelected: (_) => setState(() => _orderFilter = f),
              );
            },
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Tidak ada pesanan'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _buildOrderCard(filtered[i]),
                ),
        ),
      ],
    );
  }

  Widget _buildOrderCard(OrderModel o) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${o.service} • ${o.package}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.dark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor(o.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    o.status,
                    style: TextStyle(
                      color: _statusColor(o.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Pemesan: ${o.customerName.isEmpty ? o.customerEmail : o.customerName}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            Text(o.note, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Deadline: ${o.deadline}', style: const TextStyle(fontSize: 12)),
                Text(
                  Formatters.rupiah(o.total),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.payments, size: 16, color: _paymentColor(o.paymentStatus)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${o.paymentMethod} • ${o.paymentStatus} • Escrow: ${o.payoutStatus}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _paymentColor(o.paymentStatus),
                    ),
                  ),
                ),
              ],
            ),
            if (o.paymentStatus == 'Lunas') ...[
              const SizedBox(height: 4),
              Text(
                'Komisi Admin (10%): ${Formatters.rupiah(o.adminFee)} • Dana Seller (90%): ${Formatters.rupiah(o.sellerAmount)}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (o.paymentStatus == 'Menunggu Verifikasi')
                  ElevatedButton.icon(
                    onPressed: () async {
                      await OrderService.instance.verifyPayment(o.id);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Pembayaran Lunas (komisi 10% dipotong). Pesanan diteruskan ke Penjual!',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.verified, size: 16),
                    label: const Text('Verifikasi Lunas & Teruskan ke Seller'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (o.status == 'Menunggu' && o.paymentStatus != 'Lunas')
                  OutlinedButton(
                    onPressed: () => OrderService.instance.updateStatus(o.id, 'Dibatalkan'),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Tolak / Batalkan'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    final sellers = _users.where((u) => u['role'] == 'seller').toList();
    final buyers = _users.where((u) => u['role'] == 'buyer').toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Penjual (${sellers.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (sellers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada penjual terdaftar'),
            ),
          )
        else
          ...sellers.map((s) {
            final status = s['sellerStatus'] ?? 'pending';
            final statusColor = switch (status) {
              'approved' => Colors.green,
              'rejected' => Colors.red,
              _ => Colors.orange,
            };
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s['storeName']!.isNotEmpty ? s['storeName']! : s['name']!,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                        Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Text('${s['email']} • Kategori: ${s['sellerCategory']}'),
                    if (s['sellerDescription']!.isNotEmpty)
                      Text(s['sellerDescription']!, style: const TextStyle(fontSize: 12)),
                    if (status != 'approved') ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ElevatedButton(
                            onPressed: () =>
                                AuthService.instance.updateSellerStatus(s['email']!, 'approved'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Setujui Penjual'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () =>
                                AuthService.instance.updateSellerStatus(s['email']!, 'rejected'),
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                            child: const Text('Tolak'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),
        Text(
          'Pembeli Terdaftar (${buyers.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...buyers.map(
          (b) => Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primary,
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text(b['name']!),
              subtitle: Text('${b['email']} • ${b['phone']}'),
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard(this.title, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
              ),
              Text(title, style: const TextStyle(fontSize: 12, color: AppColors.dark)),
            ],
          ),
        ],
      ),
    );
  }
}
