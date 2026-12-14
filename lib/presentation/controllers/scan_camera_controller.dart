import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Pengganti CameraProvider.
/// Dinamai ScanCameraController supaya tidak bentrok dengan
/// CameraController milik package `camera`.
class ScanCameraController extends GetxController {
  final controller = Rxn<CameraController>();
  final isInitialized = false.obs;
  final flashOn = false.obs;
  final error = RxnString();

  List<CameraDescription> _cameras = [];
  int _epoch = 0; // naik setiap release(); menandai permintaan lama sudah usang

  Future<void> initialize() async {
    if (isInitialized.value) return;
    error.value = null;
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        error.value = 'Kamera tidak ditemukan di perangkat ini.';
        return;
      }
      await _open(_cameras.first, _epoch);
    } catch (e) {
      debugPrint('Camera error: $e');
      error.value = 'Kamera tidak bisa dibuka. Periksa izin kamera aplikasi.';
    }
  }

  Future<void> _open(CameraDescription description, int epoch) async {
    final old = controller.value;
    controller.value = null;
    isInitialized.value = false;
    flashOn.value = false;
    await old?.dispose();

    final cam = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
    );
    await cam.initialize();
    if (epoch != _epoch) {
      await cam.dispose();
      return;
    }
    try {
      await cam.setFlashMode(FlashMode.off);
    } catch (_) {}
    controller.value = cam;
    isInitialized.value = true;
  }

  Future<File?> captureImage() async {
    final c = controller.value;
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
    final c = controller.value;
    if (c == null || !c.value.isInitialized) return;
    try {
      final next = !flashOn.value;
      await c.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      flashOn.value = next;
    } catch (e) {
      debugPrint('Flash error: $e');
    }
  }

  Future<void> switchCamera() async {
    final c = controller.value;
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
    final c = controller.value;
    controller.value = null;
    isInitialized.value = false;
    flashOn.value = false;
    c?.dispose();
  }

  @override
  void onClose() {
    controller.value?.dispose();
    super.onClose();
  }
}
