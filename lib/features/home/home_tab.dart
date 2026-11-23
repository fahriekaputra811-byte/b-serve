import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../order/order_form_screen.dart';
import 'widgets/category_tile.dart';
import 'widgets/promo_banner.dart';
import 'widgets/recommendation_card.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _query = '';

  void _openOrder(ServiceCategory c) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OrderFormScreen(category: c)),
      );

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final categories = ServiceCategory.all
        .where((c) => c.name.toLowerCase().contains(q))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        FutureBuilder<String?>(
          future: AuthService.instance.currentUser(),
          builder: (_, snap) => Text('Halo, ${snap.data ?? ''}!',
              style: const TextStyle(
                  fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.dark)),
        ),
        const Text('Selamat datang di B-serve',
            style: TextStyle(fontSize: 12, color: AppColors.primary)),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Cari jasa atau kategori...',
            prefixIcon: const Icon(Icons.search, color: AppColors.primary),
            filled: true,
            fillColor: AppColors.field,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        PromoBanner(onTap: () => _openOrder(ServiceCategory.all[0])),
        const SizedBox(height: 16),
        const Text('Kategori Jasa', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (categories.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Jasa tidak ditemukan')),
          )
        else
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: categories
                .map((c) => CategoryTile(category: c, onTap: () => _openOrder(c)))
                .toList(),
          ),
        const SizedBox(height: 16),
        const Text('Rekomendasi', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        RecommendationCard(onTap: () => _openOrder(ServiceCategory.all[0])),
      ],
    );
  }
}
