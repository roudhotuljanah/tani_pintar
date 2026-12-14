import '../../database_helper.dart';
import 'detection_sync_service.dart';

/// Menghubungkan proses sinkronisasi ke tabel SQLite `scan_results`.
class SqliteDetectionStore implements DetectionLocalStore {
  SqliteDetectionStore([DatabaseHelper? db])
      : _db = db ?? DatabaseHelper.instance;

  final DatabaseHelper _db;

  @override
  Future<List<Map<String, Object?>>> pendingDeletes(String userId) =>
      _db.getPendingDeletes(userId);

  @override
  Future<List<Map<String, Object?>>> unsynced(String userId) =>
      _db.getUnsyncedScanResults(userId);

  @override
  Future<List<Map<String, Object?>>> visible(String userId) =>
      _db.getScanResultsByUser(userId);

  @override
  Future<Map<String, Object?>?> byServerId(String serverId) =>
      _db.getScanResultByServerId(serverId);

  @override
  Future<Map<String, Object?>?> byId(String detectionId) =>
      _db.getScanResultById(detectionId);

  @override
  Future<void> insert(Map<String, dynamic> data) => _db.insertScanResult(data);

  @override
  Future<void> update(String detectionId, Map<String, dynamic> values) =>
      _db.updateScanResult(detectionId, values);

  @override
  Future<void> delete(String detectionId) => _db.deleteScanResult(detectionId);
}
