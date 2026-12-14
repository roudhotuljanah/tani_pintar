import 'dart:io';
import 'dart:ui' show PathMetric;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/scan_camera_controller.dart';
import '../../controllers/detection_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/ui_kit.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  late final ScanCameraController _camera;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _camera = Get.find<ScanCameraController>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _camera.initialize());
  }

  @override
  void dispose() {
    // matikan kamera saat keluar dari layar scan
    _camera.release();
    super.dispose();
  }

  Future<void> _capture() async {
    final file = await _camera.captureImage();
    if (file == null) {
      if (mounted) showSnack(context, 'Gagal mengambil foto. Coba lagi.');
      return;
    }
    await _process(file);
  }

  Future<void> _pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (picked == null) return;
      await _process(File(picked.path));
    } catch (e) {
      if (mounted) showSnack(context, 'Tidak bisa membuka galeri.');
    }
  }

  Future<void> _process(File file) async {
    final user = Get.find<AuthController>().user;
    final detection = Get.find<DetectionController>();
    final crop = Get.find<PreferencesController>().scanCrop.value;

    final ok = await detection.detectDisease(
      file,
      user?.userId ?? 'guest',
      selectedCrop: crop,
    );
    if (!mounted) return;

    if (ok && detection.lastDetection.value != null) {
      Navigator.of(context)
          .pushNamed(AppRoutes.result, arguments: detection.lastDetection.value);
    } else {
      _showError(detection.errorMessage.value ?? 'Gagal menganalisis gambar.');
    }
  }

  void _showError(String message) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppColors.warning,
              size: 30,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Kamu Salah Scan',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(message, style: Tx.body.copyWith(fontSize: 15)),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Coba Lagi'),
            ),
          ),
        ],
      ),
    );
  }

  void _close() {
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final camera = _camera;
    final processing = Get.find<DetectionController>().isProcessing.value;
    final crop = Get.find<PreferencesController>().scanCrop.value;

    return Scaffold(
      backgroundColor: AppColors.cameraBg,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: _close,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const Expanded(
                        child: Text(
                          'Scan Tanaman',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: camera.flashOn.value
                            ? 'Matikan lampu kilat'
                            : 'Nyalakan lampu kilat',
                        onPressed: camera.isInitialized.value
                            ? () => camera.toggleFlash()
                            : null,
                        icon: Icon(
                          camera.flashOn.value
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Kenali dari sehelai daun',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ambil foto dekat, jelas, dan cukup cahaya.',
                  style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 13.5),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildPreview(camera),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(32, 32, 32, 56),
                            child: CustomPaint(painter: _DashedFramePainter()),
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _CropSelector(
                                value: crop,
                                onChanged: (v) =>
                                    Get.find<PreferencesController>()
                                        .setScanCrop(v),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Posisikan daun di dalam kotak',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Fokus pada satu daun yang menunjukkan gejala.',
                  style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _SideAction(
                      icon: Icons.photo_library_outlined,
                      label: 'Galeri',
                      onTap: processing ? null : _pickFromGallery,
                    ),
                    _ShutterButton(
                      onTap: (!camera.isInitialized.value || processing)
                          ? null
                          : _capture,
                    ),
                    _SideAction(
                      icon: Icons.flip_camera_android_outlined,
                      label: 'Balik',
                      onTap: (!camera.isInitialized.value || processing)
                          ? null
                          : () => camera.switchCamera(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Foto digunakan untuk membantu analisis tanaman.',
                  style: TextStyle(color: Color(0x99FFFFFF), fontSize: 11.5),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          if (processing)
            Positioned.fill(
              child: Container(
                color: const Color(0xB3000000),
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 16),
                      Text(
                        'Menganalisis daun...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPreview(ScanCameraController camera) {
    final controller = camera.controller.value;
    if (camera.error.value != null) {
      return Container(
        color: const Color(0xFF1B3526),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: Colors.white70,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              camera.error.value!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: _pickFromGallery,
              child: const Text(
                'Pilih dari galeri',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }
    if (!camera.isInitialized.value || controller == null) {
      return Container(
        color: const Color(0xFF1B3526),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Colors.white),
      );
    }
    final size = controller.value.previewSize;
    if (size == null) return CameraPreview(controller);
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: size.height,
        height: size.width,
        child: CameraPreview(controller),
      ),
    );
  }
}

class _CropSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _CropSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Pilih tanaman',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'Cabai', child: Text('Cabai')),
        PopupMenuItem(value: 'Padi', child: Text('Padi')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xB3102A1B),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.spa_outlined, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _SideAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _SideAction({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: SizedBox(
          width: 76,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0x26FFFFFF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  final VoidCallback? onTap;
  const _ShutterButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ambil foto',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.5 : 1,
          child: Container(
            width: 82,
            height: 82,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_outlined,
                color: AppColors.primary,
                size: 34,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bingkai putus-putus untuk memandu posisi daun.
class _DashedFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(28)),
      );

    const dash = 9.0;
    const gap = 7.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = distance + dash;
        canvas.drawPath(
          metric.extractPath(
            distance,
            end > metric.length ? metric.length : end,
          ),
          paint,
        );
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
