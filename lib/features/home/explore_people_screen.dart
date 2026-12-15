import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/image_helper.dart';
import '../../core/widgets/typewriter_hint_field.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../../services/follow_service.dart';
import '../../services/review_service.dart';
import '../seller/seller_profile_screen.dart';

/// Halaman pencarian Toko, Seller, dan Orang secara langsung
/// tanpa harus membuka produk terlebih dahulu.
class ExplorePeopleScreen extends StatefulWidget {
  final VoidCallback? onOpenDrawer;
  const ExplorePeopleScreen({super.key, this.onOpenDrawer});

  @override
  State<ExplorePeopleScreen> createState() => _ExplorePeopleScreenState();
}

class _ExplorePeopleScreenState extends State<ExplorePeopleScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedFilter = 'Semua';
  List<Map<String, String>> _accounts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    AuthService.instance.addListener(_load);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_load);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await FollowService.instance.load();
    await ReviewService.instance.load();
    final users = await AuthService.instance.allUsers();
    if (!mounted) return;
    setState(() {
      _accounts = users.where((u) => u['role'] == 'seller').toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filters = [
      'Semua',
      'Verified',
      ...ServiceCategory.all.map((c) => c.name),
    ];
    final q = _query.trim().toLowerCase();

    return ListenableBuilder(
      listenable: Listenable.merge([
        FollowService.instance,
        ReviewService.instance,
      ]),
      builder: (context, _) {
        final filtered = _accounts.where((u) {
          final isVerified =
              u['sellerStatus'] == 'approved' || u['sellerStatus'] == 'Verified';
          if (_selectedFilter == 'Verified' && !isVerified) return false;
          if (_selectedFilter != 'Semua' &&
              _selectedFilter != 'Verified' &&
              u['sellerCategory'] != _selectedFilter) {
            return false;
          }
          if (q.isEmpty) return true;
          final store = (u['storeName'] ?? '').toLowerCase();
          final name = (u['name'] ?? '').toLowerCase();
          final cat = (u['sellerCategory'] ?? '').toLowerCase();
          return store.contains(q) || name.contains(q) || cat.contains(q);
        }).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  if (widget.onOpenDrawer != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: IconButton(
                        icon: const Icon(Icons.menu, color: AppColors.dark, size: 28),
                        onPressed: widget.onOpenDrawer,
                      ),
                    ),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cari Toko & Orang',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.dark,
                          ),
                        ),
                        Text(
                          'Temukan kreator & penyedia jasa terpercaya',
                          style: TextStyle(fontSize: 12, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TypewriterSearchField(
                controller: _searchCtrl,
                prefixIcon: Icons.person_search,
                hints: const [
                  'Cari nama toko atau kreator...',
                  'Cari Raka Creative Studio...',
                  'Cari desainer atau developer...',
                ],
                onChanged: (v) => setState(() => _query = v),
                onClear: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final f = filters[i];
                  return ChoiceChip(
                    label: Text(f, style: const TextStyle(fontSize: 12)),
                    selected: _selectedFilter == f,
                    selectedColor: AppColors.accent.withValues(alpha: 0.4),
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? const Center(child: Text('Toko atau orang tidak ditemukan'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final u = filtered[i];
                            final email = u['email']!;
                            final storeName = u['storeName']!.isNotEmpty
                                ? u['storeName']!
                                : u['name']!;
                            final isVerified = u['sellerStatus'] == 'approved' ||
                                u['sellerStatus'] == 'Verified';
                            final followers = FollowService.instance.followerCount(email);
                            final stats = ReviewService.instance.statsForSeller(email);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                leading: ClipOval(
                                  child: ImageHelper.buildImageOrFallback(
                                    base64Data: u['profileImageBase64'],
                                    width: 52,
                                    height: 52,
                                    fallback: CircleAvatar(
                                      radius: 26,
                                      backgroundColor: Colors.teal.shade700,
                                      child: Text(
                                        storeName.isNotEmpty
                                            ? storeName[0].toUpperCase()
                                            : 'S',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        storeName,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    if (isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified,
                                          size: 16, color: Colors.teal),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  '${u['sellerCategory']} • $followers pengikut'
                                  '${stats.count > 0 ? ' • ⭐ ${stats.average.toStringAsFixed(1)}' : ''}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        SellerProfileScreen(sellerEmail: email),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}
