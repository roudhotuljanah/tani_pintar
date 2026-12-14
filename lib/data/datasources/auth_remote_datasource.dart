import '../models/user_model.dart';
import 'pocketbase_client.dart';

class AuthResult {
  final UserModel user;
  final String token;
  const AuthResult(this.user, this.token);
}

/// Login, daftar, dan profil lewat koleksi `users` di PocketBase.
class AuthRemoteDataSource {
  AuthRemoteDataSource([PocketBaseClient? api])
      : _api = api ?? PocketBaseClient.instance;

  final PocketBaseClient _api;

  static const String _collection = 'users';

  UserModel userFromRecord(Map<String, dynamic> r) {
    final email = (r['email'] ?? '').toString();
    final name = (r['name'] ?? '').toString().trim();
    return UserModel(
      userId: (r['id'] ?? '').toString(),
      name: name.isEmpty ? email.split('@').first : name,
      email: email,
      role: 'user',
      createdAt: DateTime.tryParse('${r['created']}') ?? DateTime.now(),
    );
  }

  Future<AuthResult> login(String email, String password) async {
    try {
      final res =
          await _api.authWithPassword(_collection, email.trim(), password);
      return AuthResult(
        userFromRecord(Map<String, dynamic>.from(res['record'] as Map)),
        res['token'] as String,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 400) {
        throw const ApiException(
          'Email atau kata sandi salah.',
          statusCode: 400,
        );
      }
      rethrow;
    }
  }

  Future<AuthResult> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      await _api.create(_collection, {
        'email': email.trim(),
        'name': name.trim(),
        'password': password,
        'passwordConfirm': password,
        'emailVisibility': true,
      });
    } on ApiException catch (e) {
      if (e.statusCode == 400) {
        final msg = e.message.toLowerCase();
        if (msg.contains('unique') ||
            msg.contains('already') ||
            msg.contains('sudah')) {
          throw const ApiException(
            'Email sudah terdaftar. Silakan masuk.',
            statusCode: 400,
          );
        }
      }
      rethrow;
    }
    return login(email, password);
  }

  /// Memperpanjang sesi dari token yang tersimpan.
  Future<AuthResult> refresh() async {
    final res = await _api.authRefresh(_collection);
    return AuthResult(
      userFromRecord(Map<String, dynamic>.from(res['record'] as Map)),
      res['token'] as String,
    );
  }

  Future<UserModel> updateName(String userId, String name) async {
    final rec = await _api.update(_collection, userId, {'name': name.trim()});
    return userFromRecord(rec);
  }

  /// Setelah sandi diganti, token lama tidak berlaku. Panggil login ulang.
  Future<void> changePassword(
    String userId,
    String oldPassword,
    String newPassword,
  ) async {
    try {
      await _api.update(_collection, userId, {
        'oldPassword': oldPassword,
        'password': newPassword,
        'passwordConfirm': newPassword,
      });
    } on ApiException catch (e) {
      if (e.statusCode == 400) {
        throw const ApiException(
          'Kata sandi lama salah atau kata sandi baru tidak valid.',
          statusCode: 400,
        );
      }
      rethrow;
    }
  }

  Future<void> requestPasswordReset(String email) async {
    await _api.send(
      'POST',
      '/api/collections/$_collection/request-password-reset',
      body: {'email': email.trim()},
    );
  }
}
