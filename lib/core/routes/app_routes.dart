import 'package:flutter/material.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/seller/seller_register_screen.dart';
import '../../features/seller/seller_screen.dart';
import '../../features/splash/splash_screen.dart';

class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const admin = '/admin';
  static const seller = '/seller';
  static const sellerRegister = '/seller-register';

  static final Map<String, WidgetBuilder> routes = {
    splash: (_) => const SplashScreen(),
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    home: (_) => const HomeScreen(),
    admin: (_) => const AdminScreen(),
    seller: (_) => const SellerScreen(),
    sellerRegister: (_) => const SellerRegisterScreen(),
  };
}
