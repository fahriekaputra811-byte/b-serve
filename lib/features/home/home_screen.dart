import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/image_helper.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/notification_service.dart';
import '../../services/order_service.dart';
import '../auth/login_screen.dart';
import '../chat/chat_list_screen.dart';
import '../notification/notification_screen.dart';
import '../order/order_screen.dart';
import '../profile/profile_screen.dart';
import '../seller/seller_register_screen.dart';
import 'explore_people_screen.dart';
import 'home_tab.dart';

/// Kerangka utama: mendukung Home publik tanpa login, Hamburger Menu (Drawer) ala Facebook,
/// serta tab privat (Pesanan, Notifikasi, Profil) yang dilindungi pengecekan autentikasi.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;
  String? _email;
  Map<String, String>? _profile;

  @override
  void initState() {
    super.initState();
    _syncAuth();
    AuthService.instance.addListener(_syncAuth);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_syncAuth);
    super.dispose();
  }

  Future<void> _syncAuth() async {
    final email = await AuthService.instance.currentEmail();
    final profile = await AuthService.instance.currentProfile();
    await OrderService.instance.load();
    await NotificationService.instance.load();
    if (email != null && email.isNotEmpty) {
      final isAdmin = profile?['role'] == 'admin';
      OrderService.instance.startRealtimeSync(userEmail: email, isAdmin: isAdmin);
      NotificationService.instance.startRealtimeSync(userEmail: email, isAdmin: isAdmin);
      ChatService.instance.startRealtimeSync(userEmail: email);
    }
    if (!mounted) return;
    setState(() {
      _email = email;
      _profile = profile;
    });
  }

  Future<void> _onTapTab(int i) async {
    // Tab 0 (Home) dan Tab 1 (Toko/Orang) terbuka publik tanpa login.
    if (i > 1 && _email == null) {
      final loggedIn = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(returnToPrevious: true),
        ),
      );
      if (loggedIn == true && mounted) {
        setState(() => _index = i);
      }
      return;
    }
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = _email != null;
    final pages = [
      HomeTab(onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer()),
      ExplorePeopleScreen(
          onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer()),
      isLoggedIn ? const OrderScreen() : _buildGuestPrompt('Pesanan Saya'),
      isLoggedIn
          ? const NotificationScreen()
          : _buildGuestPrompt('Notifikasi'),
      isLoggedIn ? const ProfileScreen() : _buildGuestPrompt('Profil'),
    ];

    return ListenableBuilder(
      listenable: Listenable.merge([
        OrderService.instance,
        NotificationService.instance,
      ]),
      builder: (context, _) {
        final activeOrders = OrderService.instance.activeCount;
        final unreadNotifs = _email == null
            ? 0
            : NotificationService.instance.unreadCount(_email!);

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.white,
          drawer: _buildDrawer(isLoggedIn, activeOrders, unreadNotifs),
          body: SafeArea(child: IndexedStack(index: _index, children: pages)),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _index,
            onTap: _onTapTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.primary,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white60,
            items: [
              const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              const BottomNavigationBarItem(
                  icon: Icon(Icons.person_search), label: 'Toko/Orang'),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: activeOrders > 0,
                  label: Text('$activeOrders'),
                  child: const Icon(Icons.inventory_2),
                ),
                label: 'Pesanan',
              ),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: unreadNotifs > 0,
                  label: Text('$unreadNotifs'),
                  child: const Icon(Icons.notifications),
                ),
                label: 'Notifikasi',
              ),
              const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawer(bool isLoggedIn, int activeOrders, int unreadNotifs) {
    final name = _profile?['name']?.isNotEmpty == true
        ? _profile!['name']!
        : 'Tamu B-serve';
    final email = _profile?['email'] ?? 'Belum login';

    return Drawer(
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.accent],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipOval(
                  child: ImageHelper.buildImageOrFallback(
                    base64Data: _profile?['profileImageBase64'],
                    width: 64,
                    height: 64,
                    fallback: CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      child: Text(
                        name[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  email,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home, color: AppColors.primary),
            title: const Text('Beranda Marketplace'),
            onTap: () {
              Navigator.pop(context);
              _onTapTab(0);
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_search, color: AppColors.primary),
            title: const Text('Cari Toko & Orang'),
            onTap: () {
              Navigator.pop(context);
              _onTapTab(1);
            },
          ),
          ListTile(
            leading: const Icon(Icons.inventory_2, color: AppColors.primary),
            title: const Text('Pesanan Saya'),
            trailing: activeOrders > 0
                ? CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.primary,
                    child: Text('$activeOrders',
                        style: const TextStyle(color: Colors.white, fontSize: 11)),
                  )
                : null,
            onTap: () {
              Navigator.pop(context);
              _onTapTab(2);
            },
          ),
          ListTile(
            leading: const Icon(Icons.notifications, color: AppColors.primary),
            title: const Text('Notifikasi'),
            trailing: unreadNotifs > 0
                ? CircleAvatar(
                    radius: 11,
                    backgroundColor: Colors.red,
                    child: Text('$unreadNotifs',
                        style: const TextStyle(color: Colors.white, fontSize: 11)),
                  )
                : null,
            onTap: () {
              Navigator.pop(context);
              _onTapTab(3);
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
            title: const Text('Pesan / Chat Penjual'),
            onTap: () {
              Navigator.pop(context);
              if (!isLoggedIn) {
                Navigator.pushNamed(context, AppRoutes.login);
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatListScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.storefront, color: Colors.teal),
            title: const Text('Daftar Jadi Penjual'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SellerRegisterScreen(isUpgrade: isLoggedIn),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_outline, color: AppColors.primary),
            title: const Text('Profil & Pengaturan'),
            onTap: () {
              Navigator.pop(context);
              _onTapTab(4);
            },
          ),
          const Divider(),
          if (!isLoggedIn)
            ListTile(
              leading: const Icon(Icons.login, color: AppColors.primary),
              title: const Text('Login / Daftar'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.login);
              },
            )
          else
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(context);
                await AuthService.instance.logout();
                OrderService.instance.clear();
                if (!mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                    context, AppRoutes.login, (_) => false);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildGuestPrompt(String title) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 56, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(
              'Login untuk mengakses $title',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Login Sekarang'),
            ),
          ],
        ),
      ),
    );
  }
}
