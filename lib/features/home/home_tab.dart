import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/seller_service_repo.dart';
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
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _loadUser();
    SellerServiceRepo.instance.load();
    AuthService.instance.addListener(_loadUser);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_loadUser);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final name = await AuthService.instance.currentUser();
    if (!mounted) return;
    setState(() => _userName = name ?? '');
  }

  void _openOrder(ServiceCategory c, {String sellerName = 'B-serve Official'}) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderFormScreen(category: c, sellerName: sellerName),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final categories = ServiceCategory.all
        .where((c) => c.name.toLowerCase().contains(q))
        .toList();

    return ListenableBuilder(
      listenable: SellerServiceRepo.instance,
      builder: (context, _) {
        final recs = SellerServiceRepo.instance.services
            .where((r) =>
                r.title.toLowerCase().contains(q) ||
                r.categoryName.toLowerCase().contains(q) ||
                r.sellerName.toLowerCase().contains(q))
            .toList();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              _userName.isEmpty ? 'Halo!' : 'Halo, $_userName!',
              style: const TextStyle(
                  fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.dark),
            ),
            const Text('Selamat datang di B-serve',
                style: TextStyle(fontSize: 12, color: AppColors.primary)),
            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari jasa atau kategori...',
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppColors.primary),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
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
            const Text('Rekomendasi Penjual', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (recs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: Text('Tidak ada rekomendasi yang cocok')),
              )
            else
              ...recs.map(
                (r) {
                  final cat = ServiceCategory.all.firstWhere(
                    (c) => c.name == r.categoryName,
                    orElse: () => ServiceCategory.all.first,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RecommendationCard(
                      title: r.title,
                      price: '${r.sellerName} • Mulai ${Formatters.rupiah(r.price)}',
                      rating: r.rating,
                      onTap: () => _openOrder(
                        ServiceCategory(cat.name, cat.icon, r.price),
                        sellerName: r.sellerName,
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
