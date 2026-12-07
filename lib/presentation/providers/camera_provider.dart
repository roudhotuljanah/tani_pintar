import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraProvider extends ChangeNotifier {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      _controller = CameraController(
        _cameras.first, ResolutionPreset.medium, enableAudio: false,
      );
      await _controller!.initialize();
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  Future<File?> captureImage() async {
    if (_controller == null || !_controller!.value.isInitialized) return null;
    try {
      final XFile xFile = await _controller!.takePicture();
      return File(xFile.path);
    } catch (e) {
      debugPrint('Capture error: $e');
      return null;
    }
  }

  Future<void> switchCamera() async {
    if (_cameras.length < 2) return;
    final currentIndex = _cameras.indexOf(_controller!.description);
    final newIndex = (currentIndex + 1) % _cameras.length;
    await _controller?.dispose();
    _controller = CameraController(_cameras[newIndex], ResolutionPreset.medium);
    await _controller!.initialize();
    notifyListeners();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}