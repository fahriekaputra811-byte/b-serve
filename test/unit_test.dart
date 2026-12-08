import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bserve/core/utils/formatters.dart';
import 'package:bserve/core/utils/validators.dart';
import 'package:bserve/models/order_model.dart';
import 'package:bserve/models/seller_service_model.dart';
import 'package:bserve/services/auth_service.dart';
import 'package:bserve/services/order_service.dart';
import 'package:bserve/services/seller_service_repo.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthService.instance.logout();
    OrderService.instance.clear();
  });

  group('Formatters', () {
    test('rupiah formats positive, zero, and negative numbers', () {
      expect(Formatters.rupiah(0), 'Rp 0');
      expect(Formatters.rupiah(25000), 'Rp 25.000');
      expect(Formatters.rupiah(1200000), 'Rp 1.200.000');
      expect(Formatters.rupiah(-5000), '-Rp 5.000');
    });

    test('date pads single-digit day and month', () {
      expect(Formatters.date(DateTime(2026, 4, 9)), '09/04/2026');
      expect(Formatters.date(DateTime(2026, 12, 25)), '25/12/2026');
    });
  });

  group('Validators', () {
    test('required checks empty strings', () {
      expect(Validators.required('', 'Nama'), 'Nama wajib diisi');
      expect(Validators.required('   ', 'Nama'), 'Nama wajib diisi');
      expect(Validators.required('Budi', 'Nama'), isNull);
    });

    test('email validates format', () {
      expect(Validators.email(''), 'Email wajib diisi');
      expect(Validators.email('bukan-email'), 'Format email tidak valid');
      expect(Validators.email('user@bserve.id'), isNull);
    });

    test('phone validates Indonesian mobile format', () {
      expect(Validators.phone(''), 'Nomor HP wajib diisi');
      expect(Validators.phone('12345'), 'Nomor HP tidak valid');
      expect(Validators.phone('081234567890'), isNull);
      expect(Validators.phone('+6281234567890'), isNull);
    });

    test('password validates minimum length', () {
      expect(Validators.password(''), 'Password wajib diisi');
      expect(Validators.password('12345'), 'Minimal 6 karakter');
      expect(Validators.password('123456'), isNull);
    });
  });

  group('OrderModel', () {
    test('toJson and fromJson round-trip and copyWith updates status', () {
      const order = OrderModel(
        id: '1001',
        service: 'Desain Grafis',
        package: 'Standard',
        note: 'Logo toko kopi',
        deadline: '12/12/2026',
        total: 50000,
      );

      final parsed = OrderModel.fromJson(order.toJson());
      expect(parsed.id, '1001');
      expect(parsed.status, 'Menunggu');
      expect(parsed.total, 50000);

      final updated = parsed.copyWith(status: 'Diproses');
      expect(updated.status, 'Diproses');
      expect(updated.service, 'Desain Grafis');
    });
  });

  group('AuthService', () {
    test('register, updateProfile, resetPassword, and login work end-to-end', () async {
      final regErr = await AuthService.instance.register(
        name: 'Budi',
        email: 'budi@example.com',
        phone: '081234567890',
        password: 'secret1',
      );
      expect(regErr, isNull);

      final profile = await AuthService.instance.currentProfile();
      expect(profile?['name'], 'Budi');
      expect(profile?['email'], 'budi@example.com');

      final updErr = await AuthService.instance.updateProfile(
        name: 'Budi Santoso',
        phone: '081299998888',
        bio: 'Desainer kreatif',
        coverIndex: 2,
        avatarIndex: 1,
      );
      expect(updErr, isNull);
      expect(await AuthService.instance.currentUser(), 'Budi Santoso');
      final updatedProfile = await AuthService.instance.currentProfile();
      expect(updatedProfile?['bio'], 'Desainer kreatif');
      expect(updatedProfile?['coverIndex'], '2');
      expect(updatedProfile?['avatarIndex'], '1');

      await AuthService.instance.logout();
      expect(await AuthService.instance.currentEmail(), isNull);

      final resetErr = await AuthService.instance.resetPassword(
        email: 'budi@example.com',
        phone: '081299998888',
        newPassword: 'newpassword1',
      );
      expect(resetErr, isNull);

      final badLogin = await AuthService.instance.login('budi@example.com', 'secret1');
      expect(badLogin, 'Password salah');

      final goodLogin = await AuthService.instance.login('081299998888', 'newpassword1');
      expect(goodLogin, isNull);
    });
  });

  group('OrderService', () {
    test('add, updateStatus, cancel, and persist per user', () async {
      await AuthService.instance.register(
        name: 'Siti',
        email: 'siti@example.com',
        phone: '081311112222',
        password: 'password1',
      );

      await OrderService.instance.load();
      expect(OrderService.instance.orders, isEmpty);

      await OrderService.instance.add(const OrderModel(
        id: 'ord-1',
        service: 'Buat Web',
        package: 'Basic',
        note: 'Landing page UMKM',
        deadline: '20/12/2026',
        total: 300000,
      ));

      expect(OrderService.instance.orders.length, 1);
      expect(OrderService.instance.activeCount, 1);

      await OrderService.instance.updateStatus('ord-1', 'Diproses');
      expect(OrderService.instance.orders.first.status, 'Diproses');
      expect(OrderService.instance.activeCount, 1);

      await OrderService.instance.updateStatus('ord-1', 'Selesai');
      expect(OrderService.instance.orders.first.status, 'Selesai');
      expect(OrderService.instance.activeCount, 0);

      // Reload from SharedPreferences
      OrderService.instance.clear();
      await OrderService.instance.load();
      expect(OrderService.instance.orders.length, 1);
      expect(OrderService.instance.orders.first.status, 'Selesai');
    });

    test('submitPayment and verifyPayment update paymentMethod and paymentStatus',
        () async {
      await AuthService.instance.register(
        name: 'Andi',
        email: 'andi@example.com',
        phone: '081355556666',
        password: 'password1',
      );
      await OrderService.instance.load();
      final created = await OrderService.instance.add(const OrderModel(
        id: 'pay-1',
        service: 'Desain Grafis',
        package: 'Basic',
        note: 'Logo produk minuman',
        deadline: '22/12/2026',
        total: 25000,
      ));
      expect(created.paymentStatus, 'Belum Dibayar');

      await OrderService.instance.submitPayment(orderId: 'pay-1', method: 'DANA');
      expect(OrderService.instance.orders.first.paymentMethod, 'DANA');
      expect(
        OrderService.instance.orders.first.paymentStatus,
        'Menunggu Verifikasi',
      );

      await OrderService.instance.verifyPayment('pay-1');
      final verified = OrderService.instance.orders.first;
      expect(verified.paymentStatus, 'Lunas');
      expect(verified.adminFee, 2500);
      expect(verified.sellerAmount, 22500);
      expect(verified.payoutStatus, 'Ditahan Admin');

      await OrderService.instance.startOrderBySeller('pay-1');
      expect(OrderService.instance.orders.first.status, 'Diproses');

      await OrderService.instance.completeOrderBySeller('pay-1');
      final completed = OrderService.instance.orders.first;
      expect(completed.status, 'Selesai');
      expect(completed.payoutStatus, 'Cair ke Seller');
      expect(completed.sellerAmount, 22500);
    });
  });

  group('Roles, Seller & Demo Accounts', () {
    test('demo accounts have distinct roles and admin can approve seller', () async {
      final adminErr =
          await AuthService.instance.login(AuthService.adminEmail, 'admin123');
      expect(adminErr, isNull);
      expect(await AuthService.instance.currentRole(), 'admin');

      await AuthService.instance.register(
        name: 'Toko Baru',
        email: 'tokobaru@example.com',
        phone: '081377778888',
        password: 'password1',
        role: 'seller',
        storeName: 'Studio Baru',
        sellerCategory: 'Fotografi',
        sellerDescription: 'Jasa foto produk UMKM',
      );
      expect(await AuthService.instance.currentRole(), 'seller');
      var profile = await AuthService.instance.currentProfile();
      expect(profile?['sellerStatus'], 'pending');

      await AuthService.instance
          .updateSellerStatus('tokobaru@example.com', 'approved');
      profile = await AuthService.instance.currentProfile();
      expect(profile?['sellerStatus'], 'approved');
    });

    test('SellerServiceRepo adds and removes services', () async {
      await SellerServiceRepo.instance.load();
      final initialCount = SellerServiceRepo.instance.services.length;
      expect(initialCount, greaterThanOrEqualTo(3));

      await SellerServiceRepo.instance.addService(const SellerServiceModel(
        id: 'srv-test',
        sellerEmail: 'toko@example.com',
        sellerName: 'Toko Test',
        title: 'Foto Produk Katalog',
        categoryName: 'Fotografi',
        price: 120000,
        description: '10 foto produk resolusi tinggi',
      ));
      expect(SellerServiceRepo.instance.bySeller('toko@example.com').length, 1);

      await SellerServiceRepo.instance.removeService('srv-test');
      expect(SellerServiceRepo.instance.bySeller('toko@example.com'), isEmpty);
    });
  });
}
