import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/models/disease_model.dart';
import '../../controllers/disease_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/ui_kit.dart';
import 'disease_detail_screen.dart';

/// Daftar penyakit/panduan yang ditandai dengan ikon bookmark.
class SavedGuidesScreen extends StatelessWidget {
  const SavedGuidesScreen({super.key});

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final prefs = Get.find<PreferencesController>();
    final items = Get.find<DiseaseController>()
        .diseases
        .where((d) => prefs.isSaved(d.diseaseId))
        .toList();

    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(
            title: 'Panduan Tersimpan',
            leading: HeaderBackButton(),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const IconBadge(
                            icon: Icons.bookmark_border_rounded,
                            size: 72,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Belum ada panduan tersimpan',
                            style: Tx.h2,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Ketuk ikon bookmark di detail penyakit atau rekomendasi untuk menyimpannya di sini.',
                            style: Tx.body,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: 240,
                            child: PrimaryButton(
                              label: 'Jelajahi Ensiklopedia',
                              onPressed: () => Navigator.of(context).maybePop(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final DiseaseModel d = items[i];
                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DiseaseDetailScreen(disease: d),
                          ),
                        ),
                        child: Row(
                          children: [
                            DiseaseImage(
                              disease: d,
                              width: 64,
                              height: 64,
                              radius: 14,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.diseaseName, style: Tx.h3),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${d.plantName} · ${d.infectionType}',
                                    style: Tx.small,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus dari tersimpan',
                              icon: const Icon(
                                Icons.bookmark_rounded,
                                color: AppColors.primary,
                              ),
                              onPressed: () => prefs.toggleSaved(d.diseaseId),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
    );
  }
}
