import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/dispute_service.dart';
import '../../services/notification_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../services/seller_service_repo.dart';
import '../../services/withdrawal_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void initState() {
    super.initState();
    _decideRoute();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _decideRoute() async {
    await AuthService.instance.ensureDemoAccounts();
    await OrderService.instance.seedDemoOrdersIfEmpty();
    await SellerServiceRepo.instance.load();
    await ReviewService.instance.load();
    await DisputeService.instance.load();
    await WithdrawalService.instance.load();
    await NotificationService.instance.load();

    final profile = await AuthService.instance.currentProfile();

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Halaman awal langsung membuka Home publik meskipun belum login.
    if (profile == null) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
      return;
    }

    final route = switch (profile['role']) {
      'admin' => AppRoutes.admin,
      'seller' => AppRoutes.seller,
      _ => AppRoutes.home,
    };
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _anim, curve: Curves.easeOutBack);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFF3F1FC)],
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.85, end: 1.0).animate(curve),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.16),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'flutter_assets/images/logo.jpeg',
                        width: 130,
                        height: 130,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.design_services,
                          size: 100,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'B-serve',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                  const Text(
                    'Jasa Kreatif, Solusi Digital, dalam Satu Aplikasi',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
