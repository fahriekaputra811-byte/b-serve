import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/notification_model.dart';
import 'firestore_sync.dart';

class NotificationService extends ChangeNotifier {
  NotificationService._();
  static final instance = NotificationService._();

  static const _key = 'notifications_v1';
  List<AppNotificationModel> _items = [];
  StreamSubscription? _sub;
  String? _syncKey;

  /// Mengaktifkan sinkronisasi notifikasi real-time lintas perangkat
  /// menggunakan filter sesuai Firestore Rules agar tidak terkena `permission-denied`.
  void startRealtimeSync({String? userEmail, bool isAdmin = false}) {
    if (!FirestoreSync.instance.isAvailable) return;
    final clean = (userEmail ?? '').trim().toLowerCase();
    if (!isAdmin && clean.isEmpty) return;
    final key = isAdmin ? '__admin__' : clean;
    if (_sub != null && _syncKey == key) return;
    _sub?.cancel();
    _syncKey = key;

    _sub = FirestoreSync.instance.watchUserNotifications(
      userEmail: clean,
      isAdmin: isAdmin,
      onData: (docs) async {
        final cloud = docs.map((e) => AppNotificationModel.fromJson(e)).toList();
        final byId = <String, AppNotificationModel>{
          for (final n in _items) n.id: n,
        };
        for (final n in cloud) {
          byId[n.id] = n;
        }
        final merged = byId.values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _items = _deduplicate(merged);
        await _saveLocalOnly();
      },
    );
  }

  List<AppNotificationModel> get all => List.unmodifiable(_items);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _items = [];
    } else {
      try {
        final list = jsonDecode(raw) as List;
        final loaded = list
            .map((e) => AppNotificationModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _items = _deduplicate(loaded);
      } catch (_) {
        _items = [];
      }
    }
    notifyListeners();
  }

  /// Menjaga agar notifikasi yang sama (user, tipe, relatedId, judul) tidak menumpuk.
  List<AppNotificationModel> _deduplicate(List<AppNotificationModel> list) {
    final seen = <String>{};
    final result = <AppNotificationModel>[];
    for (final n in list) {
      final key = '${n.userId}|${n.type}|${n.relatedId}|${n.title}';
      if (seen.add(key)) {
        result.add(n);
      }
    }
    return result;
  }

  List<AppNotificationModel> forUser(String userId) =>
      List.unmodifiable(_items.where((n) => n.userId == userId));

  int unreadCount(String userId) =>
      _items.where((n) => n.userId == userId && !n.isRead).length;

  Future<void> push({
    required String userId,
    required String title,
    required String message,
    required String type,
    required String relatedId,
  }) async {
    if (userId.isEmpty) return;
    // Hapus duplikat lama agar notifikasi dengan konteks sama hanya tampil 1 saja.
    final dupKey = '$userId|$type|$relatedId|$title';
    _items.removeWhere(
      (n) => '${n.userId}|${n.type}|${n.relatedId}|${n.title}' == dupKey,
    );
    _items.insert(
      0,
      AppNotificationModel(
        id: 'notif-${DateTime.now().microsecondsSinceEpoch}',
        userId: userId,
        title: title,
        message: message,
        type: type,
        relatedId: relatedId,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    await _save();
  }

  Future<void> delete(String id) async {
    _items.removeWhere((n) => n.id == id);
    await FirestoreSync.instance.deleteDoc('notifications', id);
    await _saveLocalOnly();
  }

  Future<void> deleteAllForUser(String userId) async {
    final removed = _items.where((n) => n.userId == userId).toList();
    _items.removeWhere((n) => n.userId == userId);
    for (final n in removed) {
      await FirestoreSync.instance.deleteDoc('notifications', n.id);
    }
    await _saveLocalOnly();
  }

  Future<void> markAsRead(String id) async {
    _items = _items
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    await _save();
  }

  Future<void> markAllAsRead(String userId) async {
    _items = _items
        .map((n) => n.userId == userId ? n.copyWith(isRead: true) : n)
        .toList();
    await _save();
  }

  Future<void> _saveLocalOnly() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
    for (final n in _items) {
      await FirestoreSync.instance.setDoc('notifications', n.id, n.toJson());
    }
    notifyListeners();
  }
}
