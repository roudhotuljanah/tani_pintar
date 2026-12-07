import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/services/ml_service.dart';
import '../../data/models/detection_model.dart';

class DetectionProvider extends ChangeNotifier {
  final MLService _mlService = MLService();

  final List<DetectionModel> _history = [];
  DetectionModel? _lastDetection;
  bool _isProcessing = false;
  String? _errorMessage;

  List<DetectionModel> get history => _history;
  DetectionModel? get lastDetection => _lastDetection;
  Map<String, dynamic>? get lastDisease => _lastDetection != null
      ? {
          'diseaseName': _lastDetection!.diseaseName,
          'confidence': _lastDetection!.confidence,
          'imagePath': _lastDetection!.imagePath,
        }
      : null;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;

  Future<void> loadHistory(String userId) async {
    notifyListeners();
  }

  Future<bool> detectDisease(File imageFile, String userId) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      try {
        await (_mlService as dynamic).loadModel();
      } catch (_) {}

      final result = await (_mlService as dynamic).classifyImage(imageFile);

      if (result == null || (result is List && result.isEmpty)) {
        _errorMessage = 'Gagal menganalisis gambar. Pastikan gambar jelas dan merupakan daun tanaman padi atau cabai.';
        _isProcessing = false;
        notifyListeners();
        return false;
      }

      String diseaseName = 'Tidak Diketahui';
      double confidence = 0.0;

      // Ambil nilai confidence asli tanpa memaksa default 0.85
      if (result is Map) {
        diseaseName = result['label'] ?? result['diseaseName'] ?? 'Tidak Diketahui';
        confidence = (result['confidence'] as num?)?.toDouble() ?? 0.0;
      } else if (result is List && result.isNotEmpty) {
        diseaseName = result[0]['label'] ?? 'Tidak Diketahui';
        confidence = (result[0]['confidence'] as num?)?.toDouble() ?? 0.0;
      }

      // =========================================================================
      // FILTER VALIDASI DAUN: MENCEGAT LAPTOP / BENDA LAIN
      // =========================================================================
      final String labelLower = diseaseName.toLowerCase();

      // Jika confidence di bawah 75% atau label terdeteksi bukan daun/background
      if (confidence < 0.75 ||
          labelLower.contains('unknown') ||
          labelLower.contains('tidak diketahui') ||
          labelLower.contains('not_leaf') ||
          labelLower.contains('bukan_daun') ||
          labelLower.contains('background')) {
        
        _errorMessage =
            'Objek yang kamu scan bukan daun padi atau cabai yang valid! Silakan ambil foto ulang daun tanaman.';
        _isProcessing = false;
        notifyListeners();
        return false; // Mengembalikan false agar memicu dialog kesalahan scan
      }
      // =========================================================================

      final detection = DetectionModel(
        detectionId: 'det_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        diseaseId: 'dis_${DateTime.now().millisecondsSinceEpoch}',
        imagePath: imageFile.path,
        diseaseName: diseaseName,
        confidence: confidence,
        scannedAt: DateTime.now(),
      );

      _lastDetection = detection;
      _history.insert(0, detection);
      _isProcessing = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memproses gambar. Pastikan gambar daun terlihat jelas.';
      _isProcessing = false;
      notifyListeners();
      return false;
    }
  }
}