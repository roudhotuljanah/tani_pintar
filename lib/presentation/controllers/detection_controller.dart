import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/services/ml_service.dart';
import '../../core/utils/label_mapper.dart';
import '../../data/datasources/detection_remote_datasource.dart';
import '../../data/datasources/feedback_remote_datasource.dart';
import '../../data/datasources/pocketbase_client.dart';
import '../../data/models/detection_model.dart';
import '../../data/repositories/detection_sync_service.dart';
import '../../data/repositories/sqlite_detection_store.dart';
import '../../database_helper.dart';
import 'auth_controller.dart';

/// Batas keyakinan model. Di bawah angka ini foto ditolak.
const double kMinConfidence = 0.75;

/// Tampilkan label & persen model di pesan penolakan (untuk uji coba).
const bool kShowDebugInfo = true;

/// Riwayat deteksi (pengganti DetectionProvider): simpan ke SQLite lebih dulu,
/// lalu sinkronkan ke server PocketBase (REST API).
class DetectionController extends GetxController {
  DetectionController({
    MLService? mlService,
    DetectionRemoteDataSource? remote,
    FeedbackRemoteDataSource? feedback,
  })  : _mlService = mlService ?? MLService(),
        _feedback = feedback ?? FeedbackRemoteDataSource(),
        _sync = DetectionSyncService(
          store: SqliteDetectionStore(),
          remote: remote ?? DetectionRemoteDataSource(),
        );

  final MLService _mlService;
  final DetectionSyncService _sync;
  final FeedbackRemoteDataSource _feedback;
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Pengganti ProxyProvider + attachAuth(): cukup ambil AuthController.
  AuthController get _auth => Get.find<AuthController>();

  String? _userId;

  // ---- state reaktif ----
  final history = <DetectionModel>[].obs;
  final isProcessing = false.obs;
  final errorMessage = RxnString();
  final lastDetection = Rxn<DetectionModel>();

  final isSyncing = false.obs;
  final syncError = RxnString();
  final lastSyncAt = Rxn<DateTime>();
  bool _resync = false;

  bool get isLoading => isProcessing.value;
  DetectionModel? get latest => history.isEmpty ? null : history.first;

  /// Jumlah data yang belum terkirim / belum sama dengan server.
  int get pendingCount => history.where((d) => !d.synced).length;

  DetectionModel? byId(String detectionId) {
    for (final d in history) {
      if (d.detectionId == detectionId) return d;
    }
    return null;
  }

  // ============================================================ memuat

  Future<void> loadHistory(String userId) async {
    if (_userId != userId) {
      history.clear();
    }
    _userId = userId;
    await _reloadLocal(userId);
    unawaited(syncNow());
  }

  Future<void> _reloadLocal(String userId) async {
    try {
      final rows = await _db.getScanResultsByUser(userId);
      history.assignAll(rows
          .map((r) => DetectionModel.fromMap(Map<String, dynamic>.from(r))));
    } catch (e) {
      debugPrint('Load history error: $e');
    }
  }

  /// Hanya membersihkan memori (saat keluar akun). Data lokal tetap ada.
  void clear() {
    history.clear();
    lastDetection.value = null;
    errorMessage.value = null;
    syncError.value = null;
    _userId = null;
  }

  // ======================================================= sinkronisasi

  Future<void> syncNow() async {
    final uid = _userId;
    if (uid == null) return;
    if (isSyncing.value) {
      _resync = true;
      return;
    }

    isSyncing.value = true;
    syncError.value = null;

    try {
      final valid = await _auth.verifySession();
      if (!valid) {
        syncError.value = 'Sesi berakhir. Masuk lagi untuk menyinkronkan data.';
      } else {
        await _sync.run(uid);
        lastSyncAt.value = DateTime.now();
      }
    } on ApiException catch (e) {
      syncError.value = e.message;
    } catch (e) {
      debugPrint('Sync error: $e');
      syncError.value = 'Sinkronisasi gagal. Coba lagi.';
    }

    isSyncing.value = false;
    await _reloadLocal(uid);

    if (_resync) {
      _resync = false;
      unawaited(syncNow());
    }
  }

  // ===================================================== ubah / hapus

  /// UPDATE catatan pada riwayat.
  Future<void> updateNotes(String detectionId, String notes) async {
    final current = byId(detectionId);
    if (current == null) return;
    final clean = notes.trim();

    await _db.updateScanResult(detectionId, {'notes': clean, 'synced': 0});
    final index = history.indexWhere((d) => d.detectionId == detectionId);
    if (index >= 0) {
      history[index] = current.copyWith(notes: clean, synced: false);
    }
    unawaited(syncNow());
  }

  /// DELETE riwayat (di perangkat dan di server).
  Future<void> deleteDetection(String detectionId) async {
    final current = byId(detectionId);
    try {
      if (current != null && current.serverId != null) {
        await _db.markScanResultDeleted(detectionId);
      } else {
        await _db.deleteScanResult(detectionId);
      }
      history.removeWhere((d) => d.detectionId == detectionId);
      unawaited(syncNow());
    } catch (e) {
      debugPrint('Delete detection error: $e');
    }
  }

  // ======================================================== umpan balik

  /// CREATE umpan balik. Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> sendFeedback(
    String detectionId, {
    required bool isCorrect,
    String comment = '',
  }) async {
    final uid = _userId;
    if (uid == null) return 'Kamu belum masuk.';

    var d = byId(detectionId);
    if (d == null) return 'Data hasil scan tidak ditemukan.';

    if (d.serverId == null) {
      await syncNow();
      d = byId(detectionId);
    }
    final serverId = d?.serverId;
    if (serverId == null) {
      return 'Hasil ini belum tersimpan di server. Coba lagi saat tersambung ke internet.';
    }

    try {
      await _feedback.submit(
        userId: uid,
        detectionServerId: serverId,
        isCorrect: isCorrect,
        comment: comment,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Feedback error: $e');
      return 'Gagal mengirim umpan balik.';
    }
  }

  // ============================================================ deteksi

  bool _fail(String message) {
    errorMessage.value = message;
    isProcessing.value = false;
    return false;
  }

  /// CREATE: menganalisis foto. true = berhasil (hasil ada di [lastDetection]).
  Future<bool> detectDisease(
    File imageFile,
    String userId, {
    String selectedCrop = '',
  }) async {
    isProcessing.value = true;
    errorMessage.value = null;
    lastDetection.value = null;
    _userId ??= userId;

    try {
      if (!_mlService.isLoaded) {
        try {
          await _mlService.loadModel();
        } catch (e) {
          debugPrint('Model load error: $e');
          return _fail(
              'Model AI belum bisa dimuat. Pastikan file model sudah ada di folder assets.');
        }
      }

      final result = await _mlService.classifyImage(imageFile);
      if (result == null) {
        return _fail(
            'Gagal menganalisis gambar. Pastikan gambar jelas dan merupakan daun tanaman padi atau cabai.');
      }

      final String rawLabel = (result['label'] ?? '').toString();
      final double confidence = (result['confidence'] as num?)?.toDouble() ?? 0;
      if (confidence.isNaN) {
        return _fail(
            'Model menghasilkan nilai yang tidak valid. File model kemungkinan rusak.');
      }

      final info = LabelMapper.resolve(rawLabel);
      final debug = kShowDebugInfo
          ? '\n\n(Debug: $rawLabel ${(confidence * 100).toStringAsFixed(0)}%)'
          : '';

      if (info.isNonLeaf || confidence < kMinConfidence) {
        return _fail(
            'Objek yang kamu scan bukan daun padi atau cabai yang valid! Silakan ambil foto ulang daun tanaman.$debug');
      }

      if (selectedCrop.isNotEmpty &&
          info.plant.isNotEmpty &&
          info.plant != selectedCrop) {
        return _fail(
            'Kamu memilih $selectedCrop, tetapi foto ini terdeteksi sebagai daun ${info.plant}. Ganti pilihan tanaman atau ambil foto ulang.$debug');
      }

      final plant = info.plant.isNotEmpty ? info.plant : selectedCrop;
      final savedPath = await _persistImage(imageFile);

      final detection = DetectionModel(
        detectionId: 'scan_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        diseaseId: info.catalogId ?? '',
        diseaseName: info.name,
        plantName: plant,
        confidence: confidence,
        imagePath: savedPath,
        scannedAt: DateTime.now(),
        isHealthy: info.isHealthy,
        rawLabel: rawLabel,
      );

      try {
        await _db.insertScanResult(detection.toMap());
      } catch (e) {
        debugPrint('Save detection error: $e');
      }

      history.insert(0, detection);
      lastDetection.value = detection;
      isProcessing.value = false;

      unawaited(syncNow());
      return true;
    } catch (e) {
      debugPrint('detectDisease error: $e');
      return _fail('Gagal memproses gambar. Pastikan gambar daun terlihat jelas.');
    }
  }

  Future<String> _persistImage(File source) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/scans');
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
      final dest =
          '${folder.path}/scan_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await source.copy(dest);
      return dest;
    } catch (e) {
      debugPrint('Persist image error: $e');
      return source.path;
    }
  }
}
