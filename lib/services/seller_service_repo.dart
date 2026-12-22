import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/seller_service_model.dart';
import 'auth_service.dart';
import 'firestore_sync.dart';

/// Menyimpan katalog jasa yang ditawarkan oleh para Penjual.
class SellerServiceRepo extends ChangeNotifier {
  SellerServiceRepo._();
  static final instance = SellerServiceRepo._();

  static const _key = 'seller_services_v1';

  List<SellerServiceModel> _services = [];
  List<SellerServiceModel> get services => List.unmodifiable(_services);
  StreamSubscription? _sub;

  /// Mengaktifkan pembaruan katalog jasa secara real-time lintas perangkat.
  void startRealtimeSync() {
    if (_sub != null || !FirestoreSync.instance.isAvailable) return;
    _sub = FirestoreSync.instance.watchCollection('services', (docs) async {
      if (docs.isEmpty) return;
      _services = docs.map((e) => SellerServiceModel.fromJson(e)).toList();
      await _saveLocalOnly();
      notifyListeners();
    });
  }

  static const _defaults = [
    SellerServiceModel(
      id: 'srv-1',
      sellerEmail: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
      title: 'Desain Logo Minimalis',
      categoryName: 'Desain Grafis',
      price: 25000,
      description: 'Desain logo profesional untuk UMKM dan brand baru.',
      estimatedDays: 2,
      portfolioNote: '50+ logo UMKM kuliner, fashion, dan teknologi.',
    ),
    SellerServiceModel(
      id: 'srv-2',
      sellerEmail: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
      title: 'Website Profil UMKM',
      categoryName: 'Buat Web',
      price: 300000,
      description: 'Website responsif cepat dengan desain modern.',
      estimatedDays: 5,
      portfolioNote: 'Landing page, company profile, dan katalog produk.',
    ),
    SellerServiceModel(
      id: 'srv-3',
      sellerEmail: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
      title: 'Editing Video Reels & TikTok',
      categoryName: 'Edit Video',
      price: 50000,
      description: 'Editing dinamis dengan subtitle & color grading.',
      estimatedDays: 2,
      portfolioNote: 'Konten vertikal untuk brand & kreator.',
    ),
  ];

  Future<void> load() async {
    final cloud = await FirestoreSync.instance.getCollection('services');
    if (cloud != null && cloud.isNotEmpty) {
      _services = cloud.map((e) => SellerServiceModel.fromJson(e)).toList();
      await _saveLocalOnly();
      notifyListeners();
      return;
    }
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

  SellerServiceModel? getById(String id) {
    for (final s in _services) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<String?> addService(SellerServiceModel service) async {
    final sellerProfile = await AuthService.instance.profileByEmail(service.sellerEmail);
    final status = sellerProfile?['sellerStatus'] ?? '';
    if (status != 'approved' && status != 'Verified') {
      return 'Seller belum terverifikasi Admin. Lengkapi verifikasi terlebih dahulu.';
    }
    _services.insert(0, service);
    await _save();
    await FirestoreSync.instance.setDoc('services', service.id, service.toJson());
    return null;
  }

  Future<void> removeService(String id) async {
    _services.removeWhere((s) => s.id == id);
    await _save();
    await FirestoreSync.instance.deleteDoc('services', id);
  }

  Future<void> updateService(SellerServiceModel updated) async {
    _services = _services
        .map((s) => s.id == updated.id ? updated : s)
        .toList();
    await _save();
    await FirestoreSync.instance
        .setDoc('services', updated.id, updated.toJson());
  }

  Future<void> _saveLocalOnly() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_services.map((s) => s.toJson()).toList()),
    );
  }

  Future<void> _save() async {
    await _saveLocalOnly();
    notifyListeners();
  }
}
