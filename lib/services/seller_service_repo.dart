import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/seller_service_model.dart';
import 'auth_service.dart';

/// Menyimpan katalog jasa yang ditawarkan oleh para Penjual.
class SellerServiceRepo extends ChangeNotifier {
  SellerServiceRepo._();
  static final instance = SellerServiceRepo._();

  static const _key = 'seller_services_v1';

  List<SellerServiceModel> _services = [];
  List<SellerServiceModel> get services => List.unmodifiable(_services);

  static const _defaults = [
    SellerServiceModel(
      id: 'srv-1',
      sellerEmail: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
      title: 'Desain Logo Minimalis',
      categoryName: 'Desain Grafis',
      price: 25000,
      description: 'Desain logo profesional untuk UMKM dan brand baru.',
      rating: '⭐ 4.9 (50)',
    ),
    SellerServiceModel(
      id: 'srv-2',
      sellerEmail: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
      title: 'Website Profil UMKM',
      categoryName: 'Buat Web',
      price: 300000,
      description: 'Website responsif cepat dengan desain modern.',
      rating: '⭐ 4.8 (32)',
    ),
    SellerServiceModel(
      id: 'srv-3',
      sellerEmail: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
      title: 'Editing Video Reels & TikTok',
      categoryName: 'Edit Video',
      price: 50000,
      description: 'Editing dinamis dengan subtitle & color grading.',
      rating: '⭐ 4.9 (41)',
    ),
  ];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _services = List.of(_defaults);
      await _save();
    } else {
      try {
        final list = jsonDecode(raw) as List;
        _services = list
            .map((e) => SellerServiceModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _services = List.of(_defaults);
      }
    }
    notifyListeners();
  }

  List<SellerServiceModel> bySeller(String email) =>
      List.unmodifiable(_services.where((s) => s.sellerEmail == email));

  Future<void> addService(SellerServiceModel service) async {
    _services.insert(0, service);
    await _save();
  }

  Future<void> removeService(String id) async {
    _services.removeWhere((s) => s.id == id);
    await _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_services.map((s) => s.toJson()).toList()),
    );
    notifyListeners();
  }
}
