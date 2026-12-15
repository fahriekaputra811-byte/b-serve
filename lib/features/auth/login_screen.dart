import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  final bool returnToPrevious;
  const LoginScreen({super.key, this.returnToPrevious = false});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;
  bool _rememberMe = true;

  @override
  void initState() {
    super.initState();
    _loadRemembered();
  }

  Future<void> _loadRemembered() async {
    final enabled = await AuthService.instance.isRememberMeEnabled();
    final email = await AuthService.instance.rememberedEmail();
    if (!mounted) return;
    setState(() {
      _rememberMe = enabled;
      if (email != null && email.isNotEmpty) {
        _id.text = email;
      }
    });
  }

  @override
  void dispose() {
    _id.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _navigateByRole() async {
    await AuthService.instance.setRememberMe(_rememberMe, _id.text);
    final role = await AuthService.instance.currentRole();
    if (!mounted) return;
    if (widget.returnToPrevious && role == 'buyer') {
      Navigator.pop(context, true);
      return;
    }
    final route = switch (role) {
      'admin' => AppRoutes.admin,
      'seller' => AppRoutes.seller,
      _ => AppRoutes.home,
    };
    Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final error = await AuthService.instance.login(_id.text, _pass.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await _navigateByRole();
  }

  Future<void> _socialLogin(Future<String?> Function() action) async {
    setState(() => _loading = true);
    final error = await action();
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await _navigateByRole();
  }

  void _fillDemo(String email, String password) {
    _id.text = email;
    _pass.text = password;
  }

  Future<void> _showResetPasswordDialog() async {
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => const _ResetPasswordDialog(),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('B-serve',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.dark)),
                const Text('Jasa Kreatif, Solusi Digital, dalam Satu Aplikasi',
                    style: TextStyle(fontSize: 11, color: AppColors.primary)),
                const SizedBox(height: 20),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, child) => Opacity(
                    opacity: v,
                    child: Transform.scale(scale: 0.94 + (0.06 * v), child: child),
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, AppColors.accent],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'flutter_assets/images/logo.jpeg',
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 72,
                              height: 72,
                              color: Colors.white24,
                              child: const Icon(Icons.laptop_mac, size: 42, color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Marketplace Jasa Kreatif',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Pesan desain, web, foto & video dengan pembayaran aman.',
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AppTextField(
                  controller: _id,
                  hint: 'Email atau No. HP',
                  icon: Icons.email,
                  textInputAction: TextInputAction.next,
                  validator: (v) => Validators.required(v, 'Email / No. HP'),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _pass,
                  hint: 'Password',
                  icon: Icons.key,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  validator: Validators.password,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: _rememberMe,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() => _rememberMe = v ?? false),
                        ),
                        const Text('Ingat Saya', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                    TextButton(
                      onPressed: _showResetPasswordDialog,
                      child: const Text('Lupa Password?'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                PrimaryButton(label: 'Login', onPressed: _submit, loading: _loading),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRoutes.register),
                    child: const Text.rich(TextSpan(
                      text: 'Belum Punya Akun? ',
                      style: TextStyle(color: AppColors.accent),
                      children: [
                        TextSpan(
                          text: 'Daftar',
                          style: TextStyle(color: AppColors.dark, fontWeight: FontWeight.bold),
                        ),
                      ],
                    )),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.sellerRegister),
                    icon: const Icon(Icons.storefront, size: 18),
                    label: const Text('Ingin buka jasa? Daftar Jadi Penjual'),
                  ),
                ),
                const Divider(height: 24, color: AppColors.primary),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Google',
                        loading: _loading,
                        onPressed: () =>
                            _socialLogin(AuthService.instance.loginWithGoogle),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Apple',
                        loading: _loading,
                        onPressed: () =>
                            _socialLogin(AuthService.instance.loginWithApple),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.field.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Akun Demo Cepat (Klik untuk isi):',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label: const Text('Admin'),
                            onPressed: () =>
                                _fillDemo(AuthService.adminEmail, 'admin123'),
                          ),
                          ActionChip(
                            label: const Text('Penjual'),
                            onPressed: () =>
                                _fillDemo(AuthService.sellerDemoEmail, 'penjual123'),
                          ),
                          ActionChip(
                            label: const Text('Pembeli'),
                            onPressed: () =>
                                _fillDemo(AuthService.buyerDemoEmail, 'user123'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog();

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  String? _errorMsg;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _newPassCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset Password'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _emailCtrl,
                hint: 'Email terdaftar',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const SizedBox(height: 10),
              AppTextField(
                controller: _phoneCtrl,
                hint: 'Nomor HP terdaftar',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
              ),
              const SizedBox(height: 10),
              AppTextField(
                controller: _newPassCtrl,
                hint: 'Password baru',
                icon: Icons.lock_reset,
                isPassword: true,
                validator: Validators.password,
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(_errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final err = await AuthService.instance.resetPassword(
              email: _emailCtrl.text,
              phone: _phoneCtrl.text,
              newPassword: _newPassCtrl.text,
            );
            if (!context.mounted) return;
            if (err != null) {
              setState(() => _errorMsg = err);
              return;
            }
            Navigator.pop(context, 'Password berhasil direset. Silakan login.');
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
