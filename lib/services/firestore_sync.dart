import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Helper sinkronisasi Cloud Firestore.
/// Aman dipanggil di semua platform (jika Firebase belum terinisialisasi
/// seperti pada unit/widget test, operasi cloud otomatis dilewati).
class FirestoreSync {
  FirestoreSync._();
  static final instance = FirestoreSync._();

  bool get isAvailable => Firebase.apps.isNotEmpty;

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
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<void> deleteDoc(String collection, String docId) async {
    if (!isAvailable || docId.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(docId)
          .delete()
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>?> getCollection(String collection) async {
    if (!isAvailable) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection(collection)
          .get()
          .timeout(const Duration(seconds: 4));
      return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
    } catch (_) {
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
