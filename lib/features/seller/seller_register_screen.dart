import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/service_category.dart';
import '../../services/auth_service.dart';
import '../auth/widgets/verification_code_dialog.dart';

/// Halaman pendaftaran menjadi Penjual / Penyedia Jasa di B-serve.
/// Mendukung upgrade dari akun Pembeli yang sedang login maupun daftar baru.
class SellerRegisterScreen extends StatefulWidget {
  final bool isUpgrade;
  const SellerRegisterScreen({super.key, this.isUpgrade = false});

  @override
  State<SellerRegisterScreen> createState() => _SellerRegisterScreenState();
}

class _SellerRegisterScreenState extends State<SellerRegisterScreen> {
  static const _customCategoryOption = 'Lainnya (Ketik Mandiri)';

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _storeName = TextEditingController();
  final _customCategory = TextEditingController();
  final _desc = TextEditingController();

  String _category = ServiceCategory.all.first.name;
  bool _loading = false;

  bool get _isCustomCategory => _category == _customCategoryOption;

  String get _resolvedCategory =>
      _isCustomCategory ? _customCategory.text.trim() : _category;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass, _storeName, _customCategory, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!widget.isUpgrade) {
      final verified = await showEmailVerificationDialog(
        context,
        email: _email.text,
        password: _pass.text,
      );
      if (!verified || !mounted) return;
    }
    setState(() => _loading = true);
    try {
      String? error;
      if (widget.isUpgrade) {
        error = await AuthService.instance.upgradeToSeller(
          storeName: _storeName.text,
          category: _resolvedCategory,
          description: _desc.text,
        );
      } else {
        error = await AuthService.instance.register(
          name: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _pass.text,
          role: 'seller',
          storeName: _storeName.text,
          sellerCategory: _resolvedCategory,
          sellerDescription: _desc.text,
        );
      }

      if (!mounted) return;
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
        return;
      }

      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.seller, (_) => false);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Daftar Jadi Penjual'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.storefront, size: 36, color: Colors.teal.shade700),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Buka toko jasa Anda di B-serve, kelola layanan, dan terima pesanan pelanggan.',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (!widget.isUpgrade) ...[
                  AppTextField(
                    controller: _name,
                    hint: 'Nama Lengkap Pemilik',
                    icon: Icons.person,
                    validator: (v) => Validators.required(v, 'Nama'),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _email,
                    hint: 'Email',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _phone,
                    hint: 'Nomor HP',
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: _pass,
                    hint: 'Password',
                    icon: Icons.key,
                    isPassword: true,
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 12),
                ],
                AppTextField(
                  controller: _storeName,
                  hint: 'Nama Toko / Studio Jasa',
                  icon: Icons.store,
                  validator: (v) => Validators.required(v, 'Nama Toko'),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Kategori Keahlian Utama',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  dropdownColor: Colors.white,
                  style: const TextStyle(color: AppColors.primary, fontSize: 15),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.field,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircleAvatar(
                        backgroundColor: AppColors.primary,
                        child: Icon(Icons.category, color: Colors.white, size: 18),
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: [
                    ...ServiceCategory.all
                        .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name))),
                    const DropdownMenuItem(
                      value: _customCategoryOption,
                      child: Text(_customCategoryOption),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                if (_isCustomCategory) ...[
                  const SizedBox(height: 10),
                  AppTextField(
                    controller: _customCategory,
                    hint: 'Ketik kategori jasa Anda (mis. Jasa Make Up)',
                    icon: Icons.edit,
                    validator: (v) {
                      if (!_isCustomCategory) return null;
                      if (v == null || v.trim().length < 3) {
                        return 'Masukkan nama kategori minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _desc,
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Jelaskan keahlian/layanan minimal 10 karakter'
                      : null,
                  decoration: InputDecoration(
                    hintText: 'Deskripsi singkat jasa & pengalaman Anda...',
                    filled: true,
                    fillColor: AppColors.field,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: widget.isUpgrade ? 'Aktifkan Akun Penjual' : 'Daftar Sebagai Penjual',
                  onPressed: _submit,
                  loading: _loading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
