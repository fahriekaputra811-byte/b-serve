import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_sync.dart';

class PaymentMethodConfig {
  final String id;
  final String name;
  final String category; // QRIS | E-Wallet | Bank
  final String accountNumber;
  final String accountOwner;
  final bool enabled;

  const PaymentMethodConfig({
    required this.id,
    required this.name,
    required this.category,
    required this.accountNumber,
    required this.accountOwner,
    this.enabled = true,
  });

  PaymentMethodConfig copyWith({
    String? name,
    String? accountNumber,
    String? accountOwner,
    bool? enabled,
  }) =>
      PaymentMethodConfig(
        id: id,
        name: name ?? this.name,
        category: category,
        accountNumber: accountNumber ?? this.accountNumber,
        accountOwner: accountOwner ?? this.accountOwner,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'accountNumber': accountNumber,
        'accountOwner': accountOwner,
        'enabled': enabled,
      };

  factory PaymentMethodConfig.fromJson(Map<String, dynamic> j) =>
      PaymentMethodConfig(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        category: j['category']?.toString() ?? 'E-Wallet',
        accountNumber: j['accountNumber']?.toString() ?? '',
        accountOwner: j['accountOwner']?.toString() ?? 'B-serve Official',
        enabled: j['enabled'] as bool? ?? true,
      );
}

const List<PaymentMethodConfig> defaultPaymentMethods = [
  PaymentMethodConfig(
    id: 'QRIS',
    name: 'QRIS (Scan Barcode)',
    category: 'QRIS',
    accountNumber: 'ID102026000000001',
    accountOwner: 'B-serve Official',
  ),
  PaymentMethodConfig(
    id: 'DANA',
    name: 'DANA',
    category: 'E-Wallet',
    accountNumber: '0811-0000-0001',
    accountOwner: 'B-serve Official',
  ),
  PaymentMethodConfig(
    id: 'OVO',
    name: 'OVO',
    category: 'E-Wallet',
    accountNumber: '0811-0000-0001',
    accountOwner: 'B-serve Official',
  ),
  PaymentMethodConfig(
    id: 'GoPay',
    name: 'GoPay',
    category: 'E-Wallet',
    accountNumber: '0811-0000-0001',
    accountOwner: 'B-serve Official',
  ),
  PaymentMethodConfig(
    id: 'ShopeePay',
    name: 'ShopeePay',
    category: 'E-Wallet',
    accountNumber: '0811-0000-0001',
    accountOwner: 'B-serve Official',
  ),
  PaymentMethodConfig(
    id: 'BCA VA',
    name: 'BCA Virtual Account',
    category: 'Bank',
    accountNumber: '8801081100000001',
    accountOwner: 'B-serve Indonesia',
  ),
  PaymentMethodConfig(
    id: 'BRI VA',
    name: 'BRI Virtual Account (BRIVA)',
    category: 'Bank',
    accountNumber: '8881081100000001',
    accountOwner: 'B-serve Indonesia',
  ),
  PaymentMethodConfig(
    id: 'Mandiri VA',
    name: 'Mandiri Virtual Account',
    category: 'Bank',
    accountNumber: '89508081100000001',
    accountOwner: 'B-serve Indonesia',
  ),
  PaymentMethodConfig(
    id: 'BNI VA',
    name: 'BNI Virtual Account',
    category: 'Bank',
    accountNumber: '8277081100000001',
    accountOwner: 'B-serve Indonesia',
  ),
];

class AppConfig {
  final bool featuredEnabled;
  final String featuredBadge;
  final String featuredTitle;
  final String featuredSubtitle;
  final String featuredCategory;
  final String featuredButtonText;
  final String featuredImageData;

  final bool announcementEnabled;
  final String announcementText;

  final String qrisImageData;
  final List<PaymentMethodConfig> paymentMethods;

  final String latestVersion;
  final String updateMessage;
  final String updateUrl;
  final bool forceUpdate;

  const AppConfig({
    this.featuredEnabled = true,
    this.featuredBadge = 'LAYANAN UNGGULAN',
    this.featuredTitle = 'Jasa Desain Grafis',
    this.featuredSubtitle = 'Mulai dari Rp 25.000 • Pengerjaan Cepat',
    this.featuredCategory = 'Desain Grafis',
    this.featuredButtonText = 'Pesan Sekarang >',
    this.featuredImageData = '',
    this.announcementEnabled = false,
    this.announcementText = '',
    this.qrisImageData = '',
    this.paymentMethods = defaultPaymentMethods,
    this.latestVersion = AppConfigService.currentAppVersion,
    this.updateMessage = '',
    this.updateUrl = '',
    this.forceUpdate = false,
  });

  AppConfig copyWith({
    bool? featuredEnabled,
    String? featuredBadge,
    String? featuredTitle,
    String? featuredSubtitle,
    String? featuredCategory,
    String? featuredButtonText,
    String? featuredImageData,
    bool? announcementEnabled,
    String? announcementText,
    String? qrisImageData,
    List<PaymentMethodConfig>? paymentMethods,
    String? latestVersion,
    String? updateMessage,
    String? updateUrl,
    bool? forceUpdate,
  }) {
    return AppConfig(
      featuredEnabled: featuredEnabled ?? this.featuredEnabled,
      featuredBadge: featuredBadge ?? this.featuredBadge,
      featuredTitle: featuredTitle ?? this.featuredTitle,
      featuredSubtitle: featuredSubtitle ?? this.featuredSubtitle,
      featuredCategory: featuredCategory ?? this.featuredCategory,
      featuredButtonText: featuredButtonText ?? this.featuredButtonText,
      featuredImageData: featuredImageData ?? this.featuredImageData,
      announcementEnabled: announcementEnabled ?? this.announcementEnabled,
      announcementText: announcementText ?? this.announcementText,
      qrisImageData: qrisImageData ?? this.qrisImageData,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      latestVersion: latestVersion ?? this.latestVersion,
      updateMessage: updateMessage ?? this.updateMessage,
      updateUrl: updateUrl ?? this.updateUrl,
      forceUpdate: forceUpdate ?? this.forceUpdate,
    );
  }

  Map<String, dynamic> toJson() => {
        'featuredEnabled': featuredEnabled,
        'featuredBadge': featuredBadge,
        'featuredTitle': featuredTitle,
        'featuredSubtitle': featuredSubtitle,
        'featuredCategory': featuredCategory,
        'featuredButtonText': featuredButtonText,
        'featuredImageData': featuredImageData,
        'announcementEnabled': announcementEnabled,
        'announcementText': announcementText,
        'qrisImageData': qrisImageData,
        'paymentMethods': paymentMethods.map((m) => m.toJson()).toList(),
        'latestVersion': latestVersion,
        'updateMessage': updateMessage,
        'updateUrl': updateUrl,
        'forceUpdate': forceUpdate,
      };

  factory AppConfig.fromJson(Map<String, dynamic> j) {
    final rawMethods = j['paymentMethods'];
    final methods = rawMethods is List && rawMethods.isNotEmpty
        ? rawMethods
            .whereType<Map>()
            .map((m) => PaymentMethodConfig.fromJson(Map<String, dynamic>.from(m)))
            .toList()
        : defaultPaymentMethods;
    return AppConfig(
      featuredEnabled: j['featuredEnabled'] as bool? ?? true,
      featuredBadge: j['featuredBadge']?.toString() ?? 'LAYANAN UNGGULAN',
      featuredTitle: j['featuredTitle']?.toString() ?? 'Jasa Desain Grafis',
      featuredSubtitle: j['featuredSubtitle']?.toString() ??
          'Mulai dari Rp 25.000 • Pengerjaan Cepat',
      featuredCategory: j['featuredCategory']?.toString() ?? 'Desain Grafis',
      featuredButtonText:
          j['featuredButtonText']?.toString() ?? 'Pesan Sekarang >',
      featuredImageData: j['featuredImageData']?.toString() ?? '',
      announcementEnabled: j['announcementEnabled'] as bool? ?? false,
      announcementText: j['announcementText']?.toString() ?? '',
      qrisImageData: j['qrisImageData']?.toString() ?? '',
      paymentMethods: methods,
      latestVersion: j['latestVersion']?.toString() ??
          AppConfigService.currentAppVersion,
      updateMessage: j['updateMessage']?.toString() ?? '',
      updateUrl: j['updateUrl']?.toString() ?? '',
      forceUpdate: j['forceUpdate'] as bool? ?? false,
    );
  }
}

/// Mengelola konfigurasi konten aplikasi yang dapat diedit Admin:
/// Layanan Unggulan, pengumuman beranda, dan notifikasi update versi aplikasi.
class AppConfigService extends ChangeNotifier {
  AppConfigService._();
  static final instance = AppConfigService._();

  static const currentAppVersion = '1.0.1';
  static const _key = 'app_config_v1';
  static const _dismissedVersionKey = 'dismissed_update_version_v1';

  AppConfig _config = const AppConfig();
  String? _dismissedVersion;
  StreamSubscription? _sub;

  /// Mengaktifkan sinkronisasi real-time konten beranda, gambar, QRIS,
  /// metode pembayaran, dan notice update aplikasi dari Admin.
  void startRealtimeSync() {
    if (_sub != null || !FirestoreSync.instance.isAvailable) return;
    _sub = FirestoreSync.instance.watchDoc('app_config', 'main', (data) async {
      if (data == null) return;
      _config = AppConfig.fromJson(data);
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode(_config.toJson()));
      notifyListeners();
    });
  }

  AppConfig get config => _config;

  bool get hasUpdate =>
      isNewerVersion(_config.latestVersion, currentAppVersion) &&
      (_config.forceUpdate || _dismissedVersion != _config.latestVersion);

  /// Membandingkan dua string versi semantik (mis. `1.0.1` > `1.0.0`).
  static bool isNewerVersion(String latest, String current) {
    final lParts = latest.trim().split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.trim().split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = lParts.length > cParts.length ? lParts.length : cParts.length;
    for (var i = 0; i < maxLen; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _dismissedVersion = p.getString(_dismissedVersionKey);
    final raw = p.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _config = AppConfig.fromJson(map);
      } catch (_) {
        _config = const AppConfig();
      }
    }

    // Sinkronkan dari Cloud Firestore jika tersedia.
    final remoteDocs = await FirestoreSync.instance.getCollection('app_config');
    if (remoteDocs != null) {
      for (final d in remoteDocs) {
        if (d['id'] == 'main') {
          _config = AppConfig.fromJson(d);
          await p.setString(_key, jsonEncode(_config.toJson()));
          break;
        }
      }
    }
    notifyListeners();
  }

  Future<void> updateConfig(AppConfig next) async {
    _config = next;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(_config.toJson()));
    await FirestoreSync.instance.setDoc('app_config', 'main', _config.toJson());
    notifyListeners();
  }

  Future<void> dismissUpdateNotice(String version) async {
    _dismissedVersion = version;
    final p = await SharedPreferences.getInstance();
    await p.setString(_dismissedVersionKey, version);
    notifyListeners();
  }
}
