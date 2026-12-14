import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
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
import 'auth_provider.dart';

/// Batas keyakinan model. Di bawah angka ini foto ditolak.
/// Sesuaikan setelah kamu menguji model baru (saran dari notebook).
const double kMinConfidence = 0.75;

/// Tampilkan label & persen model di pesan penolakan (untuk uji coba).
/// Ubah ke false bila aplikasi sudah siap dipakai.
const bool kShowDebugInfo = true;

/// Riwayat deteksi: disimpan lebih dulu di SQLite (cepat & bisa offline),
/// lalu disinkronkan ke server PocketBase.
class DetectionProvider extends ChangeNotifier {
  DetectionProvider({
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

  AuthProvider? _auth;
  String? _userId;
  final List<DetectionModel> _history = [];

  bool _isProcessing = false;
  String? _errorMessage;
  DetectionModel? _lastDetection;

  bool _isSyncing = false;
  bool _resync = false;
  String? _syncError;
  DateTime? _lastSyncAt;

  List<DetectionModel> get history => List.unmodifiable(_history);
  bool get isProcessing => _isProcessing;
  bool get isLoading => _isProcessing;
  String? get errorMessage => _errorMessage;
  DetectionModel? get lastDetection => _lastDetection;
  DetectionModel? get latest => _history.isEmpty ? null : _history.first;

  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;
  DateTime? get lastSyncAt => _lastSyncAt;

  /// Jumlah data yang belum terkirim / belum sama dengan server.
  int get pendingCount => _history.where((d) => !d.synced).length;

  DetectionModel? byId(String detectionId) {
    for (final d in _history) {
      if (d.detectionId == detectionId) return d;
    }
    return null;
  }

  /// Dipasang oleh ProxyProvider agar sinkronisasi bisa memeriksa sesi.
  void attachAuth(AuthProvider auth) {
    _auth = auth;
  }

  // ============================================================ memuat

  /// Tampilkan data lokal lebih dulu, lalu sinkronkan di latar belakang.
  Future<void> loadHistory(String userId) async {
    if (_userId != userId) {
      _history.clear();
    }
    _userId = userId;
    await _reloadLocal(userId);
    unawaited(syncNow());
  }

  Future<void> _reloadLocal(String userId) async {
    try {
      final rows = await _db.getScanResultsByUser(userId);
      _history
        ..clear()
        ..addAll(rows
            .map((r) => DetectionModel.fromMap(Map<String, dynamic>.from(r))));
    } catch (e) {
      debugPrint('Load history error: $e');
    }
    notifyListeners();
  }

  /// Hanya membersihkan memori (saat keluar akun). Data lokal tetap ada.
  void clear() {
    _history.clear();
    _lastDetection = null;
    _errorMessage = null;
    _syncError = null;
    _userId = null;
    notifyListeners();
  }

  // ======================================================= sinkronisasi

  /// Kirim perubahan lokal ke server, lalu ambil data terbaru dari server.
  Future<void> syncNow() async {
    final uid = _userId;
    if (uid == null) return;
    if (_isSyncing) {
      _resync = true; // ada perubahan baru saat sinkronisasi berjalan
      return;
    }

    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      // Token yang tidak valid membuat server mengembalikan daftar KOSONG
      // (bukan error), jadi sesi harus dipastikan dulu agar data lokal tidak terhapus.
      final valid = await (_auth?.verifySession() ?? Future.value(false));
      if (!valid) {
        _syncError = 'Sesi berakhir. Masuk lagi untuk menyinkronkan data.';
      } else {
        await _sync.run(uid);
        _lastSyncAt = DateTime.now();
      }
    } on ApiException catch (e) {
      _syncError = e.message;
    } catch (e) {
      debugPrint('Sync error: $e');
      _syncError = 'Sinkronisasi gagal. Coba lagi.';
    }

    _isSyncing = false;
    await _reloadLocal(uid);

    if (_resync) {
      _resync = false;
      unawaited(syncNow());
    }
  }

  // ===================================================== ubah / hapus

  /// Update catatan pada riwayat.
  Future<void> updateNotes(String detectionId, String notes) async {
    final current = byId(detectionId);
    if (current == null) return;
    final clean = notes.trim();

    await _db.updateScanResult(detectionId, {'notes': clean, 'synced': 0});
    final index = _history.indexWhere((d) => d.detectionId == detectionId);
    if (index >= 0) {
      _history[index] = current.copyWith(notes: clean, synced: false);
    }
    notifyListeners();
    unawaited(syncNow());
  }

  /// Hapus riwayat (di perangkat dan di server).
  Future<void> deleteDetection(String detectionId) async {
    final current = byId(detectionId);
    try {
      if (current != null && current.serverId != null) {
        await _db.markScanResultDeleted(detectionId);
      } else {
        await _db.deleteScanResult(detectionId);
      }
      _history.removeWhere((d) => d.detectionId == detectionId);
      notifyListeners();
      unawaited(syncNow());
    } catch (e) {
      debugPrint('Delete detection error: $e');
    }
  }

  // ======================================================== umpan balik

  /// Kirim umpan balik. Mengembalikan pesan error, atau null bila berhasil.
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
    _errorMessage = message;
    _isProcessing = false;
    notifyListeners();
    return false;
  }

  /// Menganalisis foto. true = berhasil (hasil ada di [lastDetection]).
  Future<bool> detectDisease(
    File imageFile,
    String userId, {
    String selectedCrop = '',
  }) async {
    _isProcessing = true;
    _errorMessage = null;
    _lastDetection = null;
    _userId ??= userId;
    notifyListeners();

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

      _history.insert(0, detection);
      _lastDetection = detection;
      _isProcessing = false;
      notifyListeners();

      unawaited(syncNow()); // kirim ke server di latar belakang
      return true;
    } catch (e) {
      debugPrint('detectDisease error: $e');
      return _fail('Gagal memproses gambar. Pastikan gambar daun terlihat jelas.');
    }
  }

  /// Salin foto ke penyimpanan aplikasi agar riwayat tidak hilang saat cache dibersihkan.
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
