import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/pocketbase_client.dart';
import '../../data/models/user_model.dart';

/// Akun & sesi (pengganti AuthProvider).
class AuthController extends GetxController {
  AuthController({AuthRemoteDataSource? remote})
      : _remote = remote ?? AuthRemoteDataSource();

  static const _kToken = 'session_token';
  static const _kUser = 'session_user';

  final AuthRemoteDataSource _remote;

  // ---- state reaktif (.obs) ----
  final currentUser = Rxn<UserModel>();
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final sessionExpired = false.obs;

  // ---- getter praktis (aman dipakai di dalam Obx) ----
  UserModel? get user => currentUser.value;
  bool get isAuthenticated => currentUser.value != null;
  bool get isLoggedIn => currentUser.value != null;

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
        currentUser.value = res.user;
        sessionExpired.value = false;
        await _saveSession(res.user, res.token);
      } on ApiException catch (e) {
        if (e.isUnauthorized || e.statusCode == 404) {
          await _clearSession();
          return false;
        }
        // tidak ada koneksi: lanjut dengan data tersimpan
        currentUser.value = saved;
      }
      return true;
    } catch (e) {
      debugPrint('Restore session error: $e');
      return false;
    }
  }

  /// Memastikan token masih berlaku sebelum sinkronisasi.
  Future<bool> verifySession() async {
    if (currentUser.value == null) return false;
    try {
      final res = await _remote.refresh();
      await _saveSession(res.user, res.token);
      sessionExpired.value = false;
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.statusCode == 404) {
        sessionExpired.value = true;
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
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final res = await _remote.register(name, email, password);
      currentUser.value = res.user;
      sessionExpired.value = false;
      await _saveSession(res.user, res.token);
      isLoading.value = false;
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (e) {
      debugPrint('Register error: $e');
      errorMessage.value = 'Gagal mendaftar akun. Silakan coba lagi.';
    }
    isLoading.value = false;
    return false;
  }

  Future<bool> login(String email, String password) async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final res = await _remote.login(email, password);
      currentUser.value = res.user;
      sessionExpired.value = false;
      await _saveSession(res.user, res.token);
      isLoading.value = false;
      return true;
    } on ApiException catch (e) {
      errorMessage.value = e.message;
    } catch (e) {
      debugPrint('Login error: $e');
      errorMessage.value = 'Gagal masuk ke akun.';
    }
    isLoading.value = false;
    return false;
  }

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

  Future<String?> updateName(String newName) async {
    final u = currentUser.value;
    if (u == null) return 'Kamu belum masuk.';
    final clean = newName.trim();
    if (clean.length < 3) return 'Nama minimal 3 karakter.';
    try {
      final updated = await _remote.updateName(u.userId, clean);
      currentUser.value = updated;
      final token = PocketBaseClient.instance.token ?? '';
      await _saveSession(updated, token);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Update name error: $e');
      return 'Gagal menyimpan nama.';
    }
  }

  Future<String?> changePassword(String oldPassword, String newPassword) async {
    final u = currentUser.value;
    if (u == null) return 'Kamu belum masuk.';
    if (newPassword.length < 8) return 'Kata sandi baru minimal 8 karakter.';
    try {
      await _remote.changePassword(u.userId, oldPassword, newPassword);
      final res = await _remote.login(u.email, newPassword);
      currentUser.value = res.user;
      await _saveSession(res.user, res.token);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Change password error: $e');
      return 'Gagal mengganti kata sandi.';
    }
  }

  Future<void> logout() async {
    currentUser.value = null;
    errorMessage.value = null;
    sessionExpired.value = false;
    await _clearSession();
  }
}
