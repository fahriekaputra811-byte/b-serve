import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bserve/core/utils/formatters.dart';
import 'package:bserve/core/utils/validators.dart';
import 'package:bserve/models/order_model.dart';
import 'package:bserve/models/seller_service_model.dart';
import 'package:bserve/services/app_config_service.dart';
import 'package:bserve/services/auth_service.dart';
import 'package:bserve/services/chat_service.dart';
import 'package:bserve/services/dispute_service.dart';
import 'package:bserve/services/follow_service.dart';
import 'package:bserve/services/notification_service.dart';
import 'package:bserve/services/order_service.dart';
import 'package:bserve/services/review_service.dart';
import 'package:bserve/services/seller_service_repo.dart';
import 'package:bserve/services/withdrawal_service.dart';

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
        profileImageBase64: 'https://res.cloudinary.com/demo/image/upload/sample.jpg',
        coverImageBase64: 'https://res.cloudinary.com/demo/image/upload/cover.jpg',
      );
      expect(updErr, isNull);
      expect(await AuthService.instance.currentUser(), 'Budi Santoso');
      final updatedProfile = await AuthService.instance.currentProfile();
      expect(updatedProfile?['bio'], 'Desainer kreatif');
      expect(updatedProfile?['coverIndex'], '2');
      expect(updatedProfile?['avatarIndex'], '1');
      expect(
        updatedProfile?['profileImageBase64'],
        'https://res.cloudinary.com/demo/image/upload/sample.jpg',
      );
      expect(
        updatedProfile?['coverImageBase64'],
        'https://res.cloudinary.com/demo/image/upload/cover.jpg',
      );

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
      expect(OrderService.instance.orders.first.status, 'In Progress');

      await OrderService.instance.deliverWorkBySeller(
        orderId: 'pay-1',
        deliveryNote: 'Link hasil desain',
      );
      expect(
        OrderService.instance.orders.first.status,
        'Waiting for Buyer Confirmation',
      );

      await OrderService.instance.confirmCompletedByBuyer('pay-1');
      final completed = OrderService.instance.orders.first;
      expect(completed.status, 'Selesai');
      expect(completed.payoutStatus, 'Tersedia');
      expect(completed.isWithinProtectionPeriod, isTrue);
      expect(completed.sellerAmount, 22500);
    });

    test('strict sellerId prevents orders from leaking between sellers', () async {
      await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
      await OrderService.instance.load();

      await OrderService.instance.add(const OrderModel(
        id: 'ord-seller-a',
        serviceId: 'srv-a',
        service: 'Desain Grafis',
        package: 'Basic',
        note: 'Order untuk Seller A',
        deadline: '25/12/2026',
        total: 100000,
        sellerId: 'sellera@bserve.id',
        sellerName: 'Seller A',
      ));

      expect(OrderService.instance.ordersForSeller('sellera@bserve.id').length, 1);
      expect(OrderService.instance.ordersForSeller('sellerb@bserve.id'), isEmpty);
    });

    test('WithdrawalService enforces available balance & prevents double withdrawal',
        () async {
      await WithdrawalService.instance.load();
      await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
      await OrderService.instance.load();
      await OrderService.instance.add(const OrderModel(
        id: 'wd-ord-1',
        serviceId: 'srv-1',
        service: 'Desain Grafis',
        package: 'Standard',
        note: 'Logo',
        deadline: '25/12/2026',
        total: 100000,
        sellerId: 'sellera@bserve.id',
        sellerName: 'Seller A',
      ));
      await OrderService.instance.verifyPayment('wd-ord-1');
      await OrderService.instance.startOrderBySeller('wd-ord-1');
      await OrderService.instance.deliverWorkBySeller(
        orderId: 'wd-ord-1',
        deliveryNote: 'Done',
      );
      await OrderService.instance.confirmCompletedByBuyer('wd-ord-1');

      expect(WithdrawalService.instance.availableBalance('sellera@bserve.id'), 90000);

      final overErr = await WithdrawalService.instance.requestWithdrawal(
        sellerId: 'sellera@bserve.id',
        sellerName: 'Seller A',
        amount: 95000,
        bankName: 'BCA',
        accountNumber: '1234567890',
        accountHolder: 'Seller A',
      );
      expect(overErr, 'Nominal melebihi saldo tersedia');

      final okErr = await WithdrawalService.instance.requestWithdrawal(
        sellerId: 'sellera@bserve.id',
        sellerName: 'Seller A',
        amount: 90000,
        bankName: 'BCA',
        accountNumber: '1234567890',
        accountHolder: 'Seller A',
      );
      expect(okErr, isNull);
      expect(WithdrawalService.instance.availableBalance('sellera@bserve.id'), 0);
      expect(WithdrawalService.instance.processingBalance('sellera@bserve.id'), 90000);
    });

    test('DisputeService & ReviewService enforce ownership & one-review-per-order',
        () async {
      await DisputeService.instance.load();
      await ReviewService.instance.load();
      await NotificationService.instance.load();
      await AuthService.instance.login(AuthService.buyerDemoEmail, 'user123');
      await OrderService.instance.load();

      await OrderService.instance.add(const OrderModel(
        id: 'rev-ord-1',
        serviceId: 'srv-1',
        service: 'Desain Logo',
        package: 'Basic',
        note: 'Logo',
        deadline: '25/12/2026',
        total: 50000,
        sellerId: 'sellera@bserve.id',
        sellerName: 'Seller A',
      ));
      await OrderService.instance.verifyPayment('rev-ord-1');
      await OrderService.instance.startOrderBySeller('rev-ord-1');
      await OrderService.instance.deliverWorkBySeller(
        orderId: 'rev-ord-1',
        deliveryNote: 'Done',
      );
      await OrderService.instance.confirmCompletedByBuyer('rev-ord-1');

      final doneOrder = OrderService.instance.orders.first;
      final r1 = await ReviewService.instance.addReview(
        order: doneOrder,
        rating: 5,
        comment: 'Mantap!',
      );
      expect(r1, isNull);
      final r2 = await ReviewService.instance.addReview(
        order: doneOrder,
        rating: 4,
        comment: 'Duplikat',
      );
      expect(r2, 'Transaksi ini sudah pernah diberi ulasan');
      expect(ReviewService.instance.statsForService('srv-1').average, 5.0);

      final dErr = await DisputeService.instance.submitDispute(
        order: doneOrder,
        buyerId: AuthService.buyerDemoEmail,
        reason: 'Hasil tidak sesuai deskripsi',
        description: 'Warna tidak sesuai brief awal.',
      );
      expect(dErr, isNull);
      expect(OrderService.instance.orders.first.payoutStatus, 'Dibekukan');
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
        sellerEmail: AuthService.sellerDemoEmail,
        sellerName: 'Raka Creative Studio',
        title: 'Foto Produk Katalog',
        categoryName: 'Fotografi',
        price: 120000,
        description: '10 foto produk resolusi tinggi',
      ));
      expect(
        SellerServiceRepo.instance.services.any((s) => s.id == 'srv-test'),
        isTrue,
      );

      await SellerServiceRepo.instance.removeService('srv-test');
      expect(
        SellerServiceRepo.instance.services.any((s) => s.id == 'srv-test'),
        isFalse,
      );
    });
  });

  group('ChatFilter, ChatService & FollowService', () {
    test('ChatFilter blocks WA numbers, bank/e-wallet info, and external links', () {
      expect(ChatFilter.validateMessage('Halo kak, apakah bisa desain logo?'), isNull);
      expect(ChatFilter.validateMessage('Hubungi WA 081234567890 ya'), isNotNull);
      expect(ChatFilter.validateMessage('Chat ke +62 812-3456-7890'), isNotNull);
      expect(ChatFilter.validateMessage('Transfer ke BCA 123456789'), isNotNull);
      expect(ChatFilter.validateMessage('Kirim ke DANA atau OVO saja'), isNotNull);
      expect(ChatFilter.validateMessage('Cek https://wa.me/6281234'), isNotNull);
      expect(ChatFilter.validateMessage('Buka bit.ly/tokosaya'), isNotNull);
    });

    test('FollowService toggles follower count and ChatService sends safe messages',
        () async {
      await FollowService.instance.load();
      await ChatService.instance.load();

      await FollowService.instance.toggleFollow(
        buyerEmail: 'user@bserve.id',
        sellerEmail: 'penjual@bserve.id',
      );
      expect(FollowService.instance.followerCount('penjual@bserve.id'), 1);
      expect(
        FollowService.instance.isFollowing(
          buyerEmail: 'user@bserve.id',
          sellerEmail: 'penjual@bserve.id',
        ),
        isTrue,
      );

      final blocked = await ChatService.instance.sendMessage(
        senderId: 'user@bserve.id',
        senderName: 'Siti',
        receiverId: 'penjual@bserve.id',
        text: 'Bayar lewat BCA ya',
      );
      expect(blocked, isNotNull);

      final ok = await ChatService.instance.sendMessage(
        senderId: 'user@bserve.id',
        senderName: 'Siti',
        receiverId: 'penjual@bserve.id',
        text: 'Halo kak, estimasi pengerjaan berapa hari?',
      );
      expect(ok, isNull);
      expect(
        ChatService.instance
            .messagesInRoom('user@bserve.id', 'penjual@bserve.id')
            .length,
        1,
      );

      final msgId = ChatService.instance
          .messagesInRoom('user@bserve.id', 'penjual@bserve.id')
          .first
          .id;
      final editBlocked = await ChatService.instance.editMessage(
        messageId: msgId,
        senderId: 'user@bserve.id',
        newText: 'Transfer ke OVO 0812345678',
      );
      expect(editBlocked, isNotNull);

      final editOk = await ChatService.instance.editMessage(
        messageId: msgId,
        senderId: 'user@bserve.id',
        newText: 'Halo kak, apakah paket Standard tersedia?',
      );
      expect(editOk, isNull);
      expect(
        ChatService.instance
            .messagesInRoom('user@bserve.id', 'penjual@bserve.id')
            .first
            .isEdited,
        isTrue,
      );

      await ChatService.instance.deleteMessage(
        messageId: msgId,
        senderId: 'user@bserve.id',
      );
      expect(
        ChatService.instance
            .messagesInRoom('user@bserve.id', 'penjual@bserve.id'),
        isEmpty,
      );
    });
  });

  group('Phone login, AppConfigService & NotificationService', () {
    test('normalizePhone and login accept 08xx, +628xx, and 628xx formats', () async {
      await AuthService.instance.register(
        name: 'Rina',
        email: 'rina@example.com',
        phone: '+62 812-3333-4444',
        password: 'password1',
      );
      await AuthService.instance.logout();

      expect(await AuthService.instance.login('081233334444', 'password1'), isNull);
      await AuthService.instance.logout();
      expect(await AuthService.instance.login('6281233334444', 'password1'), isNull);
      await AuthService.instance.logout();
      expect(await AuthService.instance.login('+6281233334444', 'password1'), isNull);
    });

    test('AppConfigService persists featured banner and detects newer version', () async {
      await AppConfigService.instance.load();
      expect(AppConfigService.isNewerVersion('1.1.0', '1.0.0'), isTrue);
      expect(AppConfigService.isNewerVersion('1.0.0', '1.0.0'), isFalse);

      await AppConfigService.instance.updateConfig(
        const AppConfig(
          featuredTitle: 'Promo Edit Video',
          latestVersion: '1.2.0',
          updateMessage: 'Fitur baru!',
        ),
      );
      expect(AppConfigService.instance.config.featuredTitle, 'Promo Edit Video');
      expect(AppConfigService.instance.hasUpdate, isTrue);

      await AppConfigService.instance.dismissUpdateNotice('1.2.0');
      expect(AppConfigService.instance.hasUpdate, isFalse);
    });

    test('NotificationService deduplicates repeated notifications and deletes cleanly', () async {
      await NotificationService.instance.load();
      await NotificationService.instance.push(
        userId: 'user@bserve.id',
        title: 'Status Pesanan',
        message: 'Pesan lama',
        type: 'order',
        relatedId: 'ord-99',
      );
      await NotificationService.instance.push(
        userId: 'user@bserve.id',
        title: 'Status Pesanan',
        message: 'Pesan terbaru',
        type: 'order',
        relatedId: 'ord-99',
      );
      final list = NotificationService.instance.forUser('user@bserve.id');
      expect(list.length, 1);
      expect(list.first.message, 'Pesan terbaru');

      await NotificationService.instance.delete(list.first.id);
      expect(NotificationService.instance.forUser('user@bserve.id'), isEmpty);
    });

    test('processAutomaticPayment marks paid when valid and notifies when failed', () async {
      await AuthService.instance.register(
        name: 'Dina',
        email: 'dina@example.com',
        phone: '081277776666',
        password: 'password1',
      );
      await OrderService.instance.load();
      await OrderService.instance.add(const OrderModel(
        id: 'auto-pay-1',
        service: 'Desain Grafis',
        package: 'Basic',
        note: 'Poster acara',
        deadline: '28/12/2026',
        total: 50000,
        sellerId: AuthService.sellerDemoEmail,
        sellerName: 'Raka Creative Studio',
      ));

      final fail = await OrderService.instance.processAutomaticPayment(
        orderId: 'auto-pay-1',
        method: 'QRIS',
        paidAmount: 20000, // kurang / belum masuk penuh
      );
      expect(fail.success, isFalse);
      expect(OrderService.instance.orders.first.paymentStatus, 'Belum Dibayar');

      final ok = await OrderService.instance.processAutomaticPayment(
        orderId: 'auto-pay-1',
        method: 'QRIS',
        paidAmount: 50000,
      );
      expect(ok.success, isTrue);
      final paidOrder = OrderService.instance.orders.first;
      expect(paidOrder.paymentStatus, 'Lunas');
      expect(paidOrder.adminFee, 5000);
      expect(paidOrder.sellerAmount, 45000);
      expect(paidOrder.payoutStatus, 'Ditahan Admin');
    });

    test('AppConfigService persists featured image, QRIS image, and payment methods', () async {
      await AppConfigService.instance.load();
      final customMethods = defaultPaymentMethods
          .map((m) => m.id == 'DANA'
              ? m.copyWith(accountNumber: '0899-1234-5678', enabled: false)
              : m)
          .toList();

      await AppConfigService.instance.updateConfig(
        AppConfig(
          featuredImageData: 'https://example.com/banner.png',
          qrisImageData: 'https://example.com/qris.png',
          paymentMethods: customMethods,
        ),
      );

      await AppConfigService.instance.load();
      final cfg = AppConfigService.instance.config;
      expect(cfg.featuredImageData, 'https://example.com/banner.png');
      expect(cfg.qrisImageData, 'https://example.com/qris.png');
      final dana = cfg.paymentMethods.firstWhere((m) => m.id == 'DANA');
      expect(dana.accountNumber, '0899-1234-5678');
      expect(dana.enabled, isFalse);
    });
  });
}
