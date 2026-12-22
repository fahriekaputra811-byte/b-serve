import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bserve/features/admin/admin_screen.dart';
import 'package:bserve/features/auth/login_screen.dart';
import 'package:bserve/features/home/category_services_screen.dart';
import 'package:bserve/features/home/explore_people_screen.dart';
import 'package:bserve/features/home/home_screen.dart';
import 'package:bserve/features/home/home_tab.dart';
import 'package:bserve/features/notification/notification_screen.dart';
import 'package:bserve/features/order/order_form_screen.dart';
import 'package:bserve/features/order/order_screen.dart';
import 'package:bserve/features/payment/payment_screen.dart';
import 'package:bserve/features/profile/profile_screen.dart';
import 'package:bserve/features/seller/seller_profile_screen.dart';
import 'package:bserve/features/seller/seller_register_screen.dart';
import 'package:bserve/features/seller/seller_screen.dart';
import 'package:bserve/main.dart';
import 'package:bserve/models/order_model.dart';
import 'package:bserve/models/service_category.dart';
import 'package:bserve/services/auth_service.dart';
import 'package:bserve/services/order_service.dart';
import 'package:bserve/services/seller_service_repo.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('BServeApp renders SplashScreen and navigates to public HomeScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BServeApp());

    expect(find.text('B-serve'), findsOneWidget);
    expect(
      find.text('Jasa Kreatif, Solusi Digital, dalam Satu Aplikasi'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(HomeTab), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('LoginScreen validates empty fields', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.tap(find.text('Login'));
    await tester.pump();

    expect(find.text('Email / No. HP wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    expect(find.text('Google'), findsNothing);
    expect(find.text('Apple'), findsNothing);
    expect(find.text('Akun Demo Cepat (Klik untuk isi):'), findsNothing);
  });

  testWidgets('HomeTab filters service categories by search query',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HomeTab())));
    await tester.pumpAndSettle();

    expect(find.text('Desain Grafis'), findsOneWidget);
    expect(find.text('Fotografi'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Web');
    await tester.pump();

    expect(find.text('Buat Web'), findsOneWidget);
    expect(find.text('Fotografi'), findsNothing);
  });

  testWidgets('OrderFormScreen updates total price when package changes',
      (WidgetTester tester) async {
    final category = ServiceCategory.all[0]; // Desain Grafis, base 25000
    await tester.pumpWidget(
      MaterialApp(home: OrderFormScreen(category: category)),
    );

    expect(find.text('Rp 25.000'), findsOneWidget);

    await tester.tap(find.text('Standard • Rp 50.000'));
    await tester.pump();
    expect(find.text('Rp 50.000'), findsOneWidget);

    await tester.tap(find.text('Premium • Rp 100.000'));
    await tester.pump();
    expect(find.text('Rp 100.000'), findsOneWidget);
  });

  testWidgets('PaymentScreen shows QRIS template, E-Wallet, and Bank options',
      (WidgetTester tester) async {
    const order = OrderModel(
      id: '999',
      service: 'Desain Grafis',
      package: 'Basic',
      note: 'Logo toko',
      deadline: '25/12/2026',
      total: 25000,
    );

    await tester.pumpWidget(const MaterialApp(home: PaymentScreen(order: order)));
    await tester.pumpAndSettle();
    expect(find.text('Pembayaran Pesanan'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('TEMPLATE BARCODE QR'), 200);
    expect(find.text('TEMPLATE BARCODE QR'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('E-Wallet'), -200);
    await tester.tap(find.text('E-Wallet'));
    await tester.pump();
    expect(find.text('DANA'), findsOneWidget);
    expect(find.text('OVO'), findsOneWidget);

    await tester.tap(find.text('Bank'));
    await tester.pump();
    expect(find.text('BCA Virtual Account'), findsOneWidget);
  });

  testWidgets('OrderScreen restricts process/finish buttons to Admin only',
      (WidgetTester tester) async {
    await AuthService.instance
        .login(AuthService.buyerDemoEmail, 'user123');
    await OrderService.instance.load();
    await OrderService.instance.add(const OrderModel(
      id: 'ord-buyer-1',
      service: 'Desain Grafis',
      package: 'Basic',
      note: 'Logo simpel',
      deadline: '28/12/2026',
      total: 25000,
    ));

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: OrderScreen())));
    await tester.pumpAndSettle();

    expect(find.text('Bayar Sekarang'), findsOneWidget);
    expect(find.text('Proses Pesanan'), findsNothing);
    expect(find.text('Tandai Selesai'), findsNothing);
  });

  testWidgets('AdminScreen and SellerScreen render distinct role UIs',
      (WidgetTester tester) async {
    await AuthService.instance.login(AuthService.adminEmail, 'admin123');
    await tester.pumpWidget(const MaterialApp(home: AdminScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Admin Panel • B-serve'), findsOneWidget);
    expect(find.text('Pencairan'), findsOneWidget);
    expect(find.text('Komplain'), findsOneWidget);

    await AuthService.instance
        .login(AuthService.sellerDemoEmail, 'penjual123');
    await tester.pumpWidget(const MaterialApp(home: SellerScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Raka Creative Studio'), findsOneWidget);
    expect(find.text('Tambah Jasa'), findsOneWidget);
  });

  testWidgets('ProfileScreen Edit Profil opens cleanly and updates bio',
      (WidgetTester tester) async {
    await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ProfileScreen())));
    await tester.pumpAndSettle();

    expect(find.text('Ganti Cover'), findsOneWidget);
    await tester.tap(find.text('Ganti Cover'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profil & Tampilan'), findsOneWidget);
    expect(find.text('Background Profil'), findsOneWidget);

    await tester.tap(find.text('Emerald'));
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    final p = await AuthService.instance.currentProfile();
    expect(p?['coverIndex'], '1');
  });

  testWidgets('SellerRegisterScreen renders category dropdown cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SellerRegisterScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Jadi Penjual'), findsOneWidget);
    expect(find.text('Kategori Keahlian Utama'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lainnya (Ketik Mandiri)').last);
    await tester.pumpAndSettle();

    expect(find.text('Ketik kategori jasa Anda (mis. Jasa Make Up)'), findsOneWidget);
  });

  testWidgets('Admin verify payment forwards order to Seller for completion & payout',
      (WidgetTester tester) async {
    await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
    await OrderService.instance.load();
    await OrderService.instance.add(const OrderModel(
      id: 'escrow-ui-1',
      serviceId: 'srv-1',
      service: 'Desain Grafis',
      package: 'Standard',
      note: 'Logo brand kopi',
      deadline: '30/12/2026',
      total: 100000,
      sellerId: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
    ));
    await OrderService.instance.submitPayment(
      orderId: 'escrow-ui-1',
      method: 'QRIS',
    );

    // 1. Admin verifies payment (takes 10% fee, forwards 90% to Seller)
    await AuthService.instance.login(AuthService.adminEmail, 'admin123');
    await tester.pumpWidget(const MaterialApp(home: AdminScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi Lunas & Teruskan ke Seller'), findsOneWidget);
    await tester.tap(find.text('Verifikasi Lunas & Teruskan ke Seller'));
    await tester.pumpAndSettle();

    expect(OrderService.instance.allOrders.first.paymentStatus, 'Lunas');
    expect(OrderService.instance.allOrders.first.adminFee, 10000);
    expect(OrderService.instance.allOrders.first.sellerAmount, 90000);

    // 2. Seller processes and delivers work -> Buyer confirms -> Tersedia
    await AuthService.instance.login(AuthService.sellerDemoEmail, 'penjual123');
    await tester.pumpWidget(const MaterialApp(home: SellerScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesanan Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Proses / Kerjakan'), findsOneWidget);
    await tester.tap(find.text('Proses / Kerjakan'));
    await tester.pumpAndSettle();

    expect(find.text('Kirim Hasil Pekerjaan'), findsOneWidget);
  });

  testWidgets('CategoryServicesScreen filters and sorts services by category',
      (WidgetTester tester) async {
    await SellerServiceRepo.instance.load();
    await tester.pumpWidget(
      MaterialApp(home: CategoryServicesScreen(category: ServiceCategory.all[0])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Desain Grafis'), findsWidgets);
    expect(find.text('Desain Logo Minimalis'), findsOneWidget);
    expect(find.text('Termurah'), findsOneWidget);
  });

  testWidgets('SellerProfileScreen renders product grid with Ikuti & Chat',
      (WidgetTester tester) async {
    await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
    await SellerServiceRepo.instance.load();
    await tester.pumpWidget(
      const MaterialApp(
        home: SellerProfileScreen(sellerEmail: AuthService.sellerDemoEmail),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Raka Creative Studio'), findsWidgets);
    expect(find.text('Pengikut'), findsOneWidget);
    expect(find.text('Ikuti'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
  });

  testWidgets('HomeScreen opens Facebook-style hamburger drawer and Notification opens PaymentScreen',
      (WidgetTester tester) async {
    await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
    await OrderService.instance.load();
    await OrderService.instance.add(const OrderModel(
      id: 'notif-pay-1',
      serviceId: 'srv-1',
      service: 'Desain Grafis',
      package: 'Basic',
      note: 'Logo',
      deadline: '30/12/2026',
      total: 25000,
      sellerId: AuthService.sellerDemoEmail,
      sellerName: 'Raka Creative Studio',
    ));

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Beranda Marketplace'), findsOneWidget);
    expect(find.text('Pesan / Chat Penjual'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: NotificationScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Pesanan Berhasil Dibuat'), findsWidgets);

    await tester.tap(find.text('Pesanan Berhasil Dibuat').first);
    await tester.pumpAndSettle();
    expect(find.byType(PaymentScreen), findsOneWidget);
  });

  testWidgets('ExplorePeopleScreen searches and filters stores & sellers directly',
      (WidgetTester tester) async {
    await AuthService.instance.ensureDemoAccounts();
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: ExplorePeopleScreen())));
    await tester.pumpAndSettle();

    expect(find.text('Cari Toko & Orang'), findsOneWidget);
    expect(find.text('Raka Creative Studio'), findsOneWidget);

    await tester.tap(find.text('Verified'));
    await tester.pump();
    expect(find.text('Raka Creative Studio'), findsOneWidget);
  });

  testWidgets('CategoryServicesScreen blocks ordering when category has no sellers',
      (WidgetTester tester) async {
    await SellerServiceRepo.instance.load();
    final emptyCat = ServiceCategory.all.firstWhere(
      (c) => !SellerServiceRepo.instance.services
          .any((s) => s.isActive && s.categoryName == c.name),
      orElse: () => const ServiceCategory('Kategori Kosong Test', Icons.build, 10000),
    );
    await tester.pumpWidget(
      MaterialApp(home: CategoryServicesScreen(category: emptyCat)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum Bisa Dipesan'), findsOneWidget);
    expect(find.text('Pesan Jasa Kustom'), findsNothing);
  });
}
