import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';

/// Tab "Profil" (halaman user).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.instance.logout();
    OrderService.instance.clear();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  void _soon(BuildContext context) => ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Fitur segera hadir')));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String>?>(
      future: AuthService.instance.currentProfile(),
      builder: (context, snap) {
        final p = snap.data;
        if (p == null) return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.primary,
                child: Text(p['name']![0].toUpperCase(),
                    style: const TextStyle(fontSize: 36, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(p['name']!,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.dark)),
            ),
            const SizedBox(height: 20),
            ListTile(leading: const Icon(Icons.email, color: AppColors.primary), title: Text(p['email']!)),
            ListTile(leading: const Icon(Icons.phone, color: AppColors.primary), title: Text(p['phone']!)),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.edit, color: AppColors.primary),
              title: const Text('Edit Profil'),
              onTap: () => _soon(context),
            ),
            ListTile(
              leading: const Icon(Icons.help_outline, color: AppColors.primary),
              title: const Text('Bantuan'),
              onTap: () => _soon(context),
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red)),
              onTap: () => _logout(context),
            ),
          ],
        );
      },
    );
  }
}
