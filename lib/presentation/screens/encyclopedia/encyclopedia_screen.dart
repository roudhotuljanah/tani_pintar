import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/disease_model.dart';
import '../../controllers/disease_controller.dart';
import '../../widgets/ui_kit.dart';
import 'disease_detail_screen.dart';
import 'saved_guides_screen.dart';

class EncyclopediaScreen extends StatefulWidget {
  const EncyclopediaScreen({super.key});

  @override
  State<EncyclopediaScreen> createState() => _EncyclopediaScreenState();
}

class _EncyclopediaScreenState extends State<EncyclopediaScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _open(DiseaseModel d) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => DiseaseDetailScreen(disease: d)));
  }

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final provider = Get.find<DiseaseController>();
    final list = provider.filteredDiseases;
    final featured = list.isNotEmpty ? list.first : null;
    final others = list.length > 1 ? list.sublist(1) : <DiseaseModel>[];

    return Column(
      children: [
        GreenHeader(
          title: 'Ensiklopedia',
          actions: [
            HeaderIconButton(
              icon: Icons.bookmark_border_rounded,
              label: 'Panduan tersimpan',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SavedGuidesScreen()),
              ),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              const Text('Kenali gejala lebih awal', style: Tx.title),
              const SizedBox(height: 6),
              const Text(
                'Panduan penyakit untuk kebun yang lebih sehat.',
                style: Tx.body,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchCtrl,
                onChanged: provider.setSearchQuery,
                decoration: appInput(
                  hint: 'Cari penyakit atau gejala',
                  icon: Icons.search_rounded,
                  suffix: provider.searchQuery.value.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.muted,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            provider.setSearchQuery('');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: provider.categories.map((c) {
                    final selected = provider.selectedCategory.value == c;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Material(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          onTap: () => provider.setCategory(c),
                          borderRadius: BorderRadius.circular(22),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.divider,
                              ),
                            ),
                            child: Text(
                              c,
                              style: TextStyle(
                                color: selected ? Colors.white : AppColors.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text('Penyakit tidak ditemukan.', style: Tx.body),
                  ),
                )
              else ...[
                Row(
                  children: [
                    const Expanded(
                      child: Text('Sering ditemukan', style: Tx.h2),
                    ),
                    Text(
                      '${list.length} penyakit',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (featured != null)
                  _FeaturedCard(
                    disease: featured,
                    onTap: () => _open(featured),
                  ),
                if (others.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const Text('Pelajari juga', style: Tx.h2),
                  const SizedBox(height: 12),
                  for (final d in others)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        padding: const EdgeInsets.all(12),
                        onTap: () => _open(d),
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
                                  Text(
                                    d.diseaseName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Tx.h3,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${d.plantName} · ${Fmt.sentences(d.symptoms).first}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Tx.small,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ],
          ),
          ),
      ],
    );
  }
}

/// Menunjukkan asal data (server / offline) dan tombol "Coba lagi" bila gagal memuat.
class _SourceBanner extends StatelessWidget {
  final DiseaseController provider;
  const _SourceBanner({required this.provider});

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final online = provider.source.value == DiseaseSource.server;
    final failed = provider.error.value != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: failed
            ? AppColors.roseBg
            : (online ? AppColors.mint : AppColors.amberBg),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            failed
                ? Icons.cloud_off_rounded
                : (online ? Icons.cloud_done_outlined : Icons.offline_pin_outlined),
            size: 18,
            color: failed
                ? AppColors.roseText
                : (online ? AppColors.primary : AppColors.amberText),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              failed
                  ? '${provider.error.value} Menampilkan ${provider.sourceLabel.toLowerCase()}.'
                  : provider.sourceLabel,
              style: TextStyle(
                fontSize: 12,
                height: 1.3,
                color: failed
                    ? AppColors.roseText
                    : (online ? AppColors.primary : AppColors.amberText),
              ),
            ),
          ),
          if (failed || !online)
            TextButton(
              onPressed: provider.isLoading.value ? null : () => provider.load(),
              child: const Text('Coba lagi',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }
}


class _FeaturedCard extends StatelessWidget {
  final DiseaseModel disease;
  final VoidCallback onTap;

  const _FeaturedCard({required this.disease, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = disease;
    final first = Fmt.sentences(d.symptoms).first;
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DiseaseImage(
            disease: d,
            height: 140,
            width: double.infinity,
            radius: 16,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              StatusChip(d.plantName),
              const Spacer(),
              Text(d.infectionType, style: Tx.small),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text(d.diseaseName, style: Tx.h2)),
              const Icon(
                Icons.north_east_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(first, style: Tx.body),
        ],
      ),
    );
  }
}
