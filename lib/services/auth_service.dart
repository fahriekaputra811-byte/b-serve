import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Auth lokal untuk tahap awal (tanpa server).
/// Nanti ganti isi method-nya dengan API / Firebase,
/// tampilan (screen) tidak perlu diubah.
class AuthService {
  AuthService._();
  static final instance = AuthService._();

  static const _usersKey = 'users';
  static const _sessionKey = 'session_email';

  Map<String, dynamic> _loadUsers(SharedPreferences p) =>
      jsonDecode(p.getString(_usersKey) ?? '{}') as Map<String, dynamic>;

  /// Return null jika sukses, atau pesan error.
  Future<String?> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    final key = email.trim().toLowerCase();
    final phoneTaken = users.values.any((u) => u['phone'] == phone.trim());
    if (users.containsKey(key) || phoneTaken) {
      return 'Email atau No. HP sudah terdaftar';
    }
    users[key] = {
      'name': name.trim(),
      'phone': phone.trim(),
      'password': password, // TODO: hash / pindah ke backend
    };
    await p.setString(_usersKey, jsonEncode(users));
    await p.setString(_sessionKey, key);
    return null;
  }

  Future<String?> login(String identifier, String password) async {
    final p = await SharedPreferences.getInstance();
    final users = _loadUsers(p);
    final id = identifier.trim().toLowerCase();
    String? foundKey;
    for (final e in users.entries) {
      if (e.key == id || e.value['phone'] == identifier.trim()) {
        foundKey = e.key;
      }
    }
    if (foundKey == null) return 'Akun tidak ditemukan';
    if (users[foundKey]['password'] != password) return 'Password salah';
    await p.setString(_sessionKey, foundKey);
    return null;
  }

  /// Email user yang sedang login (null = belum login).
  Future<String?> currentEmail() async =>
      (await SharedPreferences.getInstance()).getString(_sessionKey);

  /// Data profil: name, email, phone.
  Future<Map<String, String>?> currentProfile() async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString(_sessionKey);
    if (email == null) return null;
    final u = _loadUsers(p)[email];
    if (u == null) return null;
    return {'name': u['name'], 'email': email, 'phone': u['phone']};
  }

  Future<String?> currentUser() async => (await currentProfile())?['name'];

  Future<void> logout() async =>
      (await SharedPreferences.getInstance()).remove(_sessionKey);
}
