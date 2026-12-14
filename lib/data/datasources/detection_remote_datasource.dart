import 'dart:io';
import '../models/detection_model.dart';
import 'pocketbase_client.dart';

/// CRUD riwayat deteksi di koleksi `detections`.
class DetectionRemoteDataSource {
  DetectionRemoteDataSource([PocketBaseClient? api])
      : _api = api ?? PocketBaseClient.instance;

  final PocketBaseClient _api;

  static const String _collection = 'detections';

  Map<String, String> _fields(DetectionModel d) => {
        'user': d.userId,
        'localId': d.detectionId,
        'plantName': d.plantName,
        'diseaseName': d.diseaseName,
        'diseaseId': d.diseaseId,
        'confidence': d.confidence.toString(),
        'isHealthy': d.isHealthy ? 'true' : 'false',
        'rawLabel': d.rawLabel,
        'notes': d.notes ?? '',
        'scannedAt': d.scannedAt.toUtc().toIso8601String(),
      };

  DetectionModel fromRecord(Map<String, dynamic> r) {
    final image = (r['image'] ?? '').toString();
    final id = (r['id'] ?? '').toString();
    final localId = (r['localId'] ?? '').toString();
    return DetectionModel(
      detectionId: localId.isNotEmpty ? localId : 'srv_$id',
      serverId: id,
      userId: (r['user'] ?? '').toString(),
      diseaseId: (r['diseaseId'] ?? '').toString(),
      diseaseName: (r['diseaseName'] ?? '').toString(),
      plantName: (r['plantName'] ?? '').toString(),
      confidence: (r['confidence'] as num?)?.toDouble() ?? 0,
      imagePath: '',
      imageUrl: image.isEmpty ? '' : _api.fileUrl(_collection, id, image),
      scannedAt: DateTime.tryParse('${r['scannedAt']}')?.toLocal() ??
          DateTime.now(),
      isHealthy: r['isHealthy'] == true,
      rawLabel: (r['rawLabel'] ?? '').toString(),
      notes: (r['notes'] ?? '').toString().isEmpty
          ? null
          : r['notes'].toString(),
      synced: true,
    );
  }

  /// Cari data yang sudah ada berdasarkan id lokal (mencegah duplikat saat mengirim ulang).
  Future<DetectionModel?> findByLocalId(String userId, String localId) async {
    final res = await _api.listPage(
      _collection,
      perPage: 1,
      filter:
          'user = ${PocketBaseClient.q(userId)} && localId = ${PocketBaseClient.q(localId)}',
    );
    final items = res['items'] as List? ?? const [];
    if (items.isEmpty) return null;
    return fromRecord(Map<String, dynamic>.from(items.first as Map));
  }

  /// Create. Foto ikut diunggah bila file lokalnya masih ada.
  Future<DetectionModel> create(DetectionModel d) async {
    final fields = _fields(d);
    Map<String, dynamic> rec;

    final file = d.imagePath.isEmpty ? null : File(d.imagePath);
    if (file != null && await file.exists()) {
      final name = file.path.split(RegExp(r'[\\/]')).last;
      rec = await _api.createWithFile(
        _collection,
        fields,
        UploadFile(
          field: 'image',
          filename: name,
          bytes: await file.readAsBytes(),
          contentType: PocketBaseClient.contentTypeFor(name),
        ),
      );
    } else {
      rec = await _api.create(_collection, fields);
    }
    return fromRecord(rec);
  }

  /// Read. Semua riwayat milik pengguna, terbaru dulu.
  Future<List<DetectionModel>> fetchAll(String userId) async {
    final rows = await _api.listAll(
      _collection,
      filter: 'user = ${PocketBaseClient.q(userId)}',
      sort: '-scannedAt',
    );
    return rows.map(fromRecord).toList();
  }

  /// Update catatan.
  Future<void> updateNotes(String serverId, String notes) async {
    await _api.update(_collection, serverId, {'notes': notes});
  }

  /// Delete. Data yang sudah tidak ada dianggap berhasil.
  Future<void> delete(String serverId) async {
    try {
      await _api.delete(_collection, serverId);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return;
      rethrow;
    }
  }
}
