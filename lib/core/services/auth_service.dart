import '../../data/models/user_model.dart';

class AuthService {
  UserModel? _currentUser;

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<UserModel> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (email.isEmpty || password.isEmpty) {
      throw Exception('Email dan password wajib diisi');
    }
    if (password.length < 6) {
      throw Exception('Password minimal 6 karakter');
    }
    _currentUser = UserModel(
      userId: 'u001',
      name: email.split('@').first,
      email: email,
      role: 'petani',
      createdAt: DateTime.now(),
    );
    return _currentUser!;
  }

  Future<UserModel> register(String name, String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      throw Exception('Semua field wajib diisi');
    }
    if (!email.contains('@')) {
      throw Exception('Format email tidak valid');
    }
    if (password.length < 6) {
      throw Exception('Password minimal 6 karakter');
    }
    _currentUser = UserModel(
      userId: 'u${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      role: 'petani',
      createdAt: DateTime.now(),
    );
    return _currentUser!;
  }

  Future<void> logout() async {
    _currentUser = null;
  }
}