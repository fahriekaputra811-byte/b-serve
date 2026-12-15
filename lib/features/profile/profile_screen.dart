import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/image_helper.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/cover_video_player.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../chat/chat_list_screen.dart';
import '../seller/seller_register_screen.dart';

/// Tab "Profil" dengan latar belakang profil (cover) yang dapat diganti,
/// avatar kustom, statistik pesanan, serta Edit Profil bebas error.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, String>? _profile;
  bool _loading = true;

  static const _coverGradients = <List<Color>>[
    [Color(0xFF5B54C0), Color(0xFF9D8FEB)], // Ungu Kreatif
    [Color(0xFF0F766E), Color(0xFF2DD4BF)], // Emerald Segar
    [Color(0xFF1D4ED8), Color(0xFF60A5FA)], // Biru Langit
    [Color(0xFFBE185D), Color(0xFFF472B6)], // Senja Rosy
    [Color(0xFF1E1E2E), Color(0xFF475569)], // Gelap Elegan
  ];

  static const _coverNames = [
    'Ungu Kreatif',
    'Emerald',
    'Biru Langit',
    'Senja Rosy',
    'Gelap Elegan',
  ];

  static const _avatarColors = <Color>[
    Color(0xFF5B54C0),
    Color(0xFF0D9488),
    Color(0xFF2563EB),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    AuthService.instance.addListener(_loadProfile);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_loadProfile);
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final p = await AuthService.instance.currentProfile();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _loading = false;
    });
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.instance.logout();
    OrderService.instance.clear();
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  Future<void> _showEditProfile(Map<String, String> current) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditProfileSheet(
        current: current,
        coverGradients: _coverGradients,
        coverNames: _coverNames,
        avatarColors: _avatarColors,
      ),
    );

    if (saved == true && mounted) {
      await _loadProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil & tampilan berhasil diperbarui')),
      );
    }
  }

  void _showHelpSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pusat Bantuan B-serve',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.dark)),
            SizedBox(height: 12),
            Text('1. Cara Memesan Jasa', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Pilih kategori di Beranda, tentukan paket, isi deskripsi & deadline, lalu selesaikan pembayaran via QRIS, E-Wallet, atau Virtual Account.'),
            SizedBox(height: 10),
            Text('2. Sistem Pembayaran Aman (Escrow)', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Dana Anda diverifikasi Admin terlebih dahulu, lalu diteruskan ke Penjual untuk dikerjakan. Dana baru cair ke Penjual setelah pesanan selesai.'),
            SizedBox(height: 10),
            Text('3. Layanan Pelanggan', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Email: support@bserve.id • Jam operasional: 09.00 - 18.00 WIB'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final p = _profile;
    if (p == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Sesi pengguna tidak ditemukan'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false),
              child: const Text('Ke Halaman Login'),
            ),
          ],
        ),
      );
    }

    final displayName = p['name']!.isNotEmpty ? p['name']! : 'Pengguna';
    final bio = p['bio'] ?? '';
    final coverIdx = (int.tryParse(p['coverIndex'] ?? '0') ?? 0)
        .clamp(0, _coverGradients.length - 1);
    final avatarIdx = (int.tryParse(p['avatarIndex'] ?? '0') ?? 0)
        .clamp(0, _avatarColors.length - 1);

    return ListenableBuilder(
      listenable: OrderService.instance,
      builder: (context, _) {
        final orders = OrderService.instance.orders;
        final doneCount = orders.where((o) => o.status == 'Selesai').length;
        final activeCount = OrderService.instance.activeCount;

        return ListView(
          padding: EdgeInsets.zero,
          children: [
            // Cover Background + Overlapping Avatar
            SizedBox(
              height: 190,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    height: 145,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _coverGradients[coverIdx],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: Stack(
                      children: [
                        if ((p['coverVideoUrl'] ?? '').isNotEmpty)
                          Positioned.fill(
                            child: GestureDetector(
                              onTap: () => ImageHelper.showVideoPreview(
                                context,
                                videoSource: p['coverVideoUrl'],
                                title: 'Video Cover Profil',
                              ),
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(28),
                                ),
                                child: CoverVideoPlayer(
                                  videoSource: p['coverVideoUrl']!,
                                  fallback: const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          )
                        else if ((p['coverImageBase64'] ?? '').isNotEmpty)
                          Positioned.fill(
                            child: GestureDetector(
                              onTap: () => ImageHelper.showPreview(
                                context,
                                imageData: p['coverImageBase64'],
                                title: 'Cover Profil',
                              ),
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(28),
                                ),
                                child: ImageHelper.buildImageOrFallback(
                                  base64Data: p['coverImageBase64'],
                                  fallback: const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          right: -24,
                          top: -20,
                          child: CircleAvatar(
                            radius: 64,
                            backgroundColor: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        Positioned(
                          left: -18,
                          bottom: -24,
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        Positioned(
                          right: 16,
                          top: 16,
                          child: InkWell(
                            onTap: () => _showEditProfile(p),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.palette, color: Colors.white, size: 15),
                                  SizedBox(width: 6),
                                  Text(
                                    'Ganti Cover',
                                    style: TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: GestureDetector(
                          onTap: () => ImageHelper.showPreview(
                            context,
                            imageData: p['profileImageBase64'],
                            title: 'Foto Profil',
                          ),
                          child: ClipOval(
                            child: ImageHelper.buildImageOrFallback(
                              base64Data: p['profileImageBase64'],
                              width: 88,
                              height: 88,
                              fallback: CircleAvatar(
                                radius: 44,
                                backgroundColor: _avatarColors[avatarIdx],
                                child: Text(
                                  displayName[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 36,
                                    fontWeight: FontWeight.bold,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.dark,
                    ),
                  ),
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      bio,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _StatCard(label: 'Total Pesanan', value: '${orders.length}'),
                      const SizedBox(width: 8),
                      _StatCard(label: 'Aktif', value: '$activeCount'),
                      const SizedBox(width: 8),
                      _StatCard(label: 'Selesai', value: '$doneCount'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.email, color: AppColors.primary),
                    title: Text(p['email']!),
                  ),
                  ListTile(
                    leading: const Icon(Icons.phone, color: AppColors.primary),
                    title: Text(p['phone']!.isEmpty ? '-' : p['phone']!),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.chat_bubble_outline, color: AppColors.primary),
                    title: const Text('Pesan / Chat Penjual'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ChatListScreen()),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.storefront, color: Colors.teal),
                    title: const Text('Daftar Jadi Penjual'),
                    subtitle: const Text('Buka toko jasa dan terima pesanan'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SellerRegisterScreen(isUpgrade: true),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.edit, color: AppColors.primary),
                    title: const Text('Edit Profil & Cover'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showEditProfile(p),
                  ),
                  ListTile(
                    leading: const Icon(Icons.help_outline, color: AppColors.primary),
                    title: const Text('Bantuan & Escrow'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showHelpSheet(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: const Text('Logout', style: TextStyle(color: Colors.red)),
                    onTap: () => _logout(context),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.field.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.dark)),
          ],
        ),
      ),
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final Map<String, String> current;
  final List<List<Color>> coverGradients;
  final List<String> coverNames;
  final List<Color> avatarColors;

  const _EditProfileSheet({
    required this.current,
    required this.coverGradients,
    required this.coverNames,
    required this.avatarColors,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _bioCtrl;
  late int _selectedCover;
  late int _selectedAvatar;
  String? _profileImgBase64;
  String? _coverImgBase64;
  String? _coverVideoUrl;
  bool _removeProfileImg = false;
  bool _removeCoverImg = false;
  bool _removeCoverVideo = false;
  bool _pickingImage = false;
  String? _errorMsg;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.current['name'] ?? '');
    _phoneCtrl = TextEditingController(
      text: widget.current['phone'] == '-' ? '' : (widget.current['phone'] ?? ''),
    );
    _bioCtrl = TextEditingController(text: widget.current['bio'] ?? '');
    _selectedCover = (int.tryParse(widget.current['coverIndex'] ?? '0') ?? 0)
        .clamp(0, widget.coverGradients.length - 1);
    _selectedAvatar = (int.tryParse(widget.current['avatarIndex'] ?? '0') ?? 0)
        .clamp(0, widget.avatarColors.length - 1);
    final existingProfile = widget.current['profileImageBase64'] ?? '';
    final existingCover = widget.current['coverImageBase64'] ?? '';
    final existingVideo = widget.current['coverVideoUrl'] ?? '';
    _profileImgBase64 = existingProfile.isNotEmpty ? existingProfile : null;
    _coverImgBase64 = existingCover.isNotEmpty ? existingCover : null;
    _coverVideoUrl = existingVideo.isNotEmpty ? existingVideo : null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _errorMsg = null;
    });
    final err = await AuthService.instance.updateProfile(
      name: _nameCtrl.text,
      phone: _phoneCtrl.text,
      bio: _bioCtrl.text,
      coverIndex: _selectedCover,
      avatarIndex: _selectedAvatar,
      profileImageBase64: _profileImgBase64,
      coverImageBase64: _coverImgBase64,
      coverVideoUrl: _coverVideoUrl,
      removeProfileImage: _removeProfileImg,
      removeCoverImage: _removeCoverImg,
      removeCoverVideo: _removeCoverVideo,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _errorMsg = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Edit Profil & Tampilan',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Background Profil',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.coverGradients.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final isSelected = _selectedCover == i;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCover = i),
                      child: Container(
                        width: 84,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: widget.coverGradients[i]),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppColors.dark : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            widget.coverNames[i],
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Warna Avatar',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(widget.avatarColors.length, (i) {
                  final active = _selectedAvatar == i;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedAvatar = i),
                    child: Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: widget.avatarColors[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? AppColors.dark : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: active
                          ? const Icon(Icons.check, color: Colors.white, size: 18)
                          : null,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              if (_pickingImage)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: LinearProgressIndicator(),
                ),
              if (_profileImgBase64 != null || _coverImgBase64 != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      if (_profileImgBase64 != null)
                        ClipOval(
                          child: ImageHelper.buildImageOrFallback(
                            base64Data: _profileImgBase64,
                            width: 44,
                            height: 44,
                            fallback: const SizedBox.shrink(),
                          ),
                        ),
                      if (_profileImgBase64 != null && _coverImgBase64 != null)
                        const SizedBox(width: 10),
                      if (_coverImgBase64 != null)
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ImageHelper.buildImageOrFallback(
                              base64Data: _coverImgBase64,
                              height: 44,
                              fallback: const SizedBox.shrink(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickingImage
                          ? null
                          : () async {
                              setState(() => _pickingImage = true);
                              final res = await ImageHelper.pickFromGallery();
                              if (!mounted) return;
                              setState(() => _pickingImage = false);
                              if (res.error != null) {
                                setState(() => _errorMsg = res.error);
                                return;
                              }
                              if (res.base64Data != null) {
                                setState(() {
                                  _profileImgBase64 = res.base64Data;
                                  _removeProfileImg = false;
                                  _errorMsg = null;
                                });
                              }
                            },
                      icon: const Icon(Icons.photo_camera, size: 18),
                      label: Text(_profileImgBase64 == null ? 'Foto Profil' : 'Ganti Foto'),
                    ),
                  ),
                  if (_profileImgBase64 != null)
                    IconButton(
                      tooltip: 'Hapus Foto Profil',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => setState(() {
                        _profileImgBase64 = null;
                        _removeProfileImg = true;
                      }),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickingImage
                          ? null
                          : () async {
                              setState(() => _pickingImage = true);
                              final res = await ImageHelper.pickFromGallery();
                              if (!mounted) return;
                              setState(() => _pickingImage = false);
                              if (res.error != null) {
                                setState(() => _errorMsg = res.error);
                                return;
                              }
                              if (res.base64Data != null) {
                                setState(() {
                                  _coverImgBase64 = res.base64Data;
                                  _removeCoverImg = false;
                                  _errorMsg = null;
                                });
                              }
                            },
                      icon: const Icon(Icons.wallpaper, size: 18),
                      label: Text(_coverImgBase64 == null ? 'Foto Cover' : 'Ganti Cover'),
                    ),
                  ),
                  if (_coverImgBase64 != null)
                    IconButton(
                      tooltip: 'Hapus Cover',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => setState(() {
                        _coverImgBase64 = null;
                        _removeCoverImg = true;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickingImage
                          ? null
                          : () async {
                              setState(() => _pickingImage = true);
                              final res = await ImageHelper.pickVideoFromGallery();
                              if (!mounted) return;
                              setState(() => _pickingImage = false);
                              if (res.error != null) {
                                setState(() => _errorMsg = res.error);
                                return;
                              }
                              if (res.base64Data != null) {
                                setState(() {
                                  _coverVideoUrl = res.base64Data;
                                  _removeCoverVideo = false;
                                  _errorMsg = null;
                                });
                              }
                            },
                      icon: const Icon(Icons.videocam, size: 18),
                      label: Text(_coverVideoUrl == null
                          ? 'Video Cover (Maks 10 detik)'
                          : 'Video Cover Terpasang ✓'),
                    ),
                  ),
                  if (_coverVideoUrl != null)
                    IconButton(
                      tooltip: 'Hapus Video Cover',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => setState(() {
                        _coverVideoUrl = null;
                        _removeCoverVideo = true;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _nameCtrl,
                hint: 'Nama Lengkap',
                icon: Icons.person,
                validator: (v) => Validators.required(v, 'Nama'),
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _phoneCtrl,
                hint: 'Nomor HP (contoh: 0812...)',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _bioCtrl,
                hint: 'Bio singkat (opsional)',
                icon: Icons.info_outline,
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(_errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Simpan Perubahan',
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
