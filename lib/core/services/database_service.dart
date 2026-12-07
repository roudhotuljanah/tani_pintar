import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../constants/app_constants.dart';
import '../../data/models/detection_model.dart';

class DatabaseService {
  Database? _db;

  Future<void> init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    _db = await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE ${AppConstants.tableDetections} (
            detectionId TEXT PRIMARY KEY,
            userId TEXT,
            diseaseId TEXT,
            diseaseName TEXT,
            confidence REAL,
            imagePath TEXT,
            scannedAt TEXT,
            notes TEXT,
            synced INTEGER DEFAULT 0
          )
        ''');
      },
    );
  }

  Future<void> insertDetection(DetectionModel detection) async {
    await _db!.insert(
      AppConstants.tableDetections,
      detection.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DetectionModel>> getAllDetections() async {
    final maps = await _db!.query(
      AppConstants.tableDetections,
      orderBy: 'scannedAt DESC',
    );
    return maps.map((m) => DetectionModel.fromMap(m)).toList();
  }

  Future<List<DetectionModel>> getDetectionsByUser(String userId) async {
    final maps = await _db!.query(
      AppConstants.tableDetections,
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'scannedAt DESC',
    );
    return maps.map((m) => DetectionModel.fromMap(m)).toList();
  }

  Future<void> deleteDetection(String detectionId) async {
    await _db!.delete(
      AppConstants.tableDetections,
      where: 'detectionId = ?',
      whereArgs: [detectionId],
    );
  }

  Future<void> close() async {
    await _db?.close();
  }
}