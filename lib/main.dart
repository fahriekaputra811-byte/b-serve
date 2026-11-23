import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Tambahkan import Firebase Core
import 'firebase_options.dart';                     // 2. Tambahkan import file konfigurasi

import 'core/constants/app_colors.dart';
import 'core/routes/app_routes.dart';

void main() async {
  // 3. Wajib ada sebelum inisialisasi async
  WidgetsFlutterBinding.ensureInitialized();

  // 4. Inisialisasi Firebase berdasarkan platform (Android, Windows, dll)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const BServeApp());
}

class BServeApp extends StatelessWidget {
  const BServeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'B-serve',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      ),
      initialRoute: AppRoutes.splash,
      routes: AppRoutes.routes,
    );
  }
}