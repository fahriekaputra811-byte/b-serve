import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../services/app_config_service.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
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
    await AppConfigService.instance.load();

    final profile = await AuthService.instance.currentProfile();

    // Aktifkan sinkronisasi real-time lintas perangkat (Cloud Firestore).
    final isAdmin = profile?['role'] == 'admin';
    final email = profile?['email'];
    AuthService.instance.startRealtimeSync();
    SellerServiceRepo.instance.startRealtimeSync();
    OrderService.instance.startRealtimeSync(userEmail: email, isAdmin: isAdmin);
    NotificationService.instance.startRealtimeSync(userEmail: email, isAdmin: isAdmin);
    AppConfigService.instance.startRealtimeSync();
    ChatService.instance.startRealtimeSync(userEmail: email);

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final targetRoute = switch (profile?['role']) {
      'admin' => AppRoutes.admin,
      'seller' => AppRoutes.seller,
      _ => AppRoutes.home,
    };
    final builder = AppRoutes.routes[targetRoute] ?? AppRoutes.routes[AppRoutes.home]!;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (ctx, animation, secondaryAnimation) => builder(ctx),
        transitionsBuilder: (ctx, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
          return ColoredBox(
            color: const Color(0xFF1A1636),
            child: FadeTransition(opacity: fade, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _anim, curve: Curves.easeOutBack);
    return Scaffold(
      backgroundColor: const Color(0xFF1A1636),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF14112B),
              Color(0xFF2D235C),
              Color(0xFF5B54C0),
            ],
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
                      color: const Color(0xFF16132E),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.35),
                          blurRadius: 32,
                          spreadRadius: 2,
                          offset: const Offset(0, 12),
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
                          color: AppColors.accent,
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
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Jasa Kreatif, Solusi Digital, dalam Satu Aplikasi',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFD6CFF7),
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
