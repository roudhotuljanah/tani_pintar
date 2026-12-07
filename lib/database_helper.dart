
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  // Singleton instance
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  // ==================== DATABASE ====================

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDB('tani_pintar.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final String dbPath = await getDatabasesPath();
    final String path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  // ==================== MEMBUAT TABEL ====================

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        location TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE scans (
        id TEXT PRIMARY KEY,
        userEmail TEXT NOT NULL,
        title TEXT NOT NULL,
        crop TEXT NOT NULL,
        date TEXT NOT NULL,
        status TEXT NOT NULL,
        isHealthy INTEGER NOT NULL,
        imagePath TEXT,
        imageUrl TEXT
      )
    ''');
  }

  // ==================== OPERASI USER ====================

  // Registrasi user
  Future<void> registerUser(Map<String, dynamic> user) async {
    final Database db = await instance.database;

    await db.insert(
      'users',
      user,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Login user
  Future<Map<String, Object?>?> loginUser(
    String email,
    String password,
  ) async {
    final Database db = await instance.database;

    final List<Map<String, Object?>> result = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email.toLowerCase(), password],
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  // Update data user
  Future<void> updateUser(
    String email,
    Map<String, dynamic> updatedData,
  ) async {
    final Database db = await instance.database;

    await db.update(
      'users',
      updatedData,
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  // ==================== OPERASI SCAN ====================

  // Menambahkan data scan
  Future<void> insertScan(Map<String, dynamic> scan) async {
    final Database db = await instance.database;

    await db.insert(
      'scans',
      scan,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Mengambil seluruh data scan berdasarkan email user
  Future<List<Map<String, Object?>>> getScansByUser(
    String email,
  ) async {
    final Database db = await instance.database;

    return await db.query(
      'scans',
      where: 'userEmail = ?',
      whereArgs: [email],
      orderBy: 'date DESC',
    );
  }
}
