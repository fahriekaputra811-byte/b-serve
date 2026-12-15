import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/typewriter_hint_field.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/review_service.dart';
import '../../services/seller_service_repo.dart';
import '../auth/login_screen.dart';
import '../order/order_form_screen.dart';
import 'category_services_screen.dart';
import 'service_detail_screen.dart';
import 'widgets/category_tile.dart';
import 'widgets/promo_banner.dart';
import 'widgets/recommendation_card.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback? onOpenDrawer;
  const HomeTab({super.key, this.onOpenDrawer});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedCategoryFilter = 'Semua';
  String _userName = '';
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
    SellerServiceRepo.instance.load();
    ReviewService.instance.load();
    AuthService.instance.addListener(_loadUser);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_loadUser);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final email = await AuthService.instance.currentEmail();
    final name = await AuthService.instance.currentUser();
    if (!mounted) return;
    setState(() {
      _isLoggedIn = email != null;
      _userName = name ?? '';
    });
  }

  Future<void> _openCategoryOrder(ServiceCategory c) async {
    if (!_isLoggedIn) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(returnToPrevious: true),
        ),
      );
      if (ok != true || !mounted) return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderFormScreen(
          category: c,
          sellerId: AuthService.sellerDemoEmail,
          sellerName: 'Raka Creative Studio',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final categories = ServiceCategory.all
        .where((c) => c.name.toLowerCase().contains(q))
        .toList();

    return ListenableBuilder(
      listenable: Listenable.merge([
        SellerServiceRepo.instance,
        ReviewService.instance,
      ]),
      builder: (context, _) {
        final services = SellerServiceRepo.instance.services
            .where((r) =>
                r.isActive &&
                (_selectedCategoryFilter == 'Semua' ||
                    r.categoryName == _selectedCategoryFilter) &&
                (r.title.toLowerCase().contains(q) ||
                    r.categoryName.toLowerCase().contains(q) ||
                    r.sellerName.toLowerCase().contains(q)))
            .toList();
        final filterLabels = ['Semua', ...ServiceCategory.all.map((c) => c.name)];

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                if (widget.onOpenDrawer != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: IconButton(
                      tooltip: 'Menu',
                      icon: const Icon(Icons.menu, color: AppColors.dark, size: 28),
                      onPressed: widget.onOpenDrawer,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _userName.isEmpty ? 'Halo, Selamat Datang!' : 'Halo, $_userName!',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.dark,
                        ),
                      ),
                      const Text(
                        'Temukan jasa kreatif terbaik di B-serve',
                        style: TextStyle(fontSize: 12, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                if (!_isLoggedIn)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.login),
                        child: const Text('Login'),
                      ),
                      ElevatedButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.register),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TypewriterSearchField(
              controller: _searchCtrl,
              hints: const [
                'Cari desain logo minimalis...',
                'Cari jasa buat web UMKM...',
                'Cari editor video Reels...',
                'Cari fotografer produk...',
              ],
              onChanged: (v) => setState(() => _query = v),
              onClear: () {
                _searchCtrl.clear();
                setState(() => _query = '');
              },
            ),
            const SizedBox(height: 16),
            PromoBanner(onTap: () => _openCategoryOrder(ServiceCategory.all[0])),
            const SizedBox(height: 16),
            const Text('Kategori Jasa', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (categories.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('Kategori tidak ditemukan')),
              )
            else
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: List.generate(categories.length, (i) {
                  final c = categories[i];
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 280 + (i * 50)),
                    curve: Curves.easeOutBack,
                    builder: (context, v, child) => Transform.scale(
                      scale: 0.9 + (0.1 * v),
                      child: Opacity(opacity: v.clamp(0.0, 1.0), child: child),
                    ),
                    child: CategoryTile(
                      category: c,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CategoryServicesScreen(category: c),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            const SizedBox(height: 16),
            const Text('Layanan Tersedia', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filterLabels.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final label = filterLabels[i];
                  return ChoiceChip(
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    selected: _selectedCategoryFilter == label,
                    selectedColor: AppColors.accent.withValues(alpha: 0.4),
                    onSelected: (_) => setState(() => _selectedCategoryFilter = label),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: services.isEmpty
                  ? const Padding(
                      key: ValueKey('empty'),
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: Text('Tidak ada layanan yang cocok')),
                    )
                  : Column(
                      key: ValueKey('${_selectedCategoryFilter}_${services.length}'),
                      children: List.generate(services.length, (index) {
                        final r = services[index];
                        final stats = ReviewService.instance.statsForService(r.id);
                        final ratingText = stats.count == 0
                            ? 'Belum ada ulasan'
                            : '⭐ ${stats.average.toStringAsFixed(1)} (${stats.count})';
                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 280 + (index * 55).clamp(0, 300)),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, child) => Opacity(
                            opacity: v,
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - v)),
                              child: child,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: RecommendationCard(
                              title: r.title,
                              price: '${r.sellerName} • Mulai ${Formatters.rupiah(r.price)}',
                              rating: ratingText,
                              imageBase64: r.mainImageBase64,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ServiceDetailScreen(service: r),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
            ),
          ],
        );
      },
    );
  }
}
