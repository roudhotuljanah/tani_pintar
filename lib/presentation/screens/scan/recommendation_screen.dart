import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/detection_model.dart';
import '../../../data/models/disease_model.dart';
import '../../controllers/disease_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/ui_kit.dart';

/// Panduan perawatan. Bisa dibuka dari hasil scan (ada [detection])
/// atau dari Ensiklopedia (hanya [disease]).
class RecommendationScreen extends StatelessWidget {
  final DiseaseModel? disease;
  final DetectionModel? detection;

  const RecommendationScreen({super.key, this.disease, this.detection});

  List<(String, String)> _steps(String plant) {
    final isPadi = plant.toLowerCase() == 'padi';
    return [
      (
        'Pisahkan daun bergejala',
        isPadi
            ? 'Cabut atau pangkas bagian yang parah dengan alat bersih. Kumpulkan dan buang jauh dari petakan.'
            : 'Pangkas daun yang parah dengan alat bersih. Kumpulkan dan buang jauh dari kebun.',
      ),
      (
        'Kurangi kelembapan',
        isPadi
            ? 'Atur tinggi air dan drainase petakan, serta hindari pemupukan nitrogen berlebihan.'
            : 'Siram pangkal tanaman pada pagi hari. Rapikan jarak tanaman agar udara mengalir.',
      ),
      (
        'Periksa sebelum memakai obat',
        'Bila bercak bertambah, minta penyuluh memastikan penyebab dan pilihan pengendalian.',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final DiseaseModel? dis = disease ??
        (args is DiseaseModel ? args : null) ??
        (detection == null
            ? null
            : Get.find<DiseaseController>().findById(detection!.diseaseId));
    final prefs = Get.find<PreferencesController>();

    final name = dis?.diseaseName ?? detection?.diseaseName ?? 'Perawatan Umum';
    final plant = dis?.plantName ?? detection?.plantName ?? '';
    // isSaved selalu dibaca (walau dis null) agar Obx selalu punya state reaktif.
    final isSavedNow = prefs.isSaved(dis?.diseaseId ?? '');
    final saved = dis != null && isSavedNow;
    final subtitle = [
      if (plant.isNotEmpty) plant,
      detection != null
          ? 'Scan ${Fmt.dateShort(detection!.scannedAt)}'
          : 'Referensi',
    ].join(' · ');

    final organic =
        dis?.recommendations.where((r) => r.type == 'organik').toList() ??
        <RecommendationModel>[];
    final chemical =
        dis?.recommendations.where((r) => r.type == 'kimiawi').toList() ??
        <RecommendationModel>[];

    void toggleSave() {
      if (dis == null) return;
      prefs.toggleSaved(dis.diseaseId);
      showSnack(
        context,
        saved
            ? 'Panduan dihapus dari tersimpan.'
            : 'Panduan perawatan disimpan.',
      );
    }

    return Scaffold(
      body: Column(
        children: [
          GreenHeader(
            title: 'Rekomendasi Perawatan',
            leading: const HeaderBackButton(),
            actions: [
              if (dis != null)
                HeaderIconButton(
                  icon: saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: saved ? 'Hapus dari tersimpan' : 'Simpan panduan',
                  onTap: toggleSave,
                ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      detection != null && detection!.displayImage.isNotEmpty
                          ? ScanThumb(
                              path: detection!.displayImage,
                              width: 72,
                              height: 72,
                              radius: 16,
                            )
                          : DiseaseImage(
                              disease: dis,
                              width: 72,
                              height: 72,
                              radius: 16,
                            ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Tx.h2,
                            ),
                            const SizedBox(height: 3),
                            Text(subtitle, style: Tx.small),
                            const SizedBox(height: 8),
                            const StatusChip('Panduan awal'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Mulai dari langkah sederhana', style: Tx.h2),
                const SizedBox(height: 12),
                ..._steps(plant).asMap().entries.map((e) {
                  final i = e.key;
                  final step = e.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.mint,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(step.$1, style: Tx.h3),
                                const SizedBox(height: 4),
                                Text(
                                  step.$2,
                                  style: Tx.body.copyWith(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                if (organic.isNotEmpty || chemical.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Pilihan penanganan untuk penyakit ini',
                    style: Tx.h2,
                  ),
                  const SizedBox(height: 12),
                  for (final r in organic)
                    _OptionCard(
                      icon: Icons.eco_outlined,
                      title: 'Cara organik',
                      text: r.description,
                      bg: AppColors.mint,
                      fg: AppColors.primary,
                    ),
                  for (final r in chemical)
                    _OptionCard(
                      icon: Icons.science_outlined,
                      title: 'Cara kimiawi',
                      text: r.description,
                      bg: AppColors.blueBg,
                      fg: AppColors.blueText,
                    ),
                ],
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCEBDD),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Pantau lagi dalam 3–5 hari', style: Tx.h3),
                            SizedBox(height: 4),
                            Text(
                              'Foto daun yang sama dan periksa daun baru. Cari bantuan jika gejala cepat meluas.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.ink,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.amberBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: AppColors.amberText,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Gunakan pestisida hanya sesuai label dan arahan ahli. Pakai APD; jangan mencampur atau menaikkan dosis sendiri.',
                          style: TextStyle(
                            color: AppColors.amberText,
                            fontSize: 12.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (dis != null) ...[
                  const SizedBox(height: 20),
                  PrimaryButton(
                    label: saved
                        ? 'Panduan Tersimpan (ketuk untuk hapus)'
                        : 'Simpan Panduan Perawatan',
                    icon: saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    onPressed: toggleSave,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color bg;
  final Color fg;

  const _OptionCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon: icon, bg: bg, fg: fg, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Tx.h3),
                  const SizedBox(height: 4),
                  Text(text, style: Tx.body.copyWith(fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
