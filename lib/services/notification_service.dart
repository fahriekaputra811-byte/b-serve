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

  List<AppNotificationModel> get all => List.unmodifiable(_items);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _items = [];
    } else {
      try {
        final list = jsonDecode(raw) as List;
        _items = list
            .map((e) => AppNotificationModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _items = [];
      }
    }
    notifyListeners();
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
