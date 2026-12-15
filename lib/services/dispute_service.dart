import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/dispute_model.dart';
import '../models/order_model.dart';
import 'auth_service.dart';
import 'firestore_sync.dart';
import 'notification_service.dart';
import 'order_service.dart';

class DisputeService extends ChangeNotifier {
  DisputeService._();
  static final instance = DisputeService._();

  static const _key = 'disputes_v1';
  List<DisputeModel> _disputes = [];

  List<DisputeModel> get allDisputes => List.unmodifiable(_disputes);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _disputes = [];
    } else {
      try {
        final list = jsonDecode(raw) as List;
        _disputes = list
            .map((e) => DisputeModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _disputes = [];
      }
    }
    notifyListeners();
  }

  List<DisputeModel> forBuyer(String buyerId) =>
      List.unmodifiable(_disputes.where((d) => d.buyerId == buyerId));

  List<DisputeModel> forSeller(String sellerId) =>
      List.unmodifiable(_disputes.where((d) => d.sellerId == sellerId));

  DisputeModel? byOrder(String orderId) {
    for (final d in _disputes) {
      if (d.orderId == orderId) return d;
    }
    return null;
  }

  Future<String?> submitDispute({
    required OrderModel order,
    required String buyerId,
    required String reason,
    required String description,
    String? evidenceBase64,
  }) async {
    if (order.customerEmail != buyerId) {
      return 'Anda hanya dapat melaporkan transaksi milik Anda sendiri';
    }
    if (byOrder(order.id) != null) {
      return 'Laporan untuk transaksi ini sudah diajukan';
    }
    final canReport = order.status == 'Waiting for Buyer Confirmation' ||
        (order.status == 'Selesai' && order.isWithinProtectionPeriod);
    if (!canReport) {
      return 'Masa perlindungan 3x24 jam telah berakhir atau transaksi belum selesai';
    }

    final now = DateTime.now().toIso8601String();
    final dispute = DisputeModel(
      id: 'dsp-${DateTime.now().microsecondsSinceEpoch}',
      orderId: order.id,
      buyerId: buyerId,
      buyerName: order.customerName.isEmpty ? buyerId : order.customerName,
      sellerId: order.sellerId,
      sellerName: order.sellerName,
      reason: reason,
      description: description.trim(),
      evidenceBase64: evidenceBase64,
      status: 'Waiting for Seller Response',
      createdAt: now,
      history: ['$now • Komplain diajukan oleh Buyer ($reason)'],
    );

    _disputes.insert(0, dispute);
    await _save();

    // Bekukan dana terkait jika belum dicairkan ke rekening seller
    await OrderService.instance.freezeOrderForDispute(order.id);

    await NotificationService.instance.push(
      userId: order.sellerId,
      title: 'Komplain Baru dari Pembeli',
      message: 'Pesanan #${order.id} (${order.service}) dilaporkan: $reason.',
      type: 'dispute',
      relatedId: dispute.id,
    );
    await NotificationService.instance.push(
      userId: AuthService.adminEmail,
      title: 'Sengketa Transaksi #${order.id}',
      message: '${order.customerName} mengajukan komplain: $reason.',
      type: 'dispute',
      relatedId: dispute.id,
    );
    return null;
  }

  Future<void> respondBySeller({
    required String disputeId,
    required String response,
  }) async {
    final now = DateTime.now().toIso8601String();
    DisputeModel? target;
    _disputes = _disputes.map((d) {
      if (d.id != disputeId) return d;
      target = d.copyWith(
        sellerResponse: response.trim(),
        status: 'Under Review',
        history: [...d.history, '$now • Seller menanggapi: ${response.trim()}'],
      );
      return target!;
    }).toList();
    await _save();

    if (target != null) {
      await NotificationService.instance.push(
        userId: target!.buyerId,
        title: 'Tanggapan Seller',
        message: 'Seller menanggapi komplain #${target!.orderId}.',
        type: 'dispute',
        relatedId: target!.id,
      );
      await NotificationService.instance.push(
        userId: AuthService.adminEmail,
        title: 'Sengketa Siap Diperiksa',
        message: 'Seller telah menanggapi komplain #${target!.orderId}.',
        type: 'dispute',
        relatedId: target!.id,
      );
    }
  }

  Future<void> resolveByAdmin({
    required String disputeId,
    required String resolution,
    required String adminNote,
    required String status, // Resolved | Rejected
  }) async {
    final now = DateTime.now().toIso8601String();
    DisputeModel? target;
    _disputes = _disputes.map((d) {
      if (d.id != disputeId) return d;
      target = d.copyWith(
        resolution: resolution,
        adminNote: adminNote.trim(),
        status: status,
        history: [
          ...d.history,
          '$now • Admin memutuskan ($status): $resolution. $adminNote',
        ],
      );
      return target!;
    }).toList();
    await _save();

    if (target != null) {
      await OrderService.instance.applyDisputeResolution(
        orderId: target!.orderId,
        resolution: resolution,
        rejected: status == 'Rejected',
      );
      await NotificationService.instance.push(
        userId: target!.buyerId,
        title: 'Hasil Komplain #${target!.orderId}',
        message: 'Keputusan Admin: $resolution ($status).',
        type: 'dispute',
        relatedId: target!.id,
      );
      await NotificationService.instance.push(
        userId: target!.sellerId,
        title: 'Hasil Sengketa #${target!.orderId}',
        message: 'Keputusan Admin: $resolution ($status).',
        type: 'dispute',
        relatedId: target!.id,
      );
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_disputes.map((e) => e.toJson()).toList()),
    );
    for (final d in _disputes) {
      await FirestoreSync.instance.setDoc('disputes', d.id, d.toJson());
    }
    notifyListeners();
  }
}
