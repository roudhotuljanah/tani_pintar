import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthRemoteDataSource {
  static const String _registeredUsersKey = 'registered_users_list';
  static const String _userPasswordsKey = 'user_passwords_map';

  // Pengguna bawaan untuk testing
  final List<UserModel> _defaultUsers = [
    UserModel(
      userId: 'u001',
      name: 'Petani Uji',
      email: 'petani@tanipintar.id',
      createdAt: DateTime.now(),
    ),
  ];

  final Map<String, String> _defaultPasswords = {
    'petani@tanipintar.id': 'password123',
  };

  /// Memuat daftar pengguna terdaftar dari SharedPreferences
  Future<List<UserModel>> _getStoredUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usersJson = prefs.getString(_registeredUsersKey);
    if (usersJson == null || usersJson.isEmpty) {
      return List.from(_defaultUsers);
    }
    try {
      final List<dynamic> decoded = jsonDecode(usersJson);
      return decoded.map((item) => UserModel.fromJson(item)).toList();
    } catch (_) {
      return List.from(_defaultUsers);
    }
  }

  /// Memuat map password dari SharedPreferences
  Future<Map<String, String>> _getStoredPasswords() async {
    final prefs = await SharedPreferences.getInstance();
    final String? passwordsJson = prefs.getString(_userPasswordsKey);
    if (passwordsJson == null || passwordsJson.isEmpty) {
      return Map.from(_defaultPasswords);
    }
    try {
      final Map<String, dynamic> decoded = jsonDecode(passwordsJson);
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return Map.from(_defaultPasswords);
    }
  }

  /// Menyimpan daftar pengguna dan password ke SharedPreferences
  Future<void> _saveUsersAndPasswords(
      List<UserModel> users, Map<String, String> passwords) async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = jsonEncode(users.map((u) => u.toJson()).toList());
    final passwordsJson = jsonEncode(passwords);
    await prefs.setString(_registeredUsersKey, usersJson);
    await prefs.setString(_userPasswordsKey, passwordsJson);
  }

  Future<UserModel> loginWithEmail(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final cleanEmail = email.trim().toLowerCase();

    final users = await _getStoredUsers();
    final passwords = await _getStoredPasswords();

    // Validasi email terdaftar
    final userIndex =
        users.indexWhere((u) => u.email.toLowerCase() == cleanEmail);
    if (userIndex == -1) {
      throw Exception(
          'Email belum terdaftar! Silakan daftar akun terlebih dahulu.');
    }

    // Validasi password
    final correctPassword = passwords[cleanEmail];
    if (correctPassword != password) {
      throw Exception('Kata sandi yang Anda masukkan salah!');
    }

    // Simpan sesi login aktif
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_id', users[userIndex].userId);
    await prefs.setString('user_email', users[userIndex].email);
    await prefs.setString('user_name', users[userIndex].name);

    return users[userIndex];
  }

  Future<UserModel> register(
      String name, String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final cleanEmail = email.trim().toLowerCase();

    final users = await _getStoredUsers();
    final passwords = await _getStoredPasswords();

    // Cek apakah email sudah terdaftar sebelumnya
    if (users.any((u) => u.email.toLowerCase() == cleanEmail)) {
      throw Exception(
          'Email sudah terdaftar! Silakan gunakan email lain atau login.');
    }

    final newUser = UserModel(
      userId: 'u_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: cleanEmail,
      createdAt: DateTime.now(),
    );

    users.add(newUser);
    passwords[cleanEmail] = password;

    // Simpan akun baru ke penyimpanan permanen HP
    await _saveUsersAndPasswords(users, passwords);

    // Simpan sesi login aktif
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_id', newUser.userId);
    await prefs.setString('user_email', newUser.email);
    await prefs.setString('user_name', newUser.name);

    return newUser;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    // Hanya menghapus status login aktif, bukan menghapus akun terdaftar
    await prefs.remove('is_logged_in');
    await prefs.remove('user_id');
    await prefs.remove('user_email');
    await prefs.remove('user_name');
  }
}