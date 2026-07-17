import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import 'login_screen.dart';
import 'auth_wrapper.dart';

class EmailVerificationScreen extends StatefulWidget {
  // Terima email & password dari RegisterScreen
  // karena dibutuhkan untuk login sementara saat cek verifikasi
  final String email;
  final String password;

  const EmailVerificationScreen({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  Timer? _timer;
  bool _isChecking = false;
  bool _isResending = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    // Cek otomatis tiap 5 detik (tidak perlu terlalu sering)
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _checkStatus());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStatus({bool manual = false}) async {
    if (_isChecking) return;
    setState(() => _isChecking = true);

    final verified = await context.read<AuthService>().cekStatusVerifikasi(
          email: widget.email,
          password: widget.password,
        );

    if (!mounted) return;
    setState(() => _isChecking = false);

    if (verified) {
      _timer?.cancel();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const AuthWrapper(),
        ),
        (route) => false,
      );
    } else if (manual) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email belum diverifikasi. Coba cek folder spam.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Future<void> _resendEmail() async {
    if (_resendCooldown > 0) return;
    setState(() => _isResending = true);

    final error = await context.read<AuthService>().kirimUlangVerifikasi(
          email: widget.email,
          password: widget.password,
        );

    if (!mounted) return;
    setState(() => _isResending = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Email verifikasi telah dikirim ulang'),
        backgroundColor: error == null ? Colors.green : Colors.red,
      ),
    );

    if (error == null) {
      setState(() => _resendCooldown = 60);
      _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_resendCooldown <= 1) {
          t.cancel();
          setState(() => _resendCooldown = 0);
        } else {
          setState(() => _resendCooldown--);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppConstants.primaryGreen),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.mark_email_unread_outlined,
                  size: 80, color: AppConstants.primaryGreen),
              const SizedBox(height: 24),
              const Text(
                'Verifikasi Email Anda',
                style:
                    TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Kami telah mengirimkan tautan verifikasi ke ${widget.email}. '
                'Silakan cek inbox (atau folder spam) lalu klik tautannya.',
                style: const TextStyle(color: Colors.grey, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed:
                      _isChecking ? null : () => _checkStatus(manual: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isChecking
                      ? const CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2)
                      : const Text('Saya Sudah Verifikasi',
                          style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: (_isResending || _resendCooldown > 0)
                    ? null
                    : _resendEmail,
                child: Text(
                  _resendCooldown > 0
                      ? 'Kirim ulang dalam ${_resendCooldown}s'
                      : 'Kirim Ulang Email',
                  style:
                      const TextStyle(color: AppConstants.primaryGreen),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}