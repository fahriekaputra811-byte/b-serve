import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';
import 'auth_service.dart';

/// Mengelola pesanan milik user yang sedang login.
/// Halaman cukup "mendengarkan" service ini, otomatis update saat ada perubahan.
class OrderService extends ChangeNotifier {
  OrderService._();
  static final instance = OrderService._();

  List<OrderModel> _orders = [];
  String? _key;

  List<OrderModel> get orders => List.unmodifiable(_orders);

  Future<void> load() async {
    final email = await AuthService.instance.currentEmail();
    if (email == null) return;
    _key = 'orders_$email';
    final p = await SharedPreferences.getInstance();
    final raw = jsonDecode(p.getString(_key!) ?? '[]') as List;
    _orders = raw
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
    notifyListeners();
  }

  Future<void> add(OrderModel order) async {
    _orders.insert(0, order);
    await _save();
  }

  Future<void> cancel(String id) async {
    _orders = _orders
        .map((o) => o.id == id ? o.copyWith(status: 'Dibatalkan') : o)
        .toList();
    await _save();
  }

  /// Dipanggil saat logout supaya data user lain tidak bocor.
  void clear() {
    _orders = [];
    _key = null;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    if (_key != null) {
      await p.setString(_key!, jsonEncode(_orders.map((o) => o.toJson()).toList()));
    }
    notifyListeners();
  }
}
