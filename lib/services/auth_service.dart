import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<String?> register({
    required String email,
    required String password,
    required String nama,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.updateDisplayName(nama.trim());
      await credential.user?.sendEmailVerification();
      await _auth.signOut();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    } catch (e) {
      return 'Terjadi kesalahan. Coba lagi.';
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credential.user?.emailVerified == false) {
        await _auth.signOut();
        return 'Email belum diverifikasi. Cek inbox atau folder spam.';
      }

      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    }
  }

  /// Cek status verifikasi dengan cara login sementara,
  /// reload user, cek emailVerified, lalu logout lagi.
  /// Butuh email & password karena currentUser sudah null setelah signOut.
  Future<bool> cekStatusVerifikasi({
    required String email,
    required String password,
  }) async {
    try {
      // Login sementara untuk bisa reload
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Reload dari server agar emailVerified ter-update
      await credential.user?.reload();
       // TAMBAH INI — lihat di console Chrome
    debugPrint('=== CEK VERIFIKASI ===');
    debugPrint('currentUser: ${_auth.currentUser?.email}');
    debugPrint('emailVerified: ${_auth.currentUser?.emailVerified}');
      final verified = _auth.currentUser?.emailVerified ?? false;

      if (verified) {
       
        notifyListeners();
        return true;
      } else {
        // Belum verified, logout lagi
        await _auth.signOut();
        return false;
      }
    } catch (e) {
      return false;
    }
  }

  Future<String?> kirimUlangVerifikasi({
    required String email,
    required String password,
  }) async {
    try {
      // Perlu login dulu karena currentUser null
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.sendEmailVerification();
      await _auth.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    } catch (e) {
      return 'Gagal mengirim email. Coba lagi.';
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    notifyListeners();
  }

  Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    }
  }

  String _pesanError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Email sudah digunakan. Gunakan email lain.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah. Minimal 6 karakter.';
      case 'user-not-found':
        return 'Email tidak ditemukan.';
      case 'wrong-password':
        return 'Password salah.';
      case 'user-disabled':
        return 'Akun dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      default:
        return 'Login gagal. Periksa email dan password.';
    }
  }
}