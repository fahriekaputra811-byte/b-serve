import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/order_service.dart';
import '../notification/notification_screen.dart';
import '../order/order_screen.dart';
import '../profile/profile_screen.dart';
import 'home_tab.dart';

/// Kerangka utama: hanya mengatur bottom navigation.
/// Isi tiap tab ada di file masing-masing.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final _pages = const [
    HomeTab(),
    OrderScreen(),
    NotificationScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    OrderService.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: OrderService.instance,
      builder: (context, _) {
        final activeOrders = OrderService.instance.activeCount;
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(child: IndexedStack(index: _index, children: _pages)),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.primary,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white60,
            items: [
              const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: activeOrders > 0,
                  label: Text('$activeOrders'),
                  child: const Icon(Icons.inventory_2),
                ),
                label: 'Pesanan',
              ),
              const BottomNavigationBarItem(
                  icon: Icon(Icons.notifications), label: 'Notifikasi'),
              const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
            ],
          ),
        );
      },
    );
  }
}
