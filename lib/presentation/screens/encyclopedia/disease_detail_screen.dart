import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/disease_model.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/ui_kit.dart';
import '../scan/recommendation_screen.dart';

class DiseaseDetailScreen extends StatelessWidget {
  final DiseaseModel? disease;

  const DiseaseDetailScreen({super.key, this.disease});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final DiseaseModel? d = disease ?? (args is DiseaseModel ? args : null);

    if (d == null) {
      return Scaffold(
        body: Column(
          children: [
            const GreenHeader(
              title: 'Detail Penyakit',
              leading: HeaderBackButton(),
            ),
            const Expanded(
              child: Center(
                child: Text('Data penyakit tidak ditemukan.', style: Tx.body),
              ),
            ),
          ],
        ),
        bottomNavigationBar: const BottomNavBar(currentIndex: 3),
      );
    }

    final prefs = Get.find<PreferencesController>();

    return Scaffold(
      body: Column(
        children: [
          GreenHeader(
            title: 'Detail Penyakit',
            leading: const HeaderBackButton(),
            actions: [
              Obx(() {
                final saved = prefs.isSaved(d.diseaseId);
                return HeaderIconButton(
                  icon: saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: saved ? 'Hapus dari tersimpan' : 'Simpan penyakit',
                  onTap: () {
                    prefs.toggleSaved(d.diseaseId);
                    showSnack(
                      context,
                      saved ? 'Dihapus dari tersimpan.' : 'Disimpan ke panduan.',
                    );
                  },
                );
              }),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                DiseaseImage(
                  disease: d,
                  height: 170,
                  width: double.infinity,
                  radius: 20,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text(d.diseaseName, style: Tx.title)),
                    const SizedBox(width: 8),
                    StatusChip(d.plantName),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${d.scientificName} · ${d.infectionType}',
                  style: Tx.small.copyWith(fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.blueBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        color: AppColors.blueText,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Referensi umum · Bukan hasil diagnosis tanaman Anda.',
                          style: TextStyle(
                            color: AppColors.blueText,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Gejala yang mudah dikenali', style: Tx.h2),
                const SizedBox(height: 12),
                for (final s in Fmt.sentences(d.symptoms))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.check_circle_outline_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s,
                            style: Tx.body.copyWith(
                              fontSize: 14,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                _InfoCard(
                  icon: Icons.water_drop_outlined,
                  title: 'Penyebab & kondisi pemicu',
                  text: d.cause,
                ),
                const SizedBox(height: 12),
                _InfoCard(
                  icon: Icons.shield_outlined,
                  title: 'Cara mencegah',
                  text: d.preventionText,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Pelajari Cara Perawatan',
                  icon: Icons.spa_outlined,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecommendationScreen(disease: d),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(icon: icon, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Tx.h3),
                const SizedBox(height: 4),
                Text(text, style: Tx.body.copyWith(fontSize: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
