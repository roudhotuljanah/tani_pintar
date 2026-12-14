import '../datasources/detection_remote_datasource.dart';
import '../datasources/pocketbase_client.dart';
import '../models/detection_model.dart';

/// Penyimpanan lokal yang dipakai proses sinkronisasi
/// (diimplementasikan oleh SQLite di aplikasi).
abstract class DetectionLocalStore {
  /// Data yang sudah dihapus pengguna tetapi belum dihapus di server.
  Future<List<Map<String, Object?>>> pendingDeletes(String userId);

  /// Data yang belum sama dengan server.
  Future<List<Map<String, Object?>>> unsynced(String userId);

  /// Data yang tampil di riwayat (tidak termasuk yang menunggu dihapus).
  Future<List<Map<String, Object?>>> visible(String userId);

  Future<Map<String, Object?>?> byServerId(String serverId);
  Future<Map<String, Object?>?> byId(String detectionId);
  Future<void> insert(Map<String, dynamic> data);
  Future<void> update(String detectionId, Map<String, dynamic> values);
  Future<void> delete(String detectionId);
}

/// Menyamakan data lokal (cache) dengan server PocketBase.
/// Urutan: hapus yang tertunda -> kirim yang belum terkirim -> ambil data terbaru.
class DetectionSyncService {
  DetectionSyncService({
    required DetectionLocalStore store,
    required DetectionRemoteDataSource remote,
  })  : _store = store,
        _remote = remote;

  final DetectionLocalStore _store;
  final DetectionRemoteDataSource _remote;

  /// Lempar [ApiException] bila server tidak terjangkau / menolak.
  /// Panggil hanya setelah sesi pengguna terbukti valid.
  Future<void> run(String userId) async {
    await _pushPendingDeletes(userId);
    await _pushUnsynced(userId);
    await _pull(userId);
  }

  Future<void> _pushPendingDeletes(String uid) async {
    for (final r in await _store.pendingDeletes(uid)) {
      final id = '${r['detectionId']}';
      final serverId = r['serverId'] == null ? '' : '${r['serverId']}';
      if (serverId.isNotEmpty) {
        await _remote.delete(serverId);
      }
      await _store.delete(id);
    }
  }

  Future<void> _pushUnsynced(String uid) async {
    for (final r in await _store.unsynced(uid)) {
      final d = DetectionModel.fromMap(Map<String, dynamic>.from(r));

      if (d.serverId == null) {
        // Bisa jadi sudah sampai di server tetapi balasannya hilang: cek dulu
        // agar tidak terjadi duplikat.
        final existing = await _remote.findByLocalId(uid, d.detectionId);
        if (existing != null) {
          if ((existing.notes ?? '') != (d.notes ?? '')) {
            await _remote.updateNotes(existing.serverId!, d.notes ?? '');
          }
          await _store.update(d.detectionId, {
            'serverId': existing.serverId,
            'imageUrl': existing.imageUrl,
            'synced': 1,
          });
        } else {
          final created = await _remote.create(d);
          await _store.update(d.detectionId, {
            'serverId': created.serverId,
            'imageUrl': created.imageUrl,
            'synced': 1,
          });
        }
      } else {
        try {
          await _remote.updateNotes(d.serverId!, d.notes ?? '');
          await _store.update(d.detectionId, {'synced': 1});
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
          // sudah dihapus di perangkat lain: kirim ulang sebagai data baru
          final created = await _remote.create(d);
          await _store.update(d.detectionId, {
            'serverId': created.serverId,
            'imageUrl': created.imageUrl,
            'synced': 1,
          });
        }
      }
    }
  }

  Future<void> _pull(String uid) async {
    final server = await _remote.fetchAll(uid);
    final serverIds = <String>{};

    for (final s in server) {
      final sid = s.serverId;
      if (sid == null) continue;
      serverIds.add(sid);

      final local = await _store.byServerId(sid);
      if (local == null) {
        // data dari perangkat lain / pemasangan baru
        final sameId = await _store.byId(s.detectionId);
        if (sameId != null) {
          await _store
              .update(s.detectionId, {'serverId': sid, 'imageUrl': s.imageUrl});
        } else {
          await _store.insert(s.toMap());
        }
        continue;
      }

      // jangan timpa perubahan lokal yang belum terkirim / yang sedang dihapus
      if (local['deleted'] == 1 || local['synced'] != 1) continue;
      await _store.update('${local['detectionId']}', {
        'diseaseId': s.diseaseId,
        'diseaseName': s.diseaseName,
        'plantName': s.plantName,
        'confidence': s.confidence,
        'imageUrl': s.imageUrl,
        'isHealthy': s.isHealthy ? 1 : 0,
        'notes': s.notes,
      });
    }

    // sudah pernah terkirim tetapi hilang dari server = dihapus di perangkat lain
    for (final r in await _store.visible(uid)) {
      final sid = r['serverId'] == null ? '' : '${r['serverId']}';
      if (sid.isNotEmpty && r['synced'] == 1 && !serverIds.contains(sid)) {
        await _store.delete('${r['detectionId']}');
      }
    }
  }
}
