import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/order_model.dart';
import '../../models/seller_service_model.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../services/seller_service_repo.dart';

/// Tampilan khusus Penjual (berbeda dari tampilan Pembeli maupun Admin).
class SellerScreen extends StatefulWidget {
  const SellerScreen({super.key});

  @override
  State<SellerScreen> createState() => _SellerScreenState();
}

class _SellerScreenState extends State<SellerScreen> {
  int _tab = 0;
  Map<String, String>? _profile;

  @override
  void initState() {
    super.initState();
    OrderService.instance.load();
    SellerServiceRepo.instance.load();
    _loadProfile();
    AuthService.instance.addListener(_loadProfile);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_loadProfile);
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final p = await AuthService.instance.currentProfile();
    if (!mounted) return;
    setState(() => _profile = p);
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar dari akun Penjual?'),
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

  Future<void> _showAddServiceDialog() async {
    final p = _profile;
    if (p == null) return;
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddServiceDialog(profile: p),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Layanan baru berhasil ditambahkan ke katalog')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final storeName = p['storeName']!.isNotEmpty ? p['storeName']! : p['name']!;
    final category = p['sellerCategory']!.isNotEmpty
        ? p['sellerCategory']!
        : 'Desain Grafis';
    final sellerStatus = p['sellerStatus'] ?? 'pending';

    return ListenableBuilder(
      listenable: Listenable.merge([OrderService.instance, SellerServiceRepo.instance]),
      builder: (context, _) {
        final sellerOrders = OrderService.instance.ordersForSeller(
          category: category,
          storeName: storeName,
        );
        final myServices = SellerServiceRepo.instance.bySeller(p['email']!);

        return Scaffold(
          backgroundColor: const Color(0xFFF3FAF9),
          appBar: AppBar(
            backgroundColor: Colors.teal.shade700,
            foregroundColor: Colors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(storeName, style: const TextStyle(fontSize: 18)),
                Text(
                  'Mode Penjual • $category',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Logout',
                icon: const Icon(Icons.logout),
                onPressed: _logout,
              ),
            ],
          ),
          body: IndexedStack(
            index: _tab,
            children: [
              _buildStoreTab(storeName, sellerStatus, sellerOrders, myServices),
              _buildIncomingOrdersTab(sellerOrders),
              _buildSellerProfileTab(p, storeName, category, sellerStatus),
            ],
          ),
          floatingActionButton: _tab == 0
              ? FloatingActionButton.extended(
                  onPressed: _showAddServiceDialog,
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Jasa'),
                )
              : null,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            backgroundColor: Colors.teal.shade700,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white60,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.storefront),
                label: 'Toko Saya',
              ),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: sellerOrders.isNotEmpty,
                  label: Text('${sellerOrders.length}'),
                  child: const Icon(Icons.assignment),
                ),
                label: 'Pesanan Masuk',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person),
                label: 'Profil Toko',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStoreTab(
    String storeName,
    String sellerStatus,
    List<OrderModel> sellerOrders,
    List<SellerServiceModel> myServices,
  ) {
    final releasedBalance = sellerOrders
        .where((o) => o.payoutStatus == 'Cair ke Seller')
        .fold<int>(0, (sum, o) => sum + o.sellerAmount);
    final escrowHeld = sellerOrders
        .where((o) => o.payoutStatus == 'Ditahan Admin')
        .fold<int>(0, (sum, o) => sum + o.sellerAmount);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (sellerStatus != 'approved')
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.orange),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    sellerStatus == 'rejected'
                        ? 'Pengajuan toko ditolak Admin. Hubungi support@bserve.id.'
                        : 'Akun penjual sedang menunggu verifikasi Admin.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.teal.shade800, Colors.teal.shade500],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Saldo Cair (Siap Tarik)', style: TextStyle(color: Colors.white70)),
                      Text(
                        Formatters.rupiah(releasedBalance),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Order Masuk', style: TextStyle(color: Colors.white70)),
                      Text(
                        '${sellerOrders.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Dana Escrow Ditahan Admin: ${Formatters.rupiah(escrowHeld)} (otomatis cair saat pesanan Selesai)',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Layanan Saya (${myServices.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (myServices.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: Text('Belum ada layanan. Tekan "+ Tambah Jasa".')),
            ),
          )
        else
          ...myServices.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.teal.shade700,
                  child: const Icon(Icons.design_services, color: Colors.white),
                ),
                title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${s.categoryName} • ${Formatters.rupiah(s.price)}\n${s.description}'),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => SellerServiceRepo.instance.removeService(s.id),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildIncomingOrdersTab(List<OrderModel> orders) {
    if (orders.isEmpty) {
      return const Center(child: Text('Belum ada pesanan untuk kategori Anda'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (_, i) {
        final o = orders[i];
        final isPaid = o.paymentStatus == 'Lunas';
        final net = o.sellerAmount > 0 ? o.sellerAmount : (o.total * 0.9).round();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${o.service} • ${o.package}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      o.status,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.teal.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Pemesan: ${o.customerName.isEmpty ? o.customerEmail : o.customerName}'),
                Text('Catatan: ${o.note}'),
                Text('Deadline: ${o.deadline}'),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pembayaran: ${o.paymentStatus}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isPaid ? Colors.green : Colors.orange,
                      ),
                    ),
                    Text(
                      'Hak Seller: ${Formatters.rupiah(net)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Status Dana: ${o.payoutStatus}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 10),
                if (!isPaid && o.status == 'Menunggu')
                  const Text(
                    'Menunggu Admin memverifikasi pembayaran sebelum Anda bisa memproses.',
                    style: TextStyle(fontSize: 11, color: Colors.orange),
                  )
                else if (isPaid && o.status == 'Menunggu')
                  ElevatedButton.icon(
                    onPressed: () => OrderService.instance.startOrderBySeller(o.id),
                    icon: const Icon(Icons.play_arrow, size: 18),
                    label: const Text('Proses / Kerjakan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal.shade700,
                      foregroundColor: Colors.white,
                    ),
                  )
                else if (o.status == 'Diproses')
                  ElevatedButton.icon(
                    onPressed: () async {
                      await OrderService.instance.completeOrderBySeller(o.id);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Pesanan selesai! Dana ${Formatters.rupiah(net)} otomatis cair ke Saldo Seller.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('Selesaikan & Cairkan Dana'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSellerProfileTab(
    Map<String, String> p,
    String storeName,
    String category,
    String sellerStatus,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: Colors.teal.shade700,
            child: const Icon(Icons.storefront, size: 42, color: Colors.white),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            storeName,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        Center(
          child: Chip(
            label: Text(
              sellerStatus == 'approved'
                  ? 'Penjual Terverifikasi'
                  : 'Status: $sellerStatus',
            ),
          ),
        ),
        const SizedBox(height: 16),
        ListTile(leading: const Icon(Icons.person), title: Text(p['name']!)),
        ListTile(leading: const Icon(Icons.email), title: Text(p['email']!)),
        ListTile(leading: const Icon(Icons.phone), title: Text(p['phone']!)),
        ListTile(leading: const Icon(Icons.category), title: Text('Kategori: $category')),
        if (p['sellerDescription']!.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.description),
            title: Text(p['sellerDescription']!),
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Logout', style: TextStyle(color: Colors.red)),
          onTap: _logout,
        ),
      ],
    );
  }
}

class _AddServiceDialog extends StatefulWidget {
  final Map<String, String> profile;
  const _AddServiceDialog({required this.profile});

  @override
  State<_AddServiceDialog> createState() => _AddServiceDialogState();
}

class _AddServiceDialogState extends State<_AddServiceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController(text: '50000');
  final _descCtrl = TextEditingController();
  late String _category;

  @override
  void initState() {
    super.initState();
    _category = widget.profile['sellerCategory']!.isNotEmpty
        ? widget.profile['sellerCategory']!
        : ServiceCategory.all.first.name;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Layanan Baru'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Judul Layanan'),
                validator: (v) => Validators.required(v, 'Judul layanan'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: ServiceCategory.all
                    .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga Mulai (Rp)'),
                validator: (v) =>
                    (int.tryParse(v ?? '') == null) ? 'Masukkan angka valid' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Deskripsi Singkat'),
                validator: (v) => Validators.required(v, 'Deskripsi'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            await SellerServiceRepo.instance.addService(
              SellerServiceModel(
                id: 'srv-${DateTime.now().millisecondsSinceEpoch}',
                sellerEmail: widget.profile['email']!,
                sellerName: widget.profile['storeName']!.isNotEmpty
                    ? widget.profile['storeName']!
                    : widget.profile['name']!,
                title: _titleCtrl.text.trim(),
                categoryName: _category,
                price: int.parse(_priceCtrl.text.trim()),
                description: _descCtrl.text.trim(),
              ),
            );
            if (context.mounted) Navigator.pop(context, true);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
