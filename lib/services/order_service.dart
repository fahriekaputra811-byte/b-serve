import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';
import 'auth_service.dart';
import 'firestore_sync.dart';
import 'notification_service.dart';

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
      _allOrders.where((o) => o.customerEmail == _currentEmail),
    );
  }

  /// Seluruh pesanan lintas pengguna (untuk Admin).
  List<OrderModel> get allOrders => List.unmodifiable(_allOrders);

  /// Pesanan milik Penjual tertentu berdasarkan `sellerId` yang unik (tidak pernah tertukar).
  List<OrderModel> ordersForSeller(String sellerId) {
    if (sellerId.isEmpty) return const [];
    return List.unmodifiable(
      _allOrders.where((o) => o.sellerId == sellerId),
    );
  }

  int get activeCount => orders
      .where((o) =>
          o.status == 'Menunggu' ||
          o.status == 'In Progress' ||
          o.status == 'Diproses' ||
          o.status == 'Waiting for Buyer Confirmation')
      .length;

  int get totalPendingAdminCount => _allOrders
      .where((o) =>
          o.paymentStatus == 'Menunggu Verifikasi' || o.status == 'Disputed')
      .length;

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
      serviceId: order.serviceId,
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
      sellerId: order.sellerId,
      sellerName: order.sellerName,
      paymentMethod: order.paymentMethod,
      paymentStatus: order.paymentStatus,
      createdAt: order.createdAt.isNotEmpty
          ? order.createdAt
          : DateTime.now().toIso8601String(),
    );

    _allOrders.insert(0, enriched);
    await _save();

    if (enriched.customerEmail.isNotEmpty) {
      await NotificationService.instance.push(
        userId: enriched.customerEmail,
        title: 'Pesanan Berhasil Dibuat',
        message: 'Pesanan ${enriched.service} (#${enriched.id}) menunggu pembayaran.',
        type: 'order',
        relatedId: enriched.id,
      );
    }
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
    OrderModel? updated;
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      final fee = (o.total * adminFeeRate).round();
      final netSeller = o.total - fee;
      updated = o.copyWith(
        paymentStatus: 'Lunas',
        adminFee: fee,
        sellerAmount: netSeller,
        payoutStatus: 'Ditahan Admin',
      );
      return updated!;
    }).toList();
    await _save();

    if (updated != null) {
      await NotificationService.instance.push(
        userId: updated!.customerEmail,
        title: 'Pembayaran Berhasil Diverifikasi',
        message: 'Pembayaran pesanan #${updated!.id} telah Lunas.',
        type: 'payment',
        relatedId: updated!.id,
      );
      if (updated!.sellerId.isNotEmpty) {
        await NotificationService.instance.push(
          userId: updated!.sellerId,
          title: 'Pesanan Baru Siap Dikerjakan',
          message: 'Pesanan #${updated!.id} (${updated!.service}) telah dibayar.',
          type: 'order',
          relatedId: updated!.id,
        );
      }
    }
  }

  /// Seller mulai mengerjakan pesanan yang pembayarannya sudah Lunas.
  Future<void> startOrderBySeller(String orderId) async {
    OrderModel? updated;
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId || o.paymentStatus != 'Lunas') return o;
      updated = o.copyWith(status: 'In Progress');
      return updated!;
    }).toList();
    await _save();

    if (updated != null) {
      await NotificationService.instance.push(
        userId: updated!.customerEmail,
        title: 'Seller Mulai Bekerja',
        message: '${updated!.sellerName} sedang mengerjakan pesanan #${updated!.id}.',
        type: 'order',
        relatedId: updated!.id,
      );
    }
  }

  /// Seller mengirimkan hasil pekerjaan -> status menjadi Waiting for Buyer Confirmation.
  Future<void> deliverWorkBySeller({
    required String orderId,
    required String deliveryNote,
  }) async {
    OrderModel? updated;
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      updated = o.copyWith(
        status: 'Waiting for Buyer Confirmation',
        deliveryNote: deliveryNote.trim(),
      );
      return updated!;
    }).toList();
    await _save();

    if (updated != null) {
      await NotificationService.instance.push(
        userId: updated!.customerEmail,
        title: 'Hasil Pekerjaan Dikirim',
        message:
            'Pesanan #${updated!.id} menunggu konfirmasi Anda.',
        type: 'order',
        relatedId: updated!.id,
      );
    }
  }

  /// Buyer mengonfirmasi pekerjaan selesai -> dana langsung masuk Saldo Tersedia Seller
  /// dan masa perlindungan buyer 3 x 24 jam dimulai.
  Future<void> confirmCompletedByBuyer(String orderId) async {
    OrderModel? updated;
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      final fee = o.adminFee > 0 ? o.adminFee : (o.total * adminFeeRate).round();
      final netSeller = o.sellerAmount > 0 ? o.sellerAmount : (o.total - fee);
      updated = o.copyWith(
        status: 'Selesai',
        adminFee: fee,
        sellerAmount: netSeller,
        payoutStatus: 'Tersedia',
        confirmedAt: DateTime.now().toIso8601String(),
      );
      return updated!;
    }).toList();
    await _save();

    if (updated != null) {
      await NotificationService.instance.push(
        userId: updated!.customerEmail,
        title: 'Konfirmasi Pekerjaan Berhasil',
        message: 'Pesanan #${updated!.id} selesai. Anda dapat memberi rating.',
        type: 'order',
        relatedId: updated!.id,
      );
      if (updated!.sellerId.isNotEmpty) {
        await NotificationService.instance.push(
          userId: updated!.sellerId,
          title: 'Dana Tersedia',
          message:
              'Pembeli mengonfirmasi #${updated!.id}. Dana Rp ${updated!.sellerAmount} siap dicairkan.',
          type: 'payment',
          relatedId: updated!.id,
        );
      }
    }
  }

  Future<void> freezeOrderForDispute(String orderId) async {
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      if (o.payoutStatus == 'Paid Out') return o;
      return o.copyWith(status: 'Disputed', payoutStatus: 'Dibekukan');
    }).toList();
    await _save();
  }

  Future<void> applyDisputeResolution({
    required String orderId,
    required String resolution,
    required bool rejected,
  }) async {
    _allOrders = _allOrders.map((o) {
      if (o.id != orderId) return o;
      if (rejected || resolution == 'Ditolak') {
        return o.copyWith(
          status: 'Selesai',
          payoutStatus: o.payoutStatus == 'Paid Out' ? 'Paid Out' : 'Tersedia',
        );
      }
      if (resolution == 'Refund Penuh') {
        return o.copyWith(status: 'Dibatalkan', payoutStatus: 'Belum Masuk');
      }
      if (resolution == 'Perbaikan Pekerjaan') {
        return o.copyWith(status: 'In Progress', payoutStatus: 'Ditahan Admin');
      }
      return o.copyWith(
        status: 'Selesai',
        payoutStatus: o.payoutStatus == 'Paid Out' ? 'Paid Out' : 'Tersedia',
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
        serviceId: 'srv-1',
        service: 'Desain Logo Minimalis',
        package: 'Standard',
        note: 'Desain logo kopi kekinian warna cokelat dan krem.',
        deadline: '15/12/2026',
        total: 50000,
        status: 'Menunggu',
        customerEmail: AuthService.buyerDemoEmail,
        customerName: 'Siti Pembeli',
        sellerId: AuthService.sellerDemoEmail,
        sellerName: 'Raka Creative Studio',
        paymentMethod: 'QRIS',
        paymentStatus: 'Menunggu Verifikasi',
      ),
      const OrderModel(
        id: '1700002',
        serviceId: 'srv-2',
        service: 'Website Profil UMKM',
        package: 'Basic',
        note: 'Landing page toko kue dengan katalog produk.',
        deadline: '20/12/2026',
        total: 300000,
        status: 'In Progress',
        customerEmail: AuthService.buyerDemoEmail,
        customerName: 'Siti Pembeli',
        sellerId: AuthService.sellerDemoEmail,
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
    for (final o in _allOrders) {
      await FirestoreSync.instance.setDoc('orders', o.id, o.toJson());
    }
    notifyListeners();
  }
}
