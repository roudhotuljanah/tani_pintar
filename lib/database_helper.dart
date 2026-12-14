import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Penyimpanan lokal (SQLite). Berfungsi sebagai cache dari server PocketBase
/// sehingga riwayat tetap bisa dibuka saat tidak ada koneksi.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  static const int _dbVersion = 4;

  // Tabel users lama (akun lokal) dipertahankan agar database lama tetap terbaca.
  // Akun sekarang dikelola server PocketBase.
  static const String _usersTableSql = '''
    CREATE TABLE IF NOT EXISTS users (
      userId TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'user',
      createdAt TEXT NOT NULL
    )
  ''';

  static const String _scanResultsTableSql = '''
    CREATE TABLE IF NOT EXISTS scan_results (
      detectionId TEXT PRIMARY KEY,
      serverId TEXT,
      userId TEXT NOT NULL,
      diseaseId TEXT,
      diseaseName TEXT NOT NULL,
      plantName TEXT,
      confidence REAL,
      imagePath TEXT,
      imageUrl TEXT,
      scannedAt TEXT NOT NULL,
      isHealthy INTEGER NOT NULL DEFAULT 0,
      rawLabel TEXT,
      notes TEXT,
      synced INTEGER NOT NULL DEFAULT 0,
      deleted INTEGER NOT NULL DEFAULT 0
    )
  ''';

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
      version: _dbVersion,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('DROP TABLE IF EXISTS users');
          await db.execute(_usersTableSql);
        }
        if (oldVersion < 3) {
          // tabel dibuat langsung dengan struktur terbaru
          await db.execute(_scanResultsTableSql);
        } else if (oldVersion < 4) {
          await db.execute('ALTER TABLE scan_results ADD COLUMN serverId TEXT');
          await db.execute('ALTER TABLE scan_results ADD COLUMN imageUrl TEXT');
          await db.execute(
              'ALTER TABLE scan_results ADD COLUMN deleted INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute(_usersTableSql);
    await db.execute(_scanResultsTableSql);
  }

  // ==================== RIWAYAT SCAN (cache) ====================

  Future<void> insertScanResult(Map<String, dynamic> data) async {
    final Database db = await instance.database;
    await db.insert(
      'scan_results',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Riwayat yang ditampilkan (tidak termasuk yang sedang menunggu dihapus di server).
  Future<List<Map<String, Object?>>> getScanResultsByUser(
    String userId,
  ) async {
    final Database db = await instance.database;
    return await db.query(
      'scan_results',
      where: 'userId = ? AND deleted = 0',
      whereArgs: [userId],
      orderBy: 'scannedAt DESC',
    );
  }

  /// Data yang belum sama dengan server (baru dibuat atau catatan diubah).
  Future<List<Map<String, Object?>>> getUnsyncedScanResults(
    String userId,
  ) async {
    final Database db = await instance.database;
    return await db.query(
      'scan_results',
      where: 'userId = ? AND deleted = 0 AND synced = 0',
      whereArgs: [userId],
    );
  }

  /// Data yang sudah dihapus pengguna tetapi belum dihapus di server.
  Future<List<Map<String, Object?>>> getPendingDeletes(String userId) async {
    final Database db = await instance.database;
    return await db.query(
      'scan_results',
      where: 'userId = ? AND deleted = 1',
      whereArgs: [userId],
    );
  }

  Future<Map<String, Object?>?> getScanResultById(String detectionId) async {
    final Database db = await instance.database;
    final rows = await db.query(
      'scan_results',
      where: 'detectionId = ?',
      whereArgs: [detectionId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>?> getScanResultByServerId(
    String serverId,
  ) async {
    final Database db = await instance.database;
    final rows = await db.query(
      'scan_results',
      where: 'serverId = ?',
      whereArgs: [serverId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> updateScanResult(
    String detectionId,
    Map<String, dynamic> values,
  ) async {
    final Database db = await instance.database;
    await db.update(
      'scan_results',
      values,
      where: 'detectionId = ?',
      whereArgs: [detectionId],
    );
  }

  /// Tandai terhapus (dihapus sungguhan setelah server ikut menghapus).
  Future<void> markScanResultDeleted(String detectionId) async {
    await updateScanResult(detectionId, {'deleted': 1});
  }

  Future<void> deleteScanResult(String detectionId) async {
    final Database db = await instance.database;
    await db.delete(
      'scan_results',
      where: 'detectionId = ?',
      whereArgs: [detectionId],
    );
  }

  Future<void> clearScanResultsForUser(String userId) async {
    final Database db = await instance.database;
    await db.delete(
      'scan_results',
      where: 'userId = ?',
      whereArgs: [userId],
    );
  }
}
