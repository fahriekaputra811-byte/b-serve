import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_sync.dart';

/// Mengelola fitur Ikuti (Follow) antar pengguna dan Seller.
class FollowService extends ChangeNotifier {
  FollowService._();
  static final instance = FollowService._();

  static const _key = 'follows_v1';
  // map: sellerEmail -> List<buyerEmail>
  Map<String, List<String>> _followers = {};

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _followers = {};
    } else {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _followers = decoded.map(
          (k, v) => MapEntry(
            k,
            (v as List).map((e) => e.toString()).toList(),
          ),
        );
      } catch (_) {
        _followers = {};
      }
    }
    notifyListeners();
  }

  int followerCount(String sellerEmail) =>
      _followers[sellerEmail]?.length ?? 0;

  bool isFollowing({
    required String buyerEmail,
    required String sellerEmail,
  }) =>
      _followers[sellerEmail]?.contains(buyerEmail) ?? false;

  Future<void> toggleFollow({
    required String buyerEmail,
    required String sellerEmail,
  }) async {
    if (buyerEmail.isEmpty || sellerEmail.isEmpty) return;
    final list = List<String>.from(_followers[sellerEmail] ?? const []);
    if (list.contains(buyerEmail)) {
      list.remove(buyerEmail);
    } else {
      list.add(buyerEmail);
    }
    _followers[sellerEmail] = list;
    await _save(sellerEmail);
  }

  Future<void> _save(String sellerEmail) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(_followers));
    await FirestoreSync.instance.setDoc(
      'follows',
      sellerEmail,
      {'followers': _followers[sellerEmail] ?? []},
    );
    notifyListeners();
  }
}
