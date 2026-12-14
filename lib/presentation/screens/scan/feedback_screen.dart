import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/theme/app_colors.dart';
import '../../../data/models/detection_model.dart';
import '../../controllers/detection_controller.dart';
import '../../widgets/ui_kit.dart';

/// Formulir umpan balik: apakah hasil deteksi benar atau salah.
class FeedbackScreen extends StatefulWidget {
  final DetectionModel detection;

  const FeedbackScreen({super.key, required this.detection});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _commentCtrl = TextEditingController();
  bool? _isCorrect;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isCorrect == null) {
      setState(() => _error = 'Pilih dulu apakah hasilnya benar atau salah.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });

    final err = await Get.find<DetectionController>().sendFeedback(
          widget.detection.detectionId,
          isCorrect: _isCorrect!,
          comment: _commentCtrl.text,
        );
    if (!mounted) return;

    if (err == null) {
      Navigator.of(context).pop();
      showSnack(context, 'Terima kasih! Umpan balikmu sudah terkirim.');
    } else {
      setState(() {
        _sending = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.detection;
    final percent = (d.confidence * 100).round();

    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(title: 'Umpan Balik', leading: HeaderBackButton()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      ScanThumb(
                          path: d.displayImage,
                          width: 64,
                          height: 64,
                          radius: 14),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.diseaseName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Tx.h3),
                            const SizedBox(height: 3),
                            Text(
                              '${d.plantName.isEmpty ? '' : '${d.plantName} · '}Keyakinan AI $percent%',
                              style: Tx.small,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Apakah hasil ini sudah benar?', style: Tx.h2),
                const SizedBox(height: 6),
                const Text(
                  'Jawabanmu membantu kami memperbaiki ketepatan deteksi.',
                  style: Tx.body,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ChoiceTile(
                        icon: Icons.thumb_up_alt_outlined,
                        label: 'Hasil benar',
                        selected: _isCorrect == true,
                        selectedColor: AppColors.primary,
                        onTap: () => setState(() {
                          _isCorrect = true;
                          _error = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ChoiceTile(
                        icon: Icons.thumb_down_alt_outlined,
                        label: 'Hasil salah',
                        selected: _isCorrect == false,
                        selectedColor: AppColors.roseText,
                        onTap: () => setState(() {
                          _isCorrect = false;
                          _error = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Komentar (opsional)', style: Tx.label),
                const SizedBox(height: 8),
                TextField(
                  controller: _commentCtrl,
                  maxLines: 4,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    hintText:
                        'Mis. penyakit yang sebenarnya, atau kondisi daun saat difoto',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 6),
                  Text(_error!,
                      style: const TextStyle(
                          color: AppColors.roseText,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 18),
                PrimaryButton(
                  label: 'Kirim Umpan Balik',
                  icon: Icons.send_rounded,
                  loading: _sending,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? selectedColor.withAlpha(28) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? selectedColor : AppColors.divider,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: selected ? selectedColor : AppColors.muted, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? selectedColor : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
