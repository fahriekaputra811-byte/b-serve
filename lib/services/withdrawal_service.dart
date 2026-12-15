import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/withdrawal_model.dart';
import 'auth_service.dart';
import 'firestore_sync.dart';
import 'notification_service.dart';
import 'order_service.dart';

class WithdrawalService extends ChangeNotifier {
  WithdrawalService._();
  static final instance = WithdrawalService._();

  static const _key = 'withdrawals_v1';
  static const _minKey = 'min_withdrawal_v1';
  static const _ledgerKey = 'balance_ledger_v1';

  List<WithdrawalModel> _withdrawals = [];
  List<String> _ledger = [];
  int _minWithdrawal = 50000;

  List<WithdrawalModel> get allWithdrawals => List.unmodifiable(_withdrawals);
  List<String> get ledger => List.unmodifiable(_ledger);
  int get minWithdrawal => _minWithdrawal;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _minWithdrawal = p.getInt(_minKey) ?? 50000;
    final raw = p.getString(_key);
    if (raw == null || raw.isEmpty) {
      _withdrawals = [];
    } else {
      try {
        final list = jsonDecode(raw) as List;
        _withdrawals = list
            .map((e) => WithdrawalModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _withdrawals = [];
      }
    }
    _ledger = p.getStringList(_ledgerKey) ?? [];
    notifyListeners();
  }

  Future<void> setMinWithdrawal(int amount) async {
    if (amount < 10000) return;
    _minWithdrawal = amount;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_minKey, amount);
    notifyListeners();
  }

  List<WithdrawalModel> forSeller(String sellerId) =>
      List.unmodifiable(_withdrawals.where((w) => w.sellerId == sellerId));

  /// Saldo Tertahan: pesanan Lunas yang masih berjalan atau sedang disengketakan.
  int heldBalance(String sellerId) {
    return OrderService.instance
        .ordersForSeller(sellerId)
        .where((o) =>
            o.paymentStatus == 'Lunas' &&
            (o.payoutStatus == 'Ditahan Admin' || o.payoutStatus == 'Dibekukan'))
        .fold<int>(0, (sum, o) => sum + o.sellerAmount);
  }

  /// Saldo Dalam Proses Pencairan: pengajuan Requested / Approved / Processing.
  int processingBalance(String sellerId) {
    return _withdrawals
        .where((w) =>
            w.sellerId == sellerId &&
            (w.status == 'Requested' ||
                w.status == 'Approved' ||
                w.status == 'Processing'))
        .fold<int>(0, (sum, w) => sum + w.amount);
  }

  /// Total dana yang sudah berhasil dicairkan (Paid).
  int paidOutTotal(String sellerId) {
    return _withdrawals
        .where((w) => w.sellerId == sellerId && w.status == 'Paid')
        .fold<int>(0, (sum, w) => sum + w.netAmount);
  }

  /// Saldo Tersedia: total dana 'Tersedia' / 'Paid Out' dikurangi yang sedang diproses & sudah dibayar.
  int availableBalance(String sellerId) {
    final earned = OrderService.instance
        .ordersForSeller(sellerId)
        .where((o) =>
            o.status == 'Selesai' &&
            (o.payoutStatus == 'Tersedia' || o.payoutStatus == 'Paid Out'))
        .fold<int>(0, (sum, o) => sum + o.sellerAmount);

    final committed = _withdrawals
        .where((w) =>
            w.sellerId == sellerId &&
            (w.status == 'Requested' ||
                w.status == 'Approved' ||
                w.status == 'Processing' ||
                w.status == 'Paid'))
        .fold<int>(0, (sum, w) => sum + w.amount);

    final diff = earned - committed;
    return diff > 0 ? diff : 0;
  }

  Future<String?> requestWithdrawal({
    required String sellerId,
    required String sellerName,
    required int amount,
    required String bankName,
    required String accountNumber,
    required String accountHolder,
  }) async {
    if (amount < _minWithdrawal) {
      return 'Minimal pencairan adalah Rp $_minWithdrawal';
    }
    final available = availableBalance(sellerId);
    if (amount > available) {
      return 'Nominal melebihi saldo tersedia';
    }
    if (bankName.trim().isEmpty ||
        accountNumber.trim().length < 6 ||
        accountHolder.trim().isEmpty) {
      return 'Lengkapi data rekening tujuan yang valid';
    }

    const transferFee = 2500;
    final net = amount - transferFee;
    final now = DateTime.now().toIso8601String();
    final wd = WithdrawalModel(
      id: 'wd-${DateTime.now().microsecondsSinceEpoch}',
      sellerId: sellerId,
      sellerName: sellerName,
      amount: amount,
      adminFee: transferFee,
      netAmount: net > 0 ? net : 0,
      bankName: bankName.trim(),
      accountNumber: accountNumber.trim(),
      accountHolder: accountHolder.trim(),
      status: 'Requested',
      createdAt: now,
      updatedAt: now,
    );

    _withdrawals.insert(0, wd);
    _ledger.insert(
      0,
      '$now | REQUEST_WD | $sellerId | -$amount | ${wd.id}',
    );
    await _save();

    await NotificationService.instance.push(
      userId: AuthService.adminEmail,
      title: 'Pengajuan Pencairan Dana',
      message: '$sellerName mengajukan pencairan Rp $amount ke $bankName.',
      type: 'withdrawal',
      relatedId: wd.id,
    );
    await NotificationService.instance.push(
      userId: sellerId,
      title: 'Pengajuan Pencairan Diterima',
      message: 'Pengajuan Rp $amount sedang menunggu persetujuan Admin.',
      type: 'withdrawal',
      relatedId: wd.id,
    );
    return null;
  }

  Future<void> approve(String id) async => _updateStatus(id, 'Approved');

  Future<void> process(String id) async => _updateStatus(id, 'Processing');

  Future<void> reject(String id, String reason) async {
    final now = DateTime.now().toIso8601String();
    WithdrawalModel? target;
    _withdrawals = _withdrawals.map((w) {
      if (w.id != id) return w;
      target = w.copyWith(
        status: 'Rejected',
        rejectionReason: reason.trim(),
        updatedAt: now,
      );
      return target!;
    }).toList();
    if (target != null) {
      _ledger.insert(
        0,
        '$now | REJECT_WD | ${target!.sellerId} | +${target!.amount} | $reason',
      );
      await NotificationService.instance.push(
        userId: target!.sellerId,
        title: 'Pencairan Ditolak',
        message: 'Alasan: $reason',
        type: 'withdrawal',
        relatedId: target!.id,
      );
    }
    await _save();
  }

  Future<void> markPaid(String id, String transferProof) async {
    final now = DateTime.now().toIso8601String();
    WithdrawalModel? target;
    _withdrawals = _withdrawals.map((w) {
      if (w.id != id) return w;
      if (w.status == 'Paid') return w; // Idempotency guard
      target = w.copyWith(
        status: 'Paid',
        transferProof: transferProof.trim(),
        updatedAt: now,
      );
      return target!;
    }).toList();
    if (target != null) {
      _ledger.insert(
        0,
        '$now | PAID_OUT | ${target!.sellerId} | ${target!.netAmount} | Bukti: $transferProof',
      );
      await NotificationService.instance.push(
        userId: target!.sellerId,
        title: 'Pencairan Berhasil (Paid Out)',
        message:
            'Dana Rp ${target!.netAmount} telah ditransfer ke ${target!.bankName}.',
        type: 'withdrawal',
        relatedId: target!.id,
      );
    }
    await _save();
  }

  Future<void> _updateStatus(String id, String status) async {
    final now = DateTime.now().toIso8601String();
    WithdrawalModel? target;
    _withdrawals = _withdrawals.map((w) {
      if (w.id != id) return w;
      target = w.copyWith(status: status, updatedAt: now);
      return target!;
    }).toList();
    if (target != null) {
      _ledger.insert(0, '$now | $status | ${target!.sellerId} | ${target!.id}');
      await NotificationService.instance.push(
        userId: target!.sellerId,
        title: 'Status Pencairan: $status',
        message: 'Pengajuan pencairan #${target!.id} kini berstatus $status.',
        type: 'withdrawal',
        relatedId: target!.id,
      );
    }
    await _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _key,
      jsonEncode(_withdrawals.map((e) => e.toJson()).toList()),
    );
    await p.setStringList(_ledgerKey, _ledger);
    for (final w in _withdrawals) {
      await FirestoreSync.instance.setDoc('withdrawals', w.id, w.toJson());
    }
    notifyListeners();
  }
}
