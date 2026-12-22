import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/seller_service_model.dart';
import '../../models/service_category.dart';
import '../../services/review_service.dart';
import '../../services/seller_service_repo.dart';
import 'service_detail_screen.dart';
import 'widgets/recommendation_card.dart';

/// Halaman daftar layanan per kategori dengan pencarian, filter/urutkan,
/// dan pengaman agar kategori kosong tanpa penjual tidak dapat dipesan.
class CategoryServicesScreen extends StatefulWidget {
  final ServiceCategory category;
  const CategoryServicesScreen({super.key, required this.category});

  @override
  State<CategoryServicesScreen> createState() => _CategoryServicesScreenState();
}

class _CategoryServicesScreenState extends State<CategoryServicesScreen> {
  static const _sorts = ['Terbaru', 'Termurah', 'Termahal', 'Rating Tertinggi'];
  String _selectedSort = 'Terbaru';
  String _query = '';

  List<SellerServiceModel> _applyFilterAndSort(List<SellerServiceModel> list) {
    final q = _query.trim().toLowerCase();
    final filtered = list
        .where((s) =>
            s.isActive &&
            s.categoryName == widget.category.name &&
            (q.isEmpty ||
                s.title.toLowerCase().contains(q) ||
                s.sellerName.toLowerCase().contains(q) ||
                s.description.toLowerCase().contains(q)))
        .toList();

    switch (_selectedSort) {
      case 'Termurah':
        filtered.sort((a, b) => a.price.compareTo(b.price));
      case 'Termahal':
        filtered.sort((a, b) => b.price.compareTo(a.price));
      case 'Rating Tertinggi':
        filtered.sort((a, b) {
          final ra = ReviewService.instance.statsForService(a.id).average;
          final rb = ReviewService.instance.statsForService(b.id).average;
          return rb.compareTo(ra);
        });
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        SellerServiceRepo.instance,
        ReviewService.instance,
      ]),
      builder: (context, _) {
        final items = _applyFilterAndSort(SellerServiceRepo.instance.services);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text(widget.category.name),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Icon(widget.category.icon, size: 30, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.category.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${items.length} layanan tersedia • Mulai ${Formatters.rupiah(widget.category.basePrice)}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari di ${widget.category.name}...',
                  prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                  filled: true,
                  fillColor: AppColors.field,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _sorts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final s = _sorts[i];
                    return ChoiceChip(
                      label: Text(s, style: const TextStyle(fontSize: 12)),
                      selected: _selectedSort == s,
                      selectedColor: AppColors.accent.withValues(alpha: 0.4),
                      onSelected: (_) => setState(() => _selectedSort = s),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.field.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.store_mall_directory_outlined,
                          size: 48, color: AppColors.primary),
                      const SizedBox(height: 10),
                      Text(
                        'Belum ada penjual di kategori ${widget.category.name}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Produk atau jasa ini belum dapat dipesan karena belum ada penjual yang menawarkan layanan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.block),
                        label: const Text('Belum Bisa Dipesan'),
                      ),
                    ],
                  ),
                )
              else
                ...List.generate(items.length, (index) {
                  final r = items[index];
                  final stats = ReviewService.instance.statsForService(r.id);
                  final ratingText = stats.count == 0
                      ? 'Belum ada ulasan'
                      : '⭐ ${stats.average.toStringAsFixed(1)} (${stats.count})';
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 300 + (index * 60).clamp(0, 300)),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, child) => Opacity(
                      opacity: v,
                      child: Transform.translate(
                        offset: Offset(0, 14 * (1 - v)),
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
            ],
          ),
        );
      },
    );
  }
}
