import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import 'widgets/verification_code_dialog.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final verified = await showEmailVerificationDialog(
      context,
      email: _email.text,
      password: _pass.text,
    );
    if (!verified || !mounted) return;
    setState(() => _loading = true);
    final error = await AuthService.instance.register(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      password: _pass.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (_) => false);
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
                const Center(
                  child: Icon(Icons.assignment_turned_in, size: 90, color: AppColors.primary),
                ),
                const Text('Daftar Akun',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.dark)),
                const Text('Buat akun untuk mulai menggunakan B-serve',
                    style: TextStyle(fontSize: 12, color: AppColors.primary)),
                const SizedBox(height: 20),
                AppTextField(
                  controller: _name,
                  hint: 'Nama Lengkap',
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
                const SizedBox(height: 24),
                PrimaryButton(label: 'Daftar', onPressed: _submit, loading: _loading),
                const SizedBox(height: 12),
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text.rich(TextSpan(
                      text: 'Sudah Punya Akun? ',
                      style: TextStyle(color: AppColors.accent),
                      children: [
                        TextSpan(
                          text: 'Login',
                          style: TextStyle(color: AppColors.dark, fontWeight: FontWeight.bold),
                        ),
                      ],
                    )),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.sellerRegister),
                    icon: const Icon(Icons.storefront, size: 18),
                    label: const Text('Daftar Jadi Penjual'),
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
