import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';
import 'auth_service.dart';

/// Mengelola seluruh pesanan di aplikasi (Pembeli, Penjual, dan Admin).
class OrderService extends ChangeNotifier {
  OrderService._();
  static final instance = OrderService._();

  static const _allOrdersKey = 'all_orders_v1';

  List<OrderModel> _allOrders = [];
  String? _currentEmail;

  /// Pesanan milik user yang sedang login (untuk tab Pesanan Pembeli).
  List<OrderModel> get orders {
    if (_currentEmail == null) return const [];
    return List.unmodifiable(
      _allOrders.where(
        (o) => o.customerEmail.isEmpty || o.customerEmail == _currentEmail,
      ),
    );
  }

  /// Seluruh pesanan lintas pengguna (untuk Admin).
  List<OrderModel> get allOrders => List.unmodifiable(_allOrders);

  /// Pesanan yang relevan untuk Penjual berdasarkan kategori/nama toko.
  List<OrderModel> ordersForSeller({
    required String category,
    required String storeName,
  }) {
    return List.unmodifiable(
      _allOrders.where(
        (o) => o.service == category || o.sellerName == storeName,
      ),
    );
  }

  int get activeCount => orders
      .where((o) => o.status == 'Menunggu' || o.status == 'Diproses')
      .length;

  int get totalPendingAdminCount =>
      _allOrders.where((o) => o.status == 'Menunggu' || o.status == 'Diproses').length;

  Future<void> load() async {
    _currentEmail = await AuthService.instance.currentEmail();
    final p = await SharedPreferences.getInstance();

    final rawAll = p.getString(_allOrdersKey);
    if (rawAll != null && rawAll.isNotEmpty) {
      try {
        final list = jsonDecode(rawAll) as List;
        _allOrders = list
            .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _allOrders = [];
      }
    } else {
      _allOrders = [];
      // Migrasi jika ada penyimpanan lama per-user (`orders_$email`)
      if (_currentEmail != null) {
        final legacyRaw = p.getString('orders_$_currentEmail');
        if (legacyRaw != null && legacyRaw.isNotEmpty) {
          try {
            final legacyList = jsonDecode(legacyRaw) as List;
            _allOrders = legacyList
                .map((e) => OrderModel.fromJson(e as Map<String, dynamic>)
                    .copyWith())
                .map((o) => o.customerEmail.isEmpty
                    ? OrderModel(
                        id: o.id,
                        service: o.service,
                        package: o.package,
                        note: o.note,
                        deadline: o.deadline,
                        total: o.total,
                        status: o.status,
                        customerEmail: _currentEmail!,
                      )
                    : o)
                .toList();
            await _save();
          } catch (_) {}
        }
      }
    }
    notifyListeners();
  }

  /// Menambahkan pesanan baru dan langsung mengaitkan ke akun pemesan saat ini.
  Future<OrderModel> add(OrderModel order) async {
    final profile = await AuthService.instance.currentProfile();
    _currentEmail = profile?['email'] ?? _currentEmail;

    final enriched = OrderModel(
      id: order.id,
      service: order.service,
      package: order.package,
      note: order.note,
      deadline: order.deadline,
      total: order.total,
      status: order.status,
      customerEmail: order.customerEmail.isNotEmpty
          ? order.customerEmail
          : (_currentEmail ?? ''),
      customerName: order.customerName.isNotEmpty
          ? order.customerName
          : (profile?['name'] ?? 'Pengguna'),
      sellerName: order.sellerName,
      paymentMethod: order.paymentMethod,
      paymentStatus: order.paymentStatus,
    );

    _allOrders.insert(0, enriched);
    await _save();
    return enriched;
  }

  /// Pembeli mengirimkan konfirmasi pembayaran (E-Wallet / Bank / QRIS).
  Future<void> submitPayment({
    required String orderId,
    required String method,
  }) async {
    _allOrders = _allOrders
        .map((o) => o.id == orderId
            ? o.copyWith(
                paymentMethod: method,
                paymentStatus: 'Menunggu Verifikasi',
              )
            : o)
        .toList();
    await _save();
  }

  /// Persentase komisi platform yang diambil Admin (10%).
  static const double adminFeeRate = 0.10;

  /// Admin memverifikasi pembayaran menjadi Lunas, mengambil komisi platform 10%,
  /// dan meneruskan pesanan ke Seller dengan dana ditahan sementara (Escrow).
  Future<void> verifyPayment(String orderId) async {
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      final fee = (o.total * adminFeeRate).round();
      final netSeller = o.total - fee;
      return o.copyWith(
        paymentStatus: 'Lunas',
        adminFee: fee,
        sellerAmount: netSeller,
        payoutStatus: 'Ditahan Admin',
      );
    }).toList();
    await _save();
  }

  /// Seller mulai mengerjakan pesanan yang pembayarannya sudah diverifikasi Lunas oleh Admin.
  Future<void> startOrderBySeller(String orderId) async {
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId || o.paymentStatus != 'Lunas') return o;
      return o.copyWith(status: 'Diproses');
    }).toList();
    await _save();
  }

  /// Seller menyelesaikan pekerjaan -> status menjadi Selesai & dana otomatis cair ke Seller.
  Future<void> completeOrderBySeller(String orderId) async {
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      final fee = o.adminFee > 0 ? o.adminFee : (o.total * adminFeeRate).round();
      final netSeller = o.sellerAmount > 0 ? o.sellerAmount : (o.total - fee);
      return o.copyWith(
        status: 'Selesai',
        adminFee: fee,
        sellerAmount: netSeller,
        payoutStatus: 'Cair ke Seller',
      );
    }).toList();
    await _save();
  }

  Future<void> updateStatus(String id, String status) async {
    _allOrders = _allOrders
        .map((o) => o.id == id ? o.copyWith(status: status) : o)
        .toList();
    await _save();
  }

  /// Pembeli hanya dapat membatalkan pesanan yang masih Menunggu.
  Future<void> cancel(String id) => updateStatus(id, 'Dibatalkan');

  /// Mengisi contoh pesanan awal untuk demo akun Admin/Penjual jika belum ada data.
  Future<void> seedDemoOrdersIfEmpty() async {
    final p = await SharedPreferences.getInstance();
    if (p.getString(_allOrdersKey) != null) return;
    _allOrders = [
      const OrderModel(
        id: '1700001',
        service: 'Desain Grafis',
        package: 'Standard',
        note: 'Desain logo kopi kekinian warna cokelat dan krem.',
        deadline: '15/12/2026',
        total: 50000,
        status: 'Menunggu',
        customerEmail: AuthService.buyerDemoEmail,
        customerName: 'Siti Pembeli',
        sellerName: 'Raka Creative Studio',
        paymentMethod: 'QRIS',
        paymentStatus: 'Menunggu Verifikasi',
      ),
      const OrderModel(
        id: '1700002',
        service: 'Buat Web',
        package: 'Basic',
        note: 'Landing page toko kue dengan katalog produk.',
        deadline: '20/12/2026',
        total: 300000,
        status: 'Diproses',
        customerEmail: AuthService.buyerDemoEmail,
        customerName: 'Siti Pembeli',
        sellerName: 'Raka Creative Studio',
        paymentMethod: 'BCA VA',
        paymentStatus: 'Lunas',
        adminFee: 30000,
        sellerAmount: 270000,
        payoutStatus: 'Ditahan Admin',
      ),
    ];
    await _save();
  }

  void clear() {
    _currentEmail = null;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _allOrdersKey,
      jsonEncode(_allOrders.map((o) => o.toJson()).toList()),
    );
    notifyListeners();
  }
}
