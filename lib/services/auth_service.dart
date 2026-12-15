import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firestore_sync.dart';

/// Mengelola autentikasi pengguna (Buyer, Seller, Admin),
/// termasuk akun dummy bawaan dan integrasi Firebase Google / Apple Sign-In.
class AuthService extends ChangeNotifier {
  AuthService._();
  static final instance = AuthService._();

  static const _usersKey = 'users';
  static const _sessionKey = 'session_email';
  static const _seededKey = 'dummy_seeded_v1';
  static const _rememberMeKey = 'remember_me_enabled_v1';
  static const _rememberedEmailKey = 'remembered_email_v1';

  static const adminEmail = 'admin@bserve.id';
  static const sellerDemoEmail = 'penjual@bserve.id';
  static const buyerDemoEmail = 'user@bserve.id';

  Map<String, dynamic> _loadUsers(SharedPreferences p) {
    final raw = p.getString(_usersKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  /// Menyiapkan akun dummy Admin, Penjual, dan Pembeli agar siap diuji.
  Future<void> ensureDemoAccounts() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_seededKey) == true) return;
    final users = _loadUsers(p);

    users.putIfAbsent(
      adminEmail,
      () => {
        'name': 'Admin B-serve',
        'phone': '081100000001',
        'password': 'admin123',
        'role': 'admin',
        'provider': 'local',
      },
    );

    users.putIfAbsent(
      sellerDemoEmail,
      () => {
        'name': 'Raka Studio',
        'phone': '081100000002',
        'password': 'penjual123',
        'role': 'seller',
        'storeName': 'Raka Creative Studio',
        'sellerCategory': 'Desain Grafis',
        'sellerDescription': 'Spesialis desain logo, branding UMKM, dan konten sosmed.',
        'sellerStatus': 'approved',
        'provider': 'local',
      },
    );

    users.putIfAbsent(
      buyerDemoEmail,
      () => {
        'name': 'Siti Pembeli',
        'phone': '081100000003',
        'password': 'user123',
        'role': 'buyer',
        'provider': 'local',
      },
    );

    await p.setString(_usersKey, jsonEncode(users));
    await p.setBool(_seededKey, true);
  }

  /// Return null jika sukses, atau pesan error.
  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String role = 'buyer',
    String? storeName,
    String? sellerCategory,
    String? sellerDescription,
  }) async {
    await ensureDemoAccounts();
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    final key = email.trim().toLowerCase();
    final cleanPhone = phone.trim();
    final phoneTaken = users.values.any((u) => u['phone'] == cleanPhone);
    if (users.containsKey(key) || phoneTaken) {
      return 'Email atau No. HP sudah terdaftar';
    }
    users[key] = {
      'name': name.trim(),
      'phone': cleanPhone,
      'password': password,
      'role': role,
      'provider': 'local',
      if (role == 'seller') ...{
        'storeName': (storeName ?? name).trim(),
        'sellerCategory': sellerCategory ?? 'Desain Grafis',
        'sellerDescription': (sellerDescription ?? '').trim(),
        'sellerStatus': 'pending',
      },
    };
    await p.setString(_usersKey, jsonEncode(users));
    await p.setString(_sessionKey, key);
    await FirestoreSync.instance.setDoc('users', key, Map<String, dynamic>.from(users[key] as Map));
    notifyListeners();
    return null;
  }

  Future<String?> login(String identifier, String password) async {
    await ensureDemoAccounts();
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    final id = identifier.trim().toLowerCase();
    final rawId = identifier.trim();
    String? foundKey;
    for (final e in users.entries) {
      if (e.key == id || e.value['phone'] == rawId) {
        foundKey = e.key;
        break;
      }
    }
    if (foundKey == null) return 'Akun tidak ditemukan';
    if (users[foundKey]['password'] != password) return 'Password salah';
    await p.setString(_sessionKey, foundKey);
    notifyListeners();
    return null;
  }

  /// Integrasi Firebase Auth untuk Login Google.
  Future<String?> loginWithGoogle() => _loginWithFirebaseProvider(
        providerName: 'Google',
        authProvider: GoogleAuthProvider()..addScope('email'),
      );

  /// Integrasi Firebase Auth untuk Login Apple ID.
  Future<String?> loginWithApple() => _loginWithFirebaseProvider(
        providerName: 'Apple',
        authProvider: AppleAuthProvider()
          ..addScope('email')
          ..addScope('name'),
      );

  Future<String?> _loginWithFirebaseProvider({
    required String providerName,
    required AuthProvider authProvider,
  }) async {
    if (Firebase.apps.isEmpty) {
      return 'Firebase belum terinisialisasi pada perangkat ini';
    }
    if (!kIsWeb &&
        defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return 'Login $providerName melalui Firebase hanya tersedia di Android, iOS, dan Web';
    }

    try {
      final auth = FirebaseAuth.instance;
      final UserCredential credential = kIsWeb
          ? await auth.signInWithPopup(authProvider)
          : await auth.signInWithProvider(authProvider);

      final user = credential.user;
      if (user == null) return 'Login $providerName dibatalkan';

      final email = (user.email ?? '${user.uid}@$providerName.firebase.local')
          .trim()
          .toLowerCase();
      final displayName = (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : email.split('@').first;

      await ensureDemoAccounts();
      final p = await SharedPreferences.getInstance();
      final users = _loadUsers(p);
      final existing = users[email] as Map<String, dynamic>?;

      users[email] = {
        'name': existing?['name'] ?? displayName,
        'phone': existing?['phone'] ?? (user.phoneNumber ?? '-'),
        'password': existing?['password'] ?? '',
        'role': existing?['role'] ?? 'buyer',
        'provider': providerName.toLowerCase(),
        if (existing?['storeName'] != null) 'storeName': existing!['storeName'],
        if (existing?['sellerCategory'] != null)
          'sellerCategory': existing!['sellerCategory'],
        if (existing?['sellerDescription'] != null)
          'sellerDescription': existing!['sellerDescription'],
        if (existing?['sellerStatus'] != null)
          'sellerStatus': existing!['sellerStatus'],
      };

      await p.setString(_usersKey, jsonEncode(users));
      await p.setString(_sessionKey, email);
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'canceled') {
        return 'Login $providerName dibatalkan oleh pengguna';
      }
      if (e.code == 'operation-not-allowed') {
        return 'Provider $providerName belum diaktifkan di Firebase Console';
      }
      return e.message ?? 'Gagal login dengan $providerName (${e.code})';
    } catch (e) {
      return 'Gagal login $providerName: $e';
    }
  }

  /// Mengubah akun pembeli yang sedang login menjadi penjual.
  Future<String?> upgradeToSeller({
    required String storeName,
    required String category,
    required String description,
  }) async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString(_sessionKey);
    if (email == null) return 'Sesi tidak ditemukan';
    final users = _loadUsers(p);
    final current = users[email];
    if (current == null) return 'Akun tidak ditemukan';

    users[email] = {
      ...Map<String, dynamic>.from(current as Map),
      'role': 'seller',
      'storeName': storeName.trim(),
      'sellerCategory': category,
      'sellerDescription': description.trim(),
      'sellerStatus': 'pending',
    };
    await p.setString(_usersKey, jsonEncode(users));
    notifyListeners();
    return null;
  }

  /// Admin: menyetujui atau menolak pengajuan penjual (dengan alasan).
  Future<void> updateSellerStatus(
    String email,
    String sellerStatus, {
    String rejectionReason = '',
  }) async {
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    final target = users[email];
    if (target == null) return;
    users[email] = {
      ...Map<String, dynamic>.from(target as Map),
      'sellerStatus': sellerStatus,
      if (rejectionReason.isNotEmpty) 'sellerRejectionReason': rejectionReason,
    };
    await p.setString(_usersKey, jsonEncode(users));
    notifyListeners();
  }

  /// Admin: mengambil semua daftar pengguna terdaftar.
  Future<List<Map<String, String>>> allUsers() async {
    await ensureDemoAccounts();
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    return users.entries.map((e) {
      final m = Map<String, dynamic>.from(e.value as Map);
      return {
        'email': e.key,
        'name': m['name']?.toString() ?? '',
        'phone': m['phone']?.toString() ?? '',
        'role': m['role']?.toString() ?? 'buyer',
        'storeName': m['storeName']?.toString() ?? '',
        'sellerCategory': m['sellerCategory']?.toString() ?? '',
        'sellerDescription': m['sellerDescription']?.toString() ?? '',
        'sellerStatus': m['sellerStatus']?.toString() ?? '',
        'provider': m['provider']?.toString() ?? 'local',
      };
    }).toList();
  }

  /// Perbarui nama, nomor HP, bio, dan tema/foto profil akun yang sedang login.
  Future<String?> updateProfile({
    required String name,
    required String phone,
    String? bio,
    int? coverIndex,
    int? avatarIndex,
    String? profileImageBase64,
    String? coverImageBase64,
    String? coverVideoUrl,
    bool removeProfileImage = false,
    bool removeCoverImage = false,
    bool removeCoverVideo = false,
  }) async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString(_sessionKey);
    if (email == null) return 'Sesi tidak ditemukan';
    final users = _loadUsers(p);
    final current = users[email];
    if (current == null) return 'Akun tidak ditemukan';

    final cleanPhone = phone.trim();
    if (cleanPhone.isNotEmpty && cleanPhone != '-') {
      final phoneTaken = users.entries.any(
        (e) => e.key != email && e.value['phone'] == cleanPhone,
      );
      if (phoneTaken) {
        return 'Nomor HP sudah digunakan akun lain';
      }
    }

    final updated = Map<String, dynamic>.from(current as Map);
    updated['name'] = name.trim();
    updated['phone'] = cleanPhone;
    if (bio != null) updated['bio'] = bio.trim();
    if (coverIndex != null) updated['coverIndex'] = coverIndex.toString();
    if (avatarIndex != null) updated['avatarIndex'] = avatarIndex.toString();
    if (removeProfileImage) {
      updated.remove('profileImageBase64');
    } else if (profileImageBase64 != null) {
      updated['profileImageBase64'] = profileImageBase64;
    }
    if (removeCoverImage) {
      updated.remove('coverImageBase64');
    } else if (coverImageBase64 != null) {
      updated['coverImageBase64'] = coverImageBase64;
    }
    if (removeCoverVideo) {
      updated.remove('coverVideoUrl');
    } else if (coverVideoUrl != null) {
      updated['coverVideoUrl'] = coverVideoUrl;
    }

    users[email] = updated;
    await p.setString(_usersKey, jsonEncode(users));
    await FirestoreSync.instance.setDoc('users', email, updated);
    notifyListeners();
    return null;
  }

  /// Reset password berdasarkan kecocokan email dan nomor HP terdaftar.
  Future<String?> resetPassword({
    required String email,
    required String phone,
    required String newPassword,
  }) async {
    await ensureDemoAccounts();
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    final key = email.trim().toLowerCase();
    final user = users[key];
    if (user == null || user['phone'] != phone.trim()) {
      return 'Email dan Nomor HP tidak cocok';
    }
    users[key] = {
      ...Map<String, dynamic>.from(user as Map),
      'password': newPassword,
    };
    await p.setString(_usersKey, jsonEncode(users));
    return null;
  }

  /// Remember Me: hanya menyimpan email (tidak pernah menyimpan password plaintext).
  Future<void> setRememberMe(bool remember, String email) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_rememberMeKey, remember);
    if (remember && email.trim().isNotEmpty) {
      await p.setString(_rememberedEmailKey, email.trim().toLowerCase());
    } else {
      await p.remove(_rememberedEmailKey);
    }
  }

  Future<bool> isRememberMeEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_rememberMeKey) ?? true;

  Future<String?> rememberedEmail() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool(_rememberMeKey) == false) return null;
    return p.getString(_rememberedEmailKey);
  }

  /// Ambil profil publik pengguna/seller berdasarkan email.
  Future<Map<String, String>?> profileByEmail(String email) async {
    await ensureDemoAccounts();
    final p = await SharedPreferences.getInstance();
    final key = email.trim().toLowerCase();
    final u = _loadUsers(p)[key];
    if (u == null) return null;
    return {
      'name': u['name']?.toString() ?? '',
      'email': key,
      'phone': u['phone']?.toString() ?? '',
      'role': u['role']?.toString() ?? 'buyer',
      'storeName': u['storeName']?.toString() ?? '',
      'sellerCategory': u['sellerCategory']?.toString() ?? '',
      'sellerDescription': u['sellerDescription']?.toString() ?? '',
      'sellerStatus': u['sellerStatus']?.toString() ?? '',
      'sellerRejectionReason': u['sellerRejectionReason']?.toString() ?? '',
      'provider': u['provider']?.toString() ?? 'local',
      'bio': u['bio']?.toString() ?? '',
      'coverIndex': u['coverIndex']?.toString() ?? '0',
      'avatarIndex': u['avatarIndex']?.toString() ?? '0',
      'profileImageBase64': u['profileImageBase64']?.toString() ?? '',
      'coverImageBase64': u['coverImageBase64']?.toString() ?? '',
      'coverVideoUrl': u['coverVideoUrl']?.toString() ?? '',
    };
  }

  /// Email user yang sedang login (null = belum login).
  Future<String?> currentEmail() async =>
      (await SharedPreferences.getInstance()).getString(_sessionKey);

  /// Data profil lengkap termasuk role dan info penjual.
  Future<Map<String, String>?> currentProfile() async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString(_sessionKey);
    if (email == null) return null;
    final u = _loadUsers(p)[email];
    if (u == null) return null;
    return {
      'name': u['name']?.toString() ?? '',
      'email': email,
      'phone': u['phone']?.toString() ?? '',
      'role': u['role']?.toString() ?? 'buyer',
      'storeName': u['storeName']?.toString() ?? '',
      'sellerCategory': u['sellerCategory']?.toString() ?? '',
      'sellerDescription': u['sellerDescription']?.toString() ?? '',
      'sellerStatus': u['sellerStatus']?.toString() ?? '',
      'provider': u['provider']?.toString() ?? 'local',
      'bio': u['bio']?.toString() ?? '',
      'coverIndex': u['coverIndex']?.toString() ?? '0',
      'avatarIndex': u['avatarIndex']?.toString() ?? '0',
      'profileImageBase64': u['profileImageBase64']?.toString() ?? '',
      'coverImageBase64': u['coverImageBase64']?.toString() ?? '',
      'coverVideoUrl': u['coverVideoUrl']?.toString() ?? '',
    };
  }

  Future<String> currentRole() async =>
      (await currentProfile())?['role'] ?? 'buyer';

  Future<String?> currentUser() async => (await currentProfile())?['name'];

  Future<void> logout() async {
    await (await SharedPreferences.getInstance()).remove(_sessionKey);
    if (Firebase.apps.isNotEmpty) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
    notifyListeners();
  }
}
