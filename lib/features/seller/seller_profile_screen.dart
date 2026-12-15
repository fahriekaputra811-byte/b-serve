import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_helper.dart';
import '../../core/widgets/cover_video_player.dart';
import '../../services/auth_service.dart';
import '../../services/follow_service.dart';
import '../../services/review_service.dart';
import '../../services/seller_service_repo.dart';
import '../auth/login_screen.dart';
import '../chat/chat_screen.dart';
import '../home/service_detail_screen.dart';

/// Halaman profil publik Seller:
/// Cover + Avatar di tengah, statistik Pengikut/Layanan/Rating,
/// tombol Ikuti & Chat, serta Grid Foto Produk 3 kolom + Tab Ulasan.
class SellerProfileScreen extends StatefulWidget {
  final String sellerEmail;
  const SellerProfileScreen({super.key, required this.sellerEmail});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen>
    with SingleTickerProviderStateMixin {
  Map<String, String>? _seller;
  String _myEmail = '';
  bool _loading = true;
  late final TabController _tabCtrl = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await FollowService.instance.load();
    final p = await AuthService.instance.profileByEmail(widget.sellerEmail);
    final me = await AuthService.instance.currentEmail();
    if (!mounted) return;
    setState(() {
      _seller = p;
      _myEmail = me ?? '';
      _loading = false;
    });
  }

  Future<bool> _ensureLoggedIn() async {
    if (_myEmail.isNotEmpty) return true;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(returnToPrevious: true),
      ),
    );
    if (ok == true) {
      final me = await AuthService.instance.currentEmail();
      if (mounted) setState(() => _myEmail = me ?? '');
      return _myEmail.isNotEmpty;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = _seller;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil Seller')),
        body: const Center(child: Text('Profil penjual tidak ditemukan')),
      );
    }

    final storeName = p['storeName']!.isNotEmpty ? p['storeName']! : p['name']!;
    final isVerified =
        p['sellerStatus'] == 'approved' || p['sellerStatus'] == 'Verified';
    final services = SellerServiceRepo.instance.bySeller(widget.sellerEmail);
    final stats = ReviewService.instance.statsForSeller(widget.sellerEmail);
    final reviews = ReviewService.instance.forSeller(widget.sellerEmail);

    return ListenableBuilder(
      listenable: FollowService.instance,
      builder: (context, _) {
        final followers = FollowService.instance.followerCount(widget.sellerEmail);
        final following = _myEmail.isNotEmpty &&
            FollowService.instance.isFollowing(
              buyerEmail: _myEmail,
              sellerEmail: widget.sellerEmail,
            );

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: Text(storeName),
            backgroundColor: Colors.teal.shade700,
            foregroundColor: Colors.white,
          ),
          body: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(
                      height: 165,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          GestureDetector(
                            onTap: () {
                              if ((p['coverVideoUrl'] ?? '').isNotEmpty) {
                                ImageHelper.showVideoPreview(
                                  context,
                                  videoSource: p['coverVideoUrl'],
                                  title: 'Video Cover $storeName',
                                );
                              } else {
                                ImageHelper.showPreview(
                                  context,
                                  imageData: p['coverImageBase64'],
                                  title: 'Cover $storeName',
                                );
                              }
                            },
                            child: (p['coverVideoUrl'] ?? '').isNotEmpty
                                ? SizedBox(
                                    height: 120,
                                    width: double.infinity,
                                    child: CoverVideoPlayer(
                                      videoSource: p['coverVideoUrl']!,
                                      fallback: Container(
                                        color: Colors.teal.shade700,
                                      ),
                                    ),
                                  )
                                : ImageHelper.buildImageOrFallback(
                              base64Data: p['coverImageBase64'],
                              height: 120,
                              width: double.infinity,
                              fallback: Container(
                                height: 120,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [Colors.teal.shade800, Colors.teal.shade400],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: GestureDetector(
                                onTap: () => ImageHelper.showPreview(
                                  context,
                                  imageData: p['profileImageBase64'],
                                  title: 'Foto $storeName',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: ClipOval(
                                    child: ImageHelper.buildImageOrFallback(
                                      base64Data: p['profileImageBase64'],
                                      width: 82,
                                      height: 82,
                                      fallback: CircleAvatar(
                                        radius: 41,
                                        backgroundColor: Colors.teal.shade700,
                                        child: Text(
                                          storeName.isNotEmpty
                                              ? storeName[0].toUpperCase()
                                              : 'S',
                                          style: const TextStyle(
                                            fontSize: 32,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          storeName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.dark,
                          ),
                        ),
                        if (isVerified) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.verified, color: Colors.teal, size: 18),
                        ],
                      ],
                    ),
                    Text(
                      '@${p['sellerCategory']}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ProfileStat(label: 'Pengikut', value: '$followers'),
                        _ProfileStat(label: 'Produk', value: '${services.length}'),
                        _ProfileStat(
                          label: 'Rating',
                          value: stats.count == 0
                              ? '-'
                              : '${stats.average.toStringAsFixed(1)}⭐',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (!await _ensureLoggedIn()) return;
                                await FollowService.instance.toggleFollow(
                                  buyerEmail: _myEmail,
                                  sellerEmail: widget.sellerEmail,
                                );
                              },
                              icon: Icon(
                                following ? Icons.check : Icons.person_add,
                                size: 18,
                              ),
                              label: Text(following ? 'Mengikuti' : 'Ikuti'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: following
                                    ? Colors.grey.shade200
                                    : Colors.teal.shade700,
                                foregroundColor:
                                    following ? AppColors.dark : Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                if (!await _ensureLoggedIn()) return;
                                if (!context.mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      peerEmail: widget.sellerEmail,
                                      peerName: storeName,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.chat_bubble_outline, size: 18),
                              label: const Text('Chat'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (p['sellerDescription']!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          p['sellerDescription']!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TabBar(
                      controller: _tabCtrl,
                      labelColor: Colors.teal.shade700,
                      indicatorColor: Colors.teal.shade700,
                      tabs: [
                        Tab(icon: const Icon(Icons.grid_on), text: 'Produk (${services.length})'),
                        Tab(icon: const Icon(Icons.star_border), text: 'Ulasan (${reviews.length})'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabCtrl,
              children: [
                services.isEmpty
                    ? const Center(child: Text('Belum ada produk jasa'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(6),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 4,
                          mainAxisSpacing: 4,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: services.length,
                        itemBuilder: (_, i) {
                          final s = services[i];
                          return GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ServiceDetailScreen(service: s),
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ImageHelper.buildImageOrFallback(
                                    base64Data: s.mainImageBase64,
                                    fallback: Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [AppColors.primary, AppColors.accent],
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.design_services,
                                        color: Colors.white,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [Colors.transparent, Colors.black87],
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            Formatters.rupiah(s.price),
                                            style: const TextStyle(
                                              color: Colors.amberAccent,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                reviews.isEmpty
                    ? const Center(child: Text('Belum ada ulasan untuk penjual ini.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: reviews.length,
                        itemBuilder: (_, i) {
                          final r = reviews[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text('${r.buyerName} • ${'⭐' * r.rating}'),
                              subtitle: Text(r.comment),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;
  const _ProfileStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.dark,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }
}
