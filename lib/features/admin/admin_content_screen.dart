import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/image_helper.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/service_category.dart';
import '../../services/app_config_service.dart';
import '../../services/auth_service.dart';

/// Halaman khusus Admin untuk mengedit konten beranda (termasuk foto/gambar),
/// gambar QRIS, metode pembayaran, pengumuman, dan notice update aplikasi.
/// Tidak dapat diakses/diubah oleh Buyer maupun Seller.
class AdminContentScreen extends StatefulWidget {
  const AdminContentScreen({super.key});

  @override
  State<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends State<AdminContentScreen> {
  final _form = GlobalKey<FormState>();

  bool _checkingRole = true;
  bool _isAdmin = false;

  late bool _featuredEnabled;
  late TextEditingController _featuredBadge;
  late TextEditingController _featuredTitle;
  late TextEditingController _featuredSubtitle;
  late String _featuredCategory;
  late TextEditingController _featuredButton;
  late String _featuredImageData;

  late bool _announcementEnabled;
  late TextEditingController _announcementText;

  late String _qrisImageData;
  late List<PaymentMethodConfig> _paymentMethods;

  late TextEditingController _latestVersion;
  late TextEditingController _updateMessage;
  late TextEditingController _updateUrl;
  late bool _forceUpdate;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = AppConfigService.instance.config;
    _featuredEnabled = c.featuredEnabled;
    _featuredBadge = TextEditingController(text: c.featuredBadge);
    _featuredTitle = TextEditingController(text: c.featuredTitle);
    _featuredSubtitle = TextEditingController(text: c.featuredSubtitle);
    _featuredCategory =
        ServiceCategory.all.any((cat) => cat.name == c.featuredCategory)
            ? c.featuredCategory
            : ServiceCategory.all.first.name;
    _featuredButton = TextEditingController(text: c.featuredButtonText);
    _featuredImageData = c.featuredImageData;

    _announcementEnabled = c.announcementEnabled;
    _announcementText = TextEditingController(text: c.announcementText);

    _qrisImageData = c.qrisImageData;
    _paymentMethods = c.paymentMethods.map((m) => m.copyWith()).toList();

    _latestVersion = TextEditingController(text: c.latestVersion);
    _updateMessage = TextEditingController(text: c.updateMessage);
    _updateUrl = TextEditingController(text: c.updateUrl);
    _forceUpdate = c.forceUpdate;

    _verifyAdminRole();
  }

  Future<void> _verifyAdminRole() async {
    final role = await AuthService.instance.currentRole();
    if (!mounted) return;
    setState(() {
      _isAdmin = role == 'admin';
      _checkingRole = false;
    });
  }

  @override
  void dispose() {
    _featuredBadge.dispose();
    _featuredTitle.dispose();
    _featuredSubtitle.dispose();
    _featuredButton.dispose();
    _announcementText.dispose();
    _latestVersion.dispose();
    _updateMessage.dispose();
    _updateUrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool isQris}) async {
    final res = await ImageHelper.pickFromGallery();
    if (!mounted) return;
    if (res.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error!)));
      return;
    }
    if (res.base64Data != null && res.base64Data!.isNotEmpty) {
      setState(() {
        if (isQris) {
          _qrisImageData = res.base64Data!;
        } else {
          _featuredImageData = res.base64Data!;
        }
      });
    }
  }

  Future<void> _editPaymentMethod(int index) async {
    final item = _paymentMethods[index];
    final numCtrl = TextEditingController(text: item.accountNumber);
    final ownerCtrl = TextEditingController(text: item.accountOwner);
    final nameCtrl = TextEditingController(text: item.name);

    final updated = await showDialog<PaymentMethodConfig?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${item.id}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Tampilan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: numCtrl,
                decoration: InputDecoration(
                  labelText: item.category == 'QRIS'
                      ? 'NMID / ID Merchant'
                      : 'Nomor Rekening / VA / HP',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ownerCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Pemilik Rekening',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              ctx,
              item.copyWith(
                name: nameCtrl.text.trim().isEmpty
                    ? item.name
                    : nameCtrl.text.trim(),
                accountNumber: numCtrl.text.trim(),
                accountOwner: ownerCtrl.text.trim().isEmpty
                    ? item.accountOwner
                    : ownerCtrl.text.trim(),
              ),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (updated != null && mounted) {
      setState(() => _paymentMethods[index] = updated);
    }
  }

  Future<void> _save() async {
    if (!_isAdmin) return;
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    await AppConfigService.instance.updateConfig(
      AppConfig(
        featuredEnabled: _featuredEnabled,
        featuredBadge: _featuredBadge.text.trim(),
        featuredTitle: _featuredTitle.text.trim(),
        featuredSubtitle: _featuredSubtitle.text.trim(),
        featuredCategory: _featuredCategory,
        featuredButtonText: _featuredButton.text.trim(),
        featuredImageData: _featuredImageData,
        announcementEnabled: _announcementEnabled,
        announcementText: _announcementText.text.trim(),
        qrisImageData: _qrisImageData,
        paymentMethods: _paymentMethods,
        latestVersion: _latestVersion.text.trim().isEmpty
            ? AppConfigService.currentAppVersion
            : _latestVersion.text.trim(),
        updateMessage: _updateMessage.text.trim(),
        updateUrl: _updateUrl.text.trim(),
        forceUpdate: _forceUpdate,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Konten beranda, gambar, metode pembayaran & notice update berhasil disimpan!',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingRole) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_isAdmin) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.dark,
          foregroundColor: Colors.white,
          title: const Text('Akses Ditolak'),
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Halaman ini hanya dapat diakses dan diubah oleh Admin.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6FB),
      appBar: AppBar(
        backgroundColor: AppColors.dark,
        foregroundColor: Colors.white,
        title: const Text('Edit Konten, Gambar & Pembayaran'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Banner Layanan Unggulan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Switch(
                          value: _featuredEnabled,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => setState(() => _featuredEnabled = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ImageHelper.buildImageOrFallback(
                            base64Data: _featuredImageData,
                            width: 72,
                            height: 72,
                            fallback: Image.asset(
                              'flutter_assets/images/logo.jpeg',
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _pickImage(isQris: false),
                                icon: const Icon(Icons.photo_library, size: 16),
                                label: const Text('Ganti Foto'),
                              ),
                              if (_featuredImageData.isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      setState(() => _featuredImageData = ''),
                                  icon: const Icon(Icons.delete_outline,
                                      size: 16, color: Colors.red),
                                  label: const Text('Reset',
                                      style: TextStyle(color: Colors.red)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _featuredBadge,
                      decoration: const InputDecoration(
                        labelText: 'Label Badge',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _featuredTitle,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Judul wajib diisi'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Judul Layanan Unggulan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _featuredSubtitle,
                      decoration: const InputDecoration(
                        labelText: 'Subjudul / Harga / Promo',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _featuredCategory,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Tujuan',
                        border: OutlineInputBorder(),
                      ),
                      items: ServiceCategory.all
                          .map((c) => DropdownMenuItem(
                              value: c.name, child: Text(c.name)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _featuredCategory = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _featuredButton,
                      decoration: const InputDecoration(
                        labelText: 'Teks Tombol',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Metode Pembayaran & Gambar QRIS',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Hanya Admin yang dapat mengubah nomor rekening, e-wallet, status aktif, dan gambar QRIS.',
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: ImageHelper.buildImageOrFallback(
                            base64Data: _qrisImageData,
                            width: 68,
                            height: 68,
                            fallback: Container(
                              width: 68,
                              height: 68,
                              color: AppColors.field,
                              child: const Icon(Icons.qr_code_2,
                                  color: AppColors.dark, size: 36),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _pickImage(isQris: true),
                                icon: const Icon(Icons.qr_code_scanner, size: 16),
                                label: const Text('Upload QRIS'),
                              ),
                              if (_qrisImageData.isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      setState(() => _qrisImageData = ''),
                                  icon: const Icon(Icons.delete_outline,
                                      size: 16, color: Colors.red),
                                  label: const Text('Hapus',
                                      style: TextStyle(color: Colors.red)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                    ...List.generate(_paymentMethods.length, (i) {
                      final m = _paymentMethods[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${m.name} (${m.category})',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        subtitle: Text(
                          '${m.accountOwner} • ${m.accountNumber}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit ${m.id}',
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () => _editPaymentMethod(i),
                            ),
                            Switch(
                              value: m.enabled,
                              activeThumbColor: AppColors.primary,
                              onChanged: (v) => setState(
                                () => _paymentMethods[i] =
                                    m.copyWith(enabled: v),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pengumuman Beranda',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Switch(
                          value: _announcementEnabled,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) =>
                              setState(() => _announcementEnabled = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _announcementText,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Teks Pengumuman / Promo',
                        hintText:
                            'Contoh: Diskon 10% untuk pemesanan pertama minggu ini!',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notice Update Aplikasi',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Versi terpasang saat ini: v${AppConfigService.currentAppVersion}. Isi versi lebih tinggi (mis. 1.1.0) untuk memunculkan notice di aplikasi pengguna.',
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _latestVersion,
                      decoration: const InputDecoration(
                        labelText: 'Versi Terbaru (contoh: 1.1.0)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _updateMessage,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Pesan / Catatan Pembaruan',
                        hintText:
                            'Contoh: Perbaikan bug & fitur baru telah tersedia.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _updateUrl,
                      decoration: const InputDecoration(
                        labelText: 'Link Update / Play Store (opsional)',
                        hintText:
                            'https://play.google.com/store/apps/details?id=...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Wajib Update (tidak bisa ditutup)'),
                      value: _forceUpdate,
                      activeThumbColor: AppColors.primary,
                      onChanged: (v) => setState(() => _forceUpdate = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Simpan Perubahan',
              onPressed: _save,
              loading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}
