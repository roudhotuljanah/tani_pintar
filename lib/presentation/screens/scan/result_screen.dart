import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/label_mapper.dart';
import '../../../data/models/detection_model.dart';
import '../../controllers/detection_controller.dart';
import '../../controllers/disease_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/ui_kit.dart';
import 'feedback_screen.dart';
import 'recommendation_screen.dart';

class ResultScreen extends StatefulWidget {
  final DetectionModel? detection;

  const ResultScreen({super.key, this.detection});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final TextEditingController _notesCtrl = TextEditingController();
  DetectionModel? _initial;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    _initial = widget.detection ?? (args is DetectionModel ? args : null);
    _notesCtrl.text = _initial?.notes ?? '';
    _ready = true;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _share(DetectionModel d) async {
    final plant = d.plantName.isEmpty ? '' : '${d.plantName} · ';
    final text = StringBuffer()
      ..writeln('Hasil scan Tani Pintar')
      ..writeln('$plant${d.diseaseName}')
      ..writeln('Estimasi keyakinan AI: ${(d.confidence * 100).round()}%')
      ..writeln('Tanggal: ${Fmt.dateTime(d.scannedAt)}');
    if ((d.notes ?? '').isNotEmpty) text.writeln('Catatan: ${d.notes}');
    text.writeln('Catatan: hasil awal, bukan diagnosis pasti.');
    await Clipboard.setData(ClipboardData(text: text.toString()));
    if (mounted) {
      showSnack(context, 'Ringkasan hasil disalin. Tempel di pesan atau catatan.');
    }
  }

  Future<void> _saveNotes(DetectionModel d) async {
    FocusScope.of(context).unfocus();
    await Get.find<DetectionController>()
        .updateNotes(d.detectionId, _notesCtrl.text);
    if (mounted) showSnack(context, 'Catatan disimpan.');
  }

  Future<void> _delete(DetectionModel d) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus hasil scan?',
      message:
          '"${d.diseaseName}" akan dihapus dari riwayat dan dari server. Tindakan ini tidak bisa dibatalkan.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Get.find<DetectionController>().deleteDetection(d.detectionId);
    navigator.maybePop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Hasil scan dihapus.')));
  }

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final provider = Get.find<DetectionController>();
    final d = provider.byId(_initial?.detectionId ?? '') ?? _initial;

    if (d == null) {
      return Scaffold(
        body: Column(
          children: [
            const GreenHeader(
                title: 'Hasil Deteksi', leading: HeaderBackButton()),
            const Expanded(
              child: Center(
                child:
                    Text('Data hasil scan tidak ditemukan.', style: Tx.body),
              ),
            ),
          ],
        ),
        bottomNavigationBar: const BottomNavBar(currentIndex: 1),
      );
    }

    final garden = Get.find<PreferencesController>().garden.value;
    final disease = Get.find<DiseaseController>().findById(d.diseaseId) ??
        LabelMapper.catalogFor(d);
    final percent = (d.confidence * 100).round().clamp(0, 100);
    final plantLower = d.plantName.toLowerCase();
    final notesChanged = _notesCtrl.text.trim() != (d.notes ?? '');

    final String subtitle;
    if (d.isHealthy) {
      subtitle = 'Daun terlihat sehat dan tidak menunjukkan gejala penyakit.';
    } else {
      subtitle =
          'Dugaan ${d.diseaseName.toLowerCase()}${plantLower.isEmpty ? '' : ' pada tanaman $plantLower'}.';
    }

    final String seen;
    if (d.isHealthy) {
      seen =
          'Warna dan permukaan daun tampak merata tanpa bercak yang mencolok. Tetap pantau secara rutin, terutama setelah hujan.';
    } else if (disease != null) {
      seen = disease.symptoms;
    } else {
      seen =
          'Model mengenali pola yang mirip dengan "${d.diseaseName}". Bandingkan dengan gejala di Ensiklopedia dan konsultasikan bila ragu.';
    }

    return Scaffold(
      body: Column(
        children: [
          GreenHeader(
            title: 'Hasil Deteksi',
            leading: const HeaderBackButton(),
            actions: [
              HeaderIconButton(
                icon: Icons.share_outlined,
                label: 'Bagikan hasil',
                onTap: () => _share(d),
              ),
              HeaderIconButton(
                icon: Icons.delete_outline_rounded,
                label: 'Hapus hasil',
                onTap: () => _delete(d),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                ScanThumb(
                  path: d.displayImage,
                  height: 172,
                  width: double.infinity,
                  radius: 20,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          if (d.plantName.isNotEmpty) d.plantName,
                          garden.name,
                        ].join(' · '),
                        style: Tx.small,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(Fmt.dateTime(d.scannedAt), style: Tx.small),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text(d.diseaseName, style: Tx.title)),
                    const SizedBox(width: 8),
                    d.isHealthy
                        ? const StatusChip.healthy()
                        : const StatusChip(
                            'Perlu perhatian',
                            bg: AppColors.amberBg,
                            fg: AppColors.amberText,
                          ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(subtitle, style: Tx.body),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Estimasi keyakinan AI', style: Tx.label),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: d.confidence.clamp(0.0, 1.0).toDouble(),
                    minHeight: 8,
                    backgroundColor: AppColors.mintDeep,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
                const SizedBox(height: 18),
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Apa yang terlihat?', style: Tx.h2),
                      const SizedBox(height: 8),
                      Text(seen, style: Tx.body.copyWith(fontSize: 14)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Catatan saya', style: Tx.h2),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notesCtrl,
                        maxLines: 3,
                        maxLength: 500,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText:
                              'Tulis catatan, mis. lokasi petak atau tindakan yang sudah dilakukan',
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: notesChanged ? () => _saveNotes(d) : null,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Simpan Catatan'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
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
                      Icon(Icons.info_outline_rounded,
                          color: AppColors.amberText, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hasil awal, bukan diagnosis pasti',
                              style: TextStyle(
                                color: AppColors.amberText,
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Cocokkan dengan kondisi kebun. Jika gejala meluas, konsultasikan dengan penyuluh pertanian.',
                              style: TextStyle(
                                color: AppColors.amberText,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (d.isHealthy)
                  PrimaryButton(
                    label: 'Jelajahi Ensiklopedia',
                    icon: Icons.menu_book_outlined,
                    onPressed: () => navigateToTab(context, 3),
                  )
                else
                  PrimaryButton(
                    label: 'Lihat Rekomendasi Perawatan',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RecommendationScreen(
                          disease: disease,
                          detection: d,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                OutlineActionButton(
                  label: 'Beri Umpan Balik',
                  leading: const Icon(Icons.rate_review_outlined, size: 20),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FeedbackScreen(detection: d),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _SyncStatus(
                  synced: d.synced,
                  syncing: provider.isSyncing.value,
                  onRetry: () => provider.syncNow(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
    );
  }
}

class _SyncStatus extends StatelessWidget {
  final bool synced;
  final bool syncing;
  final VoidCallback onRetry;

  const _SyncStatus({
    required this.synced,
    required this.syncing,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (synced) {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.primary),
          SizedBox(width: 6),
          Text('Tersimpan di Riwayat Scan dan di server', style: Tx.small),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_off_outlined,
            size: 16, color: AppColors.amberText),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            syncing
                ? 'Mengirim ke server...'
                : 'Tersimpan di perangkat, menunggu dikirim ke server',
            style: Tx.small,
          ),
        ),
        if (!syncing)
          TextButton(
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
      ],
    );
  }
}
