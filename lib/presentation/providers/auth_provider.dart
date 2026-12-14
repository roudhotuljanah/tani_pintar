import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/pocketbase_client.dart';
import '../../data/models/user_model.dart';

/// Akun & sesi. Data akun ada di server PocketBase; token disimpan di perangkat
/// sehingga pengguna tetap masuk (dan bisa melihat riwayat offline) saat aplikasi dibuka lagi.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRemoteDataSource? remote})
      : _remote = remote ?? AuthRemoteDataSource();

  static const _kToken = 'session_token';
  static const _kUser = 'session_user';

  final AuthRemoteDataSource _remote;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _sessionExpired = false;

  UserModel? get currentUser => _currentUser;
  UserModel? get user => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoggedIn => _currentUser != null;

  /// true bila token sudah tidak berlaku (perlu masuk lagi untuk sinkronisasi).
  bool get sessionExpired => _sessionExpired;

  // ------------------------------------------------------------- sesi

  Future<void> _saveSession(UserModel user, String token) async {
    PocketBaseClient.instance.token = token;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kToken, token);
      await p.setString(
        _kUser,
        jsonEncode({
          'userId': user.userId,
          'name': user.name,
          'email': user.email,
          'role': user.role,
          'createdAt': user.createdAt.toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('Save session error: $e');
    }
  }

  Future<void> _clearSession() async {
    PocketBaseClient.instance.token = null;
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_kToken);
      await p.remove(_kUser);
    } catch (e) {
      debugPrint('Clear session error: $e');
    }
  }

  /// Dipanggil di layar pembuka. true = pengguna masih punya sesi.
  /// Tanpa koneksi, sesi lama tetap dipakai (mode offline).
  Future<bool> restoreSession() async {
    try {
      final p = await SharedPreferences.getInstance();
      final token = p.getString(_kToken);
      final raw = p.getString(_kUser);
      if (token == null || raw == null) return false;

      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final saved = UserModel.fromJson(map);
      PocketBaseClient.instance.token = token;

      try {
        final res = await _remote.refresh();
        _currentUser = res.user;
        _sessionExpired = false;
        await _saveSession(res.user, res.token);
      } on ApiException catch (e) {
        if (e.isUnauthorized || e.statusCode == 404) {
          // sesi sudah tidak berlaku
          await _clearSession();
          return false;
        }
        // tidak ada koneksi: lanjut dengan data tersimpan
        _currentUser = saved;
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Restore session error: $e');
      return false;
    }
  }

  /// Memastikan token masih berlaku sebelum sinkronisasi.
  /// Mengembalikan false bila sesi berakhir. Error jaringan dilempar ulang.
  Future<bool> verifySession() async {
    if (_currentUser == null) return false;
    try {
      final res = await _remote.refresh();
      await _saveSession(res.user, res.token);
      _sessionExpired = false;
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.statusCode == 404) {
        _sessionExpired = true;
        notifyListeners();
        return false;
      }
      rethrow;
    }
  }

  // ------------------------------------------------------ masuk / daftar

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _remote.register(name, email, password);
      _currentUser = res.user;
      _sessionExpired = false;
      await _saveSession(res.user, res.token);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('Register error: $e');
      _errorMessage = 'Gagal mendaftar akun. Silakan coba lagi.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _remote.login(email, password);
      _currentUser = res.user;
      _sessionExpired = false;
      await _saveSession(res.user, res.token);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('Login error: $e');
      _errorMessage = 'Gagal masuk ke akun.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Kirim tautan atur ulang sandi ke email (server perlu pengaturan email/SMTP).
  /// Mengembalikan pesan error, atau null bila permintaan diterima.
  Future<String?> requestPasswordReset(String email) async {
    final clean = email.trim();
    if (clean.isEmpty) return 'Email wajib diisi.';
    try {
      await _remote.requestPasswordReset(clean);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal mengirim permintaan.';
    }
  }

  // ------------------------------------------------------------- profil

  /// Ubah nama tampilan. Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> updateName(String newName) async {
    final u = _currentUser;
    if (u == null) return 'Kamu belum masuk.';
    final clean = newName.trim();
    if (clean.length < 3) return 'Nama minimal 3 karakter.';
    try {
      final updated = await _remote.updateName(u.userId, clean);
      _currentUser = updated;
      final token = PocketBaseClient.instance.token ?? '';
      await _saveSession(updated, token);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Update name error: $e');
      return 'Gagal menyimpan nama.';
    }
  }

  /// Ganti kata sandi. Setelah berhasil, masuk ulang otomatis memakai sandi baru
  /// karena server membatalkan token lama.
  Future<String?> changePassword(String oldPassword, String newPassword) async {
    final u = _currentUser;
    if (u == null) return 'Kamu belum masuk.';
    if (newPassword.length < 8) return 'Kata sandi baru minimal 8 karakter.';
    try {
      await _remote.changePassword(u.userId, oldPassword, newPassword);
      final res = await _remote.login(u.email, newPassword);
      _currentUser = res.user;
      await _saveSession(res.user, res.token);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Change password error: $e');
      return 'Gagal mengganti kata sandi.';
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    _errorMessage = null;
    _sessionExpired = false;
    await _clearSession();
    notifyListeners();
  }
}
