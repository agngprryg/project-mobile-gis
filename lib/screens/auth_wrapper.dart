import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'map_screen.dart';
import 'splash_screen.dart';

/// Widget ini menentukan halaman mana yang ditampilkan
/// berdasarkan status login user secara realtime.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: context.read<AuthService>().authStateChanges,
      builder: (context, snapshot) {
        // Masih loading status auth
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        // User sudah login → ke MapScreen
        if (snapshot.hasData && snapshot.data != null) {
          return const MapScreen();
        }

        // Belum login → ke LoginScreen
        return const LoginScreen();
      },
    );
  }
}
