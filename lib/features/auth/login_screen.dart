import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _id.dispose();
    _pass.dispose();
    super.dispose();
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
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  void _soon(String s) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('Login $s segera hadir')));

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
                const SizedBox(height: 24),
                const Center(
                  child: Icon(Icons.laptop_mac, size: 120, color: AppColors.primary),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _id,
                  hint: 'Email atau No. HP',
                  icon: Icons.email,
                  validator: (v) => Validators.required(v, 'Email / No. HP'),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _pass,
                  hint: 'Password',
                  icon: Icons.key,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 16),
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
                const Divider(height: 32, color: AppColors.primary),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(label: 'Google', onPressed: () => _soon('Google')),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(label: 'Apple', onPressed: () => _soon('Apple')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
