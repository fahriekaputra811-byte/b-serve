import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/order_model.dart';
import '../models/review_model.dart';
import 'firestore_sync.dart';
import 'notification_service.dart';

class ReviewService extends ChangeNotifier {
  ReviewService._();
  static final instance = ReviewService._();

  static const _key = 'reviews_v1';
  List<ReviewModel> _reviews = [];

  List<ReviewModel> get allReviews => List.unmodifiable(_reviews);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _reviews = [];
    } else {
      try {
        final list = jsonDecode(raw) as List;
        _reviews = list
            .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _reviews = [];
      }
    }
    notifyListeners();
  }

  bool hasReviewedOrder(String orderId) =>
      _reviews.any((r) => r.orderId == orderId);

  List<ReviewModel> forService(String serviceId) => List.unmodifiable(
        _reviews.where((r) => r.serviceId == serviceId && !r.isModerated),
      );

  List<ReviewModel> forSeller(String sellerId) => List.unmodifiable(
        _reviews.where((r) => r.sellerId == sellerId && !r.isModerated),
      );

  ({double average, int count}) statsForService(String serviceId) {
    final list = forService(serviceId);
    if (list.isEmpty) return (average: 0.0, count: 0);
    final sum = list.fold<int>(0, (s, r) => s + r.rating);
    return (average: sum / list.length, count: list.length);
  }

  ({double average, int count}) statsForSeller(String sellerId) {
    final list = forSeller(sellerId);
    if (list.isEmpty) return (average: 0.0, count: 0);
    final sum = list.fold<int>(0, (s, r) => s + r.rating);
    return (average: sum / list.length, count: list.length);
  }

  Future<String?> addReview({
    required OrderModel order,
    required int rating,
    required String comment,
  }) async {
    if (order.status != 'Selesai') {
      return 'Rating hanya dapat diberikan setelah pesanan selesai';
    }
    if (hasReviewedOrder(order.id)) {
      return 'Transaksi ini sudah pernah diberi ulasan';
    }
    if (rating < 1 || rating > 5) {
      return 'Rating harus antara 1 sampai 5 bintang';
    }

    _reviews.insert(
      0,
      ReviewModel(
        id: 'rev-${DateTime.now().microsecondsSinceEpoch}',
        orderId: order.id,
        serviceId: order.serviceId,
        sellerId: order.sellerId,
        buyerId: order.customerEmail,
        buyerName: order.customerName.isEmpty ? 'Pembeli' : order.customerName,
        rating: rating,
        comment: comment.trim(),
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    await _save();

    if (order.sellerId.isNotEmpty) {
      await NotificationService.instance.push(
        userId: order.sellerId,
        title: 'Ulasan Baru ($rating⭐)',
        message: '${order.customerName} memberi rating untuk ${order.service}.',
        type: 'review',
        relatedId: order.id,
      );
    }
    return null;
  }

  Future<void> moderateReview(String reviewId, bool moderated) async {
    _reviews = _reviews
        .map((r) => r.id == reviewId ? r.copyWith(isModerated: moderated) : r)
        .toList();
    await _save();
  }

  Future<void> updateReview({
    required String reviewId,
    required String buyerId,
    required int rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) return;
    _reviews = _reviews.map((r) {
      if (r.id != reviewId || r.buyerId != buyerId) return r;
      return ReviewModel(
        id: r.id,
        orderId: r.orderId,
        serviceId: r.serviceId,
        sellerId: r.sellerId,
        buyerId: r.buyerId,
        buyerName: r.buyerName,
        rating: rating,
        comment: comment.trim(),
        createdAt: r.createdAt,
        isModerated: r.isModerated,
      );
    }).toList();
    await _save();
  }

  Future<void> deleteReview({
    required String reviewId,
    required String buyerId,
  }) async {
    _reviews.removeWhere((r) => r.id == reviewId && r.buyerId == buyerId);
    await _save();
    await FirestoreSync.instance.deleteDoc('reviews', reviewId);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_reviews.map((e) => e.toJson()).toList()),
    );
    for (final r in _reviews) {
      await FirestoreSync.instance.setDoc('reviews', r.id, r.toJson());
    }
    notifyListeners();
  }
}
