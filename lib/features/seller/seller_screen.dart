import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_helper.dart';
import '../../core/utils/validators.dart';
import '../../models/order_model.dart';
import '../../models/seller_service_model.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/dispute_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../services/seller_service_repo.dart';
import '../../services/withdrawal_service.dart';
import '../chat/chat_list_screen.dart';

/// Tampilan khusus Penjual dengan verifikasi Admin, 3 jenis saldo,
/// pengajuan pencairan dana, pengiriman hasil kerja, dan tanggapan komplain.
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
    WithdrawalService.instance.load();
    DisputeService.instance.load();
    ReviewService.instance.load();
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

  Future<void> _showAddServiceDialog({SellerServiceModel? existing}) async {
    final p = _profile;
    if (p == null) return;
    final status = p['sellerStatus'] ?? '';
    if (status != 'approved' && status != 'Verified') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Akun penjual harus terverifikasi Admin sebelum mempublikasikan jasa.'),
        ),
      );
      return;
    }

    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddServiceDialog(profile: p, existing: existing),
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(existing == null
              ? 'Layanan baru berhasil dipublikasikan ke katalog'
              : 'Layanan berhasil diperbarui'),
        ),
      );
    }
  }

  Future<void> _showDeliverDialog(OrderModel o) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _DeliverWorkDialog(orderId: o.id),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hasil pekerjaan dikirim! Menunggu konfirmasi Pembeli.'),
        ),
      );
    }
  }

  Future<void> _showWithdrawalSheet(String sellerId, String storeName) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _WithdrawalSheet(sellerId: sellerId, sellerName: storeName),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan pencairan dana berhasil dikirim ke Admin.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    if (p == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final email = p['email']!;
    final storeName = p['storeName']!.isNotEmpty ? p['storeName']! : p['name']!;
    final category = p['sellerCategory']!.isNotEmpty
        ? p['sellerCategory']!
        : 'Desain Grafis';
    final sellerStatus = p['sellerStatus'] ?? 'pending';
    final isVerified = sellerStatus == 'approved' || sellerStatus == 'Verified';

    return ListenableBuilder(
      listenable: Listenable.merge([
        OrderService.instance,
        SellerServiceRepo.instance,
        WithdrawalService.instance,
        DisputeService.instance,
      ]),
      builder: (context, _) {
        // Strict seller_id filtering: tidak pernah tertukar antar seller.
        final sellerOrders = OrderService.instance.ordersForSeller(email);
        final myServices = SellerServiceRepo.instance.bySeller(email);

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
                tooltip: 'Pesan / Chat',
                icon: const Icon(Icons.chat_bubble_outline),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ChatListScreen()),
                ),
              ),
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
              _buildStoreTab(email, storeName, sellerStatus, p['sellerRejectionReason'] ?? '', sellerOrders, myServices),
              _buildIncomingOrdersTab(sellerOrders),
              _buildSellerProfileTab(p, storeName, category, sellerStatus),
            ],
          ),
          floatingActionButton: _tab == 0 && isVerified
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
                label: 'Toko & Saldo',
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
    String email,
    String storeName,
    String sellerStatus,
    String rejectionReason,
    List<OrderModel> sellerOrders,
    List<SellerServiceModel> myServices,
  ) {
    final isVerified = sellerStatus == 'approved' || sellerStatus == 'Verified';
    final held = WithdrawalService.instance.heldBalance(email);
    final available = WithdrawalService.instance.availableBalance(email);
    final processing = WithdrawalService.instance.processingBalance(email);
    final paidOut = WithdrawalService.instance.paidOutTotal(email);
    final myWithdrawals = WithdrawalService.instance.forSeller(email);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!isVerified)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_user_outlined, color: Colors.orange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        sellerStatus == 'rejected' || sellerStatus == 'Rejected'
                            ? 'Verifikasi Ditolak: ${rejectionReason.isEmpty ? 'Periksa kelengkapan profil.' : rejectionReason}'
                            : 'Menunggu Verifikasi Admin. Anda belum dapat mempublikasikan jasa sebelum Verified.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                if (sellerStatus == 'rejected' || sellerStatus == 'Rejected') ...[
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => AuthService.instance
                        .updateSellerStatus(email, 'pending'),
                    child: const Text('Ajukan Verifikasi Ulang'),
                  ),
                ],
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
              const Text('Saldo Tersedia (Siap Cair)', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 2),
              Text(
                Formatters.rupiah(available),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Tertahan: ${Formatters.rupiah(held)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  Text('Proses WD: ${Formatters.rupiah(processing)}',
                      style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
              Text('Total Dicairkan: ${Formatters.rupiah(paidOut)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: available >= WithdrawalService.instance.minWithdrawal
                      ? () => _showWithdrawalSheet(email, storeName)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.teal.shade800,
                  ),
                  icon: const Icon(Icons.account_balance_wallet, size: 18),
                  label: Text(
                    available >= WithdrawalService.instance.minWithdrawal
                        ? 'Ajukan Pencairan Dana'
                        : 'Min. Pencairan ${Formatters.rupiah(WithdrawalService.instance.minWithdrawal)}',
                  ),
                ),
              ),
            ],
          ),
        ),
        if (myWithdrawals.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Riwayat Pencairan', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          ...myWithdrawals.take(3).map(
                (w) => Card(
                  child: ListTile(
                    title: Text('${Formatters.rupiah(w.amount)} • ${w.bankName}'),
                    subtitle: Text('Status: ${w.status}'
                        '${w.rejectionReason.isNotEmpty ? ' (${w.rejectionReason})' : ''}'),
                    trailing: Text(w.status,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ),
              ),
        ],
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
              child: Center(child: Text('Belum ada layanan.')),
            ),
          )
        else
          ...myServices.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ImageHelper.buildImageOrFallback(
                    base64Data: s.mainImageBase64,
                    width: 48,
                    height: 48,
                    fallback: CircleAvatar(
                      backgroundColor: Colors.teal.shade700,
                      child: const Icon(Icons.design_services, color: Colors.white),
                    ),
                  ),
                ),
                title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${s.categoryName} • ${Formatters.rupiah(s.price)}\n${s.description}'),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Edit Layanan',
                      icon: const Icon(Icons.edit_outlined, color: Colors.teal),
                      onPressed: () => _showAddServiceDialog(existing: s),
                    ),
                    IconButton(
                      tooltip: 'Hapus Layanan',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => SellerServiceRepo.instance.removeService(s.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildIncomingOrdersTab(List<OrderModel> orders) {
    if (orders.isEmpty) {
      return const Center(child: Text('Belum ada pesanan untuk jasa Anda'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (_, i) {
        final o = orders[i];
        final isPaid = o.paymentStatus == 'Lunas';
        final net = o.sellerAmount > 0 ? o.sellerAmount : (o.total * 0.9).round();
        final dispute = DisputeService.instance.byOrder(o.id);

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
                        fontSize: 12,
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
                Text(
                  'Status Dana: ${o.payoutStatus}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                if (dispute != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Komplain: ${dispute.reason} (${dispute.status})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.deepOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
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
                else if (o.status == 'In Progress' || o.status == 'Diproses')
                  ElevatedButton.icon(
                    onPressed: () => _showDeliverDialog(o),
                    icon: const Icon(Icons.send, size: 18),
                    label: const Text('Kirim Hasil Pekerjaan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (dispute != null && dispute.sellerResponse.isEmpty)
                  OutlinedButton(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => _RespondDisputeDialog(disputeId: dispute.id),
                    ),
                    child: const Text('Tanggapi Komplain'),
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
    final stats = ReviewService.instance.statsForSeller(p['email']!);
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
              (sellerStatus == 'approved' || sellerStatus == 'Verified')
                  ? 'Penjual Terverifikasi'
                  : 'Status: $sellerStatus',
            ),
          ),
        ),
        Center(
          child: Text(
            stats.count == 0
                ? 'Belum ada ulasan'
                : 'Rating: ⭐ ${stats.average.toStringAsFixed(1)} (${stats.count} ulasan)',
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
  final SellerServiceModel? existing;
  const _AddServiceDialog({required this.profile, this.existing});

  @override
  State<_AddServiceDialog> createState() => _AddServiceDialogState();
}

class _AddServiceDialogState extends State<_AddServiceDialog> {
  static const _customCategoryOption = 'Lainnya (Ketik Mandiri)';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _daysCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _customCategoryCtrl;
  late String _category;
  String? _mainImgBase64;
  String? _error;

  bool get _isCustomCategory => _category == _customCategoryOption;

  String get _resolvedCategory =>
      _isCustomCategory ? _customCategoryCtrl.text.trim() : _category;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _priceCtrl = TextEditingController(text: (e?.price ?? 50000).toString());
    _daysCtrl = TextEditingController(text: (e?.estimatedDays ?? 3).toString());
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _mainImgBase64 = e?.mainImageBase64;

    final rawCat = e?.categoryName ??
        (widget.profile['sellerCategory']!.isNotEmpty
            ? widget.profile['sellerCategory']!
            : ServiceCategory.all.first.name);
    final isKnown = ServiceCategory.all.any((c) => c.name == rawCat);
    if (isKnown) {
      _category = rawCat;
      _customCategoryCtrl = TextEditingController();
    } else {
      _category = _customCategoryOption;
      _customCategoryCtrl = TextEditingController(text: rawCat);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _daysCtrl.dispose();
    _descCtrl.dispose();
    _customCategoryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Tambah Layanan Baru' : 'Edit Layanan'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await ImageHelper.pickFromGallery();
                      if (!mounted) return;
                      if (res.error != null) {
                        setState(() => _error = res.error);
                        return;
                      }
                      if (res.base64Data != null) {
                        setState(() {
                          _mainImgBase64 = res.base64Data;
                          _error = null;
                        });
                      }
                    },
                    icon: const Icon(Icons.add_photo_alternate, size: 18),
                    label: Text(_mainImgBase64 == null ? 'Foto Utama *' : 'Ganti Foto'),
                  ),
                  if (_mainImgBase64 != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => setState(() => _mainImgBase64 = null),
                    ),
                ],
              ),
              if (_mainImgBase64 != null) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ImageHelper.buildImageOrFallback(
                    base64Data: _mainImgBase64,
                    height: 90,
                    width: 220,
                    fallback: const SizedBox.shrink(),
                  ),
                ),
              ],
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Judul Layanan'),
                validator: (v) => Validators.required(v, 'Judul layanan'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  ...ServiceCategory.all
                      .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name))),
                  const DropdownMenuItem(
                    value: _customCategoryOption,
                    child: Text(_customCategoryOption),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              if (_isCustomCategory) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _customCategoryCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ketik Kategori Sendiri',
                    hintText: 'Contoh: Jasa Make Up',
                  ),
                  validator: (v) {
                    if (!_isCustomCategory) return null;
                    if (v == null || v.trim().length < 3) {
                      return 'Masukkan kategori minimal 3 karakter';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 8),
              TextFormField(
                controller: _priceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga Mulai (Rp)'),
                validator: (v) =>
                    (int.tryParse(v ?? '') == null) ? 'Masukkan angka valid' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _daysCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Estimasi (Hari)'),
                validator: (v) =>
                    (int.tryParse(v ?? '') == null) ? 'Masukkan angka valid' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Deskripsi Singkat'),
                validator: (v) => Validators.required(v, 'Deskripsi'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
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
            if (_mainImgBase64 == null) {
              setState(() => _error = 'Foto utama jasa wajib diunggah');
              return;
            }
            if (widget.existing != null) {
              await SellerServiceRepo.instance.updateService(
                widget.existing!.copyWith(
                  title: _titleCtrl.text.trim(),
                  categoryName: _resolvedCategory,
                  price: int.parse(_priceCtrl.text.trim()),
                  estimatedDays: int.parse(_daysCtrl.text.trim()),
                  description: _descCtrl.text.trim(),
                  mainImageBase64: _mainImgBase64,
                ),
              );
              if (context.mounted) Navigator.pop(context, true);
              return;
            }
            final err = await SellerServiceRepo.instance.addService(
              SellerServiceModel(
                id: 'srv-${DateTime.now().millisecondsSinceEpoch}',
                sellerEmail: widget.profile['email']!,
                sellerName: widget.profile['storeName']!.isNotEmpty
                    ? widget.profile['storeName']!
                    : widget.profile['name']!,
                title: _titleCtrl.text.trim(),
                categoryName: _resolvedCategory,
                price: int.parse(_priceCtrl.text.trim()),
                estimatedDays: int.parse(_daysCtrl.text.trim()),
                description: _descCtrl.text.trim(),
                mainImageBase64: _mainImgBase64,
              ),
            );
            if (!context.mounted) return;
            if (err != null) {
              setState(() => _error = err);
              return;
            }
            Navigator.pop(context, true);
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _DeliverWorkDialog extends StatefulWidget {
  final String orderId;
  const _DeliverWorkDialog({required this.orderId});

  @override
  State<_DeliverWorkDialog> createState() => _DeliverWorkDialogState();
}

class _DeliverWorkDialogState extends State<_DeliverWorkDialog> {
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kirim Hasil Pekerjaan'),
      content: TextField(
        controller: _noteCtrl,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Tulis catatan atau tautan hasil pekerjaan...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            if (_noteCtrl.text.trim().isEmpty) return;
            await OrderService.instance.deliverWorkBySeller(
              orderId: widget.orderId,
              deliveryNote: _noteCtrl.text,
            );
            if (context.mounted) Navigator.pop(context, true);
          },
          child: const Text('Kirim ke Buyer'),
        ),
      ],
    );
  }
}

class _WithdrawalSheet extends StatefulWidget {
  final String sellerId;
  final String sellerName;
  const _WithdrawalSheet({required this.sellerId, required this.sellerName});

  @override
  State<_WithdrawalSheet> createState() => _WithdrawalSheetState();
}

class _WithdrawalSheetState extends State<_WithdrawalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _holderCtrl = TextEditingController();
  final _accountCtrl = TextEditingController();
  String _bank = 'BCA';
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _holderCtrl.dispose();
    _accountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final available = WithdrawalService.instance.availableBalance(widget.sellerId);
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final estimated = amount > 2500 ? amount - 2500 : 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ajukan Pencairan Dana',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text('Saldo Tersedia: ${Formatters.rupiah(available)}'),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nominal Pencairan (Rp)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (int.tryParse(v ?? '') == null) ? 'Masukkan nominal valid' : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _bank,
                decoration: const InputDecoration(
                  labelText: 'Bank Tujuan',
                  border: OutlineInputBorder(),
                ),
                items: ['BCA', 'BRI', 'BNI', 'Mandiri', 'BSI']
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _bank = v);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _accountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nomor Rekening',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => Validators.required(v, 'Nomor rekening'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _holderCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Pemilik Rekening',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => Validators.required(v, 'Nama pemilik rekening'),
              ),
              const SizedBox(height: 10),
              Text('Biaya Admin Transfer: Rp 2.500 • Estimasi Diterima: ${Formatters.rupiah(estimated)}',
                  style: const TextStyle(fontSize: 12)),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    final err = await WithdrawalService.instance.requestWithdrawal(
                      sellerId: widget.sellerId,
                      sellerName: widget.sellerName,
                      amount: int.parse(_amountCtrl.text.trim()),
                      bankName: _bank,
                      accountNumber: _accountCtrl.text,
                      accountHolder: _holderCtrl.text,
                    );
                    if (!context.mounted) return;
                    if (err != null) {
                      setState(() => _error = err);
                      return;
                    }
                    Navigator.pop(context, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Konfirmasi Pengajuan Pencairan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RespondDisputeDialog extends StatefulWidget {
  final String disputeId;
  const _RespondDisputeDialog({required this.disputeId});

  @override
  State<_RespondDisputeDialog> createState() => _RespondDisputeDialogState();
}

class _RespondDisputeDialogState extends State<_RespondDisputeDialog> {
  final _respCtrl = TextEditingController();

  @override
  void dispose() {
    _respCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tanggapi Komplain Pembeli'),
      content: TextField(
        controller: _respCtrl,
        maxLines: 3,
        decoration: const InputDecoration(
          hintText: 'Tulis tanggapan atau klarifikasi Anda...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        ElevatedButton(
          onPressed: () async {
            if (_respCtrl.text.trim().isEmpty) return;
            await DisputeService.instance.respondBySeller(
              disputeId: widget.disputeId,
              response: _respCtrl.text,
            );
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Kirim Tanggapan'),
        ),
      ],
    );
  }
}
