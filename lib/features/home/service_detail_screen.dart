import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_helper.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/seller_service_model.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/review_service.dart';
import '../auth/login_screen.dart';
import '../order/order_form_screen.dart';
import '../seller/seller_profile_screen.dart';

class ServiceDetailScreen extends StatefulWidget {
  final SellerServiceModel service;
  const ServiceDetailScreen({super.key, required this.service});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  Map<String, String>? _seller;
  String _myEmail = '';

  @override
  void initState() {
    super.initState();
    _loadSeller();
  }

  Future<void> _loadSeller() async {
    final p = await AuthService.instance.profileByEmail(widget.service.sellerEmail);
    final me = await AuthService.instance.currentEmail();
    if (!mounted) return;
    setState(() {
      _seller = p;
      _myEmail = me ?? '';
    });
  }

  Future<void> _orderNow() async {
    final email = await AuthService.instance.currentEmail();
    if (!mounted) return;
    if (email == null) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(returnToPrevious: true),
        ),
      );
      if (ok != true || !mounted) return;
    }

    final cat = ServiceCategory.all.firstWhere(
      (c) => c.name == widget.service.categoryName,
      orElse: () => ServiceCategory.all.first,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderFormScreen(
          category: ServiceCategory(
            widget.service.title,
            cat.icon,
            widget.service.price,
          ),
          serviceId: widget.service.id,
          sellerId: widget.service.sellerEmail,
          sellerName: widget.service.sellerName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final sellerName = _seller?['storeName']?.isNotEmpty == true
        ? _seller!['storeName']!
        : s.sellerName;
    final isVerified = _seller?['sellerStatus'] == 'approved' ||
        _seller?['sellerStatus'] == 'Verified';

    return ListenableBuilder(
      listenable: ReviewService.instance,
      builder: (context, _) {
        final stats = ReviewService.instance.statsForService(s.id);
        final sellerStats = ReviewService.instance.statsForSeller(s.sellerEmail);
        final reviews = ReviewService.instance.forService(s.id);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text(s.title),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              GestureDetector(
                onTap: () => ImageHelper.showPreview(
                  context,
                  imageData: s.mainImageBase64,
                  title: s.title,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ImageHelper.buildImageOrFallback(
                    base64Data: s.mainImageBase64,
                    height: 200,
                    width: double.infinity,
                    fallback: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary, AppColors.accent],
                        ),
                      ),
                      child: const Icon(Icons.design_services, size: 72, color: Colors.white),
                    ),
                  ),
                ),
              ),
              if (s.extraImagesBase64.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 70,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: s.extraImagesBase64.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => ImageHelper.showPreview(
                        context,
                        imageData: s.extraImagesBase64[i],
                        title: '${s.title} (${i + 2})',
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ImageHelper.buildImageOrFallback(
                          base64Data: s.extraImagesBase64[i],
                          width: 70,
                          height: 70,
                          fallback: const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.field,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s.categoryName,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.star, size: 18, color: Colors.amber.shade700),
                  const SizedBox(width: 4),
                  Text(
                    stats.count == 0
                        ? 'Belum ada ulasan'
                        : '${stats.average.toStringAsFixed(1)} (${stats.count} ulasan)',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                s.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Mulai ${Formatters.rupiah(s.price)} • Estimasi ${s.estimatedDays} hari',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text('Deskripsi Layanan', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(s.description, style: const TextStyle(height: 1.4)),
              if (s.portfolioNote.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Portofolio', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(s.portfolioNote),
              ],
              const Divider(height: 28),
              // Identitas Penyedia Jasa
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.field.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipOval(
                          child: ImageHelper.buildImageOrFallback(
                            base64Data: _seller?['profileImageBase64'],
                            width: 48,
                            height: 48,
                            fallback: CircleAvatar(
                              radius: 24,
                              backgroundColor: Colors.teal.shade700,
                              child: Text(
                                sellerName.isNotEmpty ? sellerName[0].toUpperCase() : 'S',
                                style: const TextStyle(color: Colors.white, fontSize: 18),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      sellerName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  if (isVerified) ...[
                                    const SizedBox(width: 6),
                                    const Icon(Icons.verified, size: 16, color: Colors.teal),
                                  ],
                                ],
                              ),
                              Text(
                                sellerStats.count == 0
                                    ? 'Penyedia Jasa • ${_seller?['sellerCategory'] ?? s.categoryName}'
                                    : '⭐ ${sellerStats.average.toStringAsFixed(1)} (${sellerStats.count} ulasan)',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_seller?['sellerDescription']?.isNotEmpty == true) ...[
                      const SizedBox(height: 8),
                      Text(_seller!['sellerDescription']!, style: const TextStyle(fontSize: 12)),
                    ],
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SellerProfileScreen(sellerEmail: s.sellerEmail),
                        ),
                      ),
                      icon: const Icon(Icons.storefront, size: 18),
                      label: const Text('Lihat Profil Seller'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Ulasan Pembeli (${reviews.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              if (reviews.isEmpty)
                const Text('Belum ada ulasan untuk layanan ini.')
              else
                ...reviews.map(
                  (r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Row(
                        children: [
                          Text(r.buyerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          const Spacer(),
                          Text('⭐' * r.rating, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.comment),
                          if (_myEmail.isNotEmpty && r.buyerId == _myEmail)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    final ctrl = TextEditingController(text: r.comment);
                                    final newComment = await showDialog<String?>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Edit Ulasan'),
                                        content: TextField(
                                          controller: ctrl,
                                          maxLines: 3,
                                          decoration: const InputDecoration(
                                            border: OutlineInputBorder(),
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Batal'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () => Navigator.pop(ctx, ctrl.text),
                                            child: const Text('Simpan'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (newComment != null && newComment.trim().isNotEmpty) {
                                      await ReviewService.instance.updateReview(
                                        reviewId: r.id,
                                        buyerId: _myEmail,
                                        rating: r.rating,
                                        comment: newComment,
                                      );
                                    }
                                  },
                                  child: const Text('Edit', style: TextStyle(fontSize: 12)),
                                ),
                                TextButton(
                                  onPressed: () => ReviewService.instance.deleteReview(
                                    reviewId: r.id,
                                    buyerId: _myEmail,
                                  ),
                                  child: const Text('Hapus',
                                      style: TextStyle(fontSize: 12, color: Colors.red)),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Pesan Jasa Ini', onPressed: _orderNow),
            ],
          ),
        );
      },
    );
  }
}
