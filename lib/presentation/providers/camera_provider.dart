import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraProvider extends ChangeNotifier {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;
  bool _flashOn = false;
  String? _error;
  int _epoch = 0; // naik setiap release(); menandai permintaan lama sudah usang

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  bool get flashOn => _flashOn;
  String? get error => _error;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _error = null;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        _error = 'Kamera tidak ditemukan di perangkat ini.';
        notifyListeners();
        return;
      }
      await _open(_cameras.first, _epoch);
    } catch (e) {
      debugPrint('Camera error: $e');
      _error = 'Kamera tidak bisa dibuka. Periksa izin kamera aplikasi.';
      notifyListeners();
    }
  }

  Future<void> _open(CameraDescription description, int epoch) async {
    final old = _controller;
    _controller = null;
    _isInitialized = false;
    _flashOn = false;
    notifyListeners();
    await old?.dispose();

    final controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
    );
    await controller.initialize();
    if (epoch != _epoch) {
      // layar scan sudah ditutup saat kamera masih menyala
      await controller.dispose();
      return;
    }
    try {
      await controller.setFlashMode(FlashMode.off);
    } catch (_) {}
    _controller = controller;
    _isInitialized = true;
    notifyListeners();
  }

  Future<File?> captureImage() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return null;
    try {
      final XFile xFile = await c.takePicture();
      return File(xFile.path);
    } catch (e) {
      debugPrint('Capture error: $e');
      return null;
    }
  }

  Future<void> toggleFlash() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    try {
      final next = !_flashOn;
      await c.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      _flashOn = next;
      notifyListeners();
    } catch (e) {
      debugPrint('Flash error: $e');
    }
  }

  Future<void> switchCamera() async {
    final c = _controller;
    if (_cameras.length < 2 || c == null) return;
    try {
      final currentIndex = _cameras.indexOf(c.description);
      final newIndex = (currentIndex + 1) % _cameras.length;
      await _open(_cameras[newIndex], _epoch);
    } catch (e) {
      debugPrint('Switch camera error: $e');
    }
  }

  /// Dipanggil saat layar scan ditutup agar kamera tidak menyala di latar.
  void release() {
    _epoch++;
    final c = _controller;
    _controller = null;
    _isInitialized = false;
    _flashOn = false;
    c?.dispose();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
