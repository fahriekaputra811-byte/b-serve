import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/auth_service.dart';

/// Mengirim email verifikasi resmi melalui Firebase Auth (100% gratis)
/// dan menunggu pengguna mengklik link di inbox/spam sebelum menyelesaikan pendaftaran.
Future<bool> showEmailVerificationDialog(
  BuildContext context, {
  required String email,
  required String password,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _EmailVerificationDialog(
      email: email.trim(),
      password: password,
    ),
  );
  return result == true;
}

class _EmailVerificationDialog extends StatefulWidget {
  final String email;
  final String password;
  const _EmailVerificationDialog({
    required this.email,
    required this.password,
  });

  @override
  State<_EmailVerificationDialog> createState() =>
      _EmailVerificationDialogState();
}

class _EmailVerificationDialogState extends State<_EmailVerificationDialog> {
  Timer? _pollTimer;
  bool _sending = true;
  bool _checking = false;
  bool _sent = false;
  String? _statusMessage;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sendInitial();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startAutoCheck() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!mounted || !_sent || _checking) return;
      final verified = await AuthService.instance.checkFirebaseEmailVerified();
      if (verified && mounted) {
        _pollTimer?.cancel();
        Navigator.pop(context, true);
      }
    });
  }

  Future<void> _sendInitial() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final res = await AuthService.instance.sendFirebaseEmailVerification(
      email: widget.email,
      password: widget.password,
    );
    if (!mounted) return;
    if (res.alreadyVerified) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _sending = false;
      _sent = res.ok;
      _error = res.error;
      if (res.ok) {
        _statusMessage = 'Link verifikasi telah dikirim ke ${widget.email}.';
      }
    });
    if (res.ok) {
      _startAutoCheck();
    }
  }

  Future<void> _resend() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final err = await AuthService.instance.resendFirebaseEmailVerification();
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (err != null) {
        _error = err;
      } else {
        _sent = true;
        _statusMessage = 'Email verifikasi dikirim ulang ke ${widget.email}.';
      }
    });
    if (err == null) {
      _startAutoCheck();
    }
  }

  Future<void> _checkVerified() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    final verified = await AuthService.instance.checkFirebaseEmailVerified();
    if (!mounted) return;
    setState(() => _checking = false);
    if (verified) {
      _pollTimer?.cancel();
      Navigator.pop(context, true);
    } else {
      setState(() {
        _error =
            'Email belum terverifikasi. Buka inbox/folder Spam, klik link dari Firebase, lalu tekan tombol ini lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.mark_email_read, color: AppColors.primary),
          SizedBox(width: 8),
          Expanded(child: Text('Verifikasi Email')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_sending) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              ),
              const Center(
                child: Text(
                  'Mengirim link verifikasi Firebase...',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ] else ...[
              if (_sent) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.field.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusMessage ??
                        'Link verifikasi telah dikirim ke ${widget.email}.',
                    style: const TextStyle(fontSize: 13, color: AppColors.dark),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '1. Buka aplikasi email (Gmail / email Anda).\n'
                  '2. Cek Inbox atau folder Spam lalu klik link verifikasi.\n'
                  '3. Aplikasi sedang menunggu otomatis — begitu terverifikasi akan langsung masuk.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade800,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Menunggu verifikasi otomatis...',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
              if (_sent) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _sending ? null : _resend,
                    child: const Text('Kirim Ulang Email'),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        if (!_sent && !_sending)
          ElevatedButton(
            onPressed: _sendInitial,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Coba Kirim Lagi'),
          ),
        if (_sent && !_sending)
          ElevatedButton(
            onPressed: _checking ? null : _checkVerified,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: _checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Saya Sudah Klik Link'),
          ),
      ],
    );
  }
}
