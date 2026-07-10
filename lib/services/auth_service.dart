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
          email: email.trim(), password: password);
      await credential.user?.updateDisplayName(nama.trim());
      await credential.user?.sendEmailVerification();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    } catch (e) {
      return 'terjadi kesalahan nih di register, coba lagi ya';
    }
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);

      // Refresh data user biar status verifikasi terkini
      await credential.user?.reload();

      if (_auth.currentUser != null && !_auth.currentUser!.emailVerified) {
        return 'EMAIL_NOT_VERIFIED';
      }

      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    } catch (e) {
      return 'Terjadi kesalahan nih di login, coba lagi ya';
    }
  }

  // Cek ulang status verifikasi email (reload dari server dulu)
  Future<bool> cekStatusVerifikasi() async {
    await _auth.currentUser?.reload();
    notifyListeners();
    return _auth.currentUser?.emailVerified ?? false;
  }

  // Kirim ulang email verifikasi
  Future<String?> kirimUlangVerifikasi() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      return _pesanError(e.code);
    } catch (e) {
      return 'Gagal mengirim email verifikasi, coba lagi ya';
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