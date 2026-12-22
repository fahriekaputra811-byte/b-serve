import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Helper sinkronisasi Cloud Firestore.
/// Aman dipanggil di semua platform (jika Firebase belum terinisialisasi
/// seperti pada unit/widget test, operasi cloud otomatis dilewati).
class FirestoreSync {
  FirestoreSync._();
  static final instance = FirestoreSync._();

  bool get isAvailable => Firebase.apps.isNotEmpty;

  /// Menyimpan pesan error sinkronisasi terakhir agar Admin dapat melihat
  /// penyebab pasti bila Cloud Firestore menolak baca/tulis (mis. permission-denied).
  String? lastError;

  void _recordError(String op, String collection, Object error) {
    lastError = '$op $collection: $error';
    debugPrint('FirestoreSync error [$op/$collection]: $error');
  }

  Future<void> setDoc(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    if (!isAvailable || docId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .set(data, SetOptions(merge: true))
          .timeout(const Duration(seconds: 5));
      lastError = null;
    } catch (e) {
      _recordError('set', collection, e);
    }
  }

  Future<void> deleteDoc(String collection, String docId) async {
    if (!isAvailable || docId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .delete()
          .timeout(const Duration(seconds: 5));
      lastError = null;
    } catch (e) {
      _recordError('delete', collection, e);
    }
  }

  Future<List<Map<String, dynamic>>?> getCollection(String collection) async {
    if (!isAvailable) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection(collection)
          .get()
          .timeout(const Duration(seconds: 6));
      lastError = null;
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (e) {
      _recordError('get', collection, e);
      return null;
    }
  }

  Future<Map<String, dynamic>?> getDoc(String collection, String docId) async {
    if (!isAvailable || docId.isEmpty) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .get()
          .timeout(const Duration(seconds: 4));
      if (!snap.exists || snap.data() == null) return null;
      return {'id': snap.id, ...snap.data()!};
    } catch (_) {
      return null;
    }
  }

  /// Mendengarkan perubahan koleksi Firestore secara real-time.
  /// Mengembalikan null jika Firebase belum terinisialisasi (mode lokal/test).
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? watchCollection(
    String collection,
    void Function(List<Map<String, dynamic>> docs) onData,
  ) {
    if (!isAvailable) return null;
    try {
      return FirebaseFirestore.instance
          .collection(collection)
          .snapshots()
          .listen(
            (snap) {
              final docs =
                  snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
              onData(docs);
            },
            onError: (Object e) => _recordError('watch', collection, e),
          );
    } catch (_) {
      return null;
    }
  }

  /// Mendengarkan perubahan satu dokumen Firestore secara real-time.
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? watchDoc(
    String collection,
    String docId,
    void Function(Map<String, dynamic>? data) onData,
  ) {
    if (!isAvailable || docId.isEmpty) return null;
    try {
      return FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .snapshots()
          .listen(
            (snap) {
              if (!snap.exists || snap.data() == null) {
                onData(null);
                return;
              }
              onData({'id': snap.id, ...snap.data()!});
            },
            onError: (Object e) => _recordError('watch', collection, e),
          );
    } catch (_) {
      return null;
    }
  }

  /// Mendengarkan koleksi `chats` khusus milik `userEmail` (senderId atau receiverId).
  /// Wajib memakai filter agar lolos aturan keamanan Firestore Rules (`permission-denied`).
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? watchUserChats(
    String userEmail,
    void Function(List<Map<String, dynamic>> docs) onData,
  ) {
    final clean = userEmail.trim().toLowerCase();
    if (!isAvailable || clean.isEmpty) return null;
    try {
      return FirebaseFirestore.instance
          .collection('chats')
          .where(
            Filter.or(
              Filter('senderId', isEqualTo: clean),
              Filter('receiverId', isEqualTo: clean),
            ),
          )
          .snapshots()
          .listen(
            (snap) {
              lastError = null;
              final docs =
                  snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
              onData(docs);
            },
            onError: (Object e) => _recordError('watchChats', 'chats', e),
          );
    } catch (e) {
      _recordError('watchChats', 'chats', e);
      return null;
    }
  }

  /// Mendengarkan perubahan satu room chat berdasarkan `roomId`.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? watchChatRoom(
    String roomId,
    void Function(List<Map<String, dynamic>> docs) onData,
  ) {
    if (!isAvailable || roomId.isEmpty) return null;
    try {
      return FirebaseFirestore.instance
          .collection('chats')
          .where('roomId', isEqualTo: roomId)
          .snapshots()
          .listen(
            (snap) {
              lastError = null;
              final docs =
                  snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
              onData(docs);
            },
            onError: (Object e) => _recordError('watchChatRoom', 'chats', e),
          );
    } catch (e) {
      _recordError('watchChatRoom', 'chats', e);
      return null;
    }
  }

  /// Mendengarkan koleksi `orders` khusus milik `userEmail` (customerEmail atau sellerId),
  /// atau seluruh orders jika `isAdmin == true`.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? watchUserOrders({
    required String userEmail,
    required bool isAdmin,
    required void Function(List<Map<String, dynamic>> docs) onData,
  }) {
    final clean = userEmail.trim().toLowerCase();
    if (!isAvailable || (!isAdmin && clean.isEmpty)) return null;
    try {
      final query = isAdmin
          ? FirebaseFirestore.instance.collection('orders')
          : FirebaseFirestore.instance.collection('orders').where(
                Filter.or(
                  Filter('customerEmail', isEqualTo: clean),
                  Filter('sellerId', isEqualTo: clean),
                ),
              );
      return query.snapshots().listen(
            (snap) {
              lastError = null;
              final docs =
                  snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
              onData(docs);
            },
            onError: (Object e) => _recordError('watchOrders', 'orders', e),
          );
    } catch (e) {
      _recordError('watchOrders', 'orders', e);
      return null;
    }
  }

  /// Mendengarkan koleksi `notifications` khusus milik `userEmail`,
  /// atau seluruh notifikasi jika `isAdmin == true`.
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      watchUserNotifications({
    required String userEmail,
    required bool isAdmin,
    required void Function(List<Map<String, dynamic>> docs) onData,
  }) {
    final clean = userEmail.trim().toLowerCase();
    if (!isAvailable || (!isAdmin && clean.isEmpty)) return null;
    try {
      final query = isAdmin
          ? FirebaseFirestore.instance.collection('notifications')
          : FirebaseFirestore.instance
              .collection('notifications')
              .where('userId', isEqualTo: clean);
      return query.snapshots().listen(
            (snap) {
              lastError = null;
              final docs =
                  snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
              onData(docs);
            },
            onError: (Object e) =>
                _recordError('watchNotifications', 'notifications', e),
          );
    } catch (e) {
      _recordError('watchNotifications', 'notifications', e);
      return null;
    }
  }

  /// Mengecek langsung apakah Cloud Firestore aktif & dapat diakses oleh aplikasi.
  Future<({bool connected, String message})> checkConnection() async {
    if (!isAvailable) {
      return (
        connected: false,
        message: 'Firebase belum terinisialisasi (mode lokal/test)',
      );
    }
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .limit(1)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 4));
      return (
        connected: true,
        message: 'Cloud Firestore Aktif & Terhubung',
      );
    } on FirebaseException catch (e) {
      return (
        connected: false,
        message: 'Firestore belum aktif / diblokir (${e.code})',
      );
    } catch (e) {
      return (
        connected: false,
        message: 'Firestore tidak merespons / belum aktif',
      );
    }
  }
}
