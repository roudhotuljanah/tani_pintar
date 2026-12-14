import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/detection_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/detection_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../widgets/ui_kit.dart';
import '../scan/result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int _status = 0; // 0 semua, 1 perlu perawatan, 2 sehat
  String _plant = 'Semua';
  bool _newestFirst = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<DetectionModel> _filtered(List<DetectionModel> all) {
    final q = _query.trim().toLowerCase();
    final list = all.where((d) {
      if (_status == 1 && d.isHealthy) return false;
      if (_status == 2 && !d.isHealthy) return false;
      if (_plant != 'Semua' && d.plantName != _plant) return false;
      if (q.isNotEmpty &&
          !d.diseaseName.toLowerCase().contains(q) &&
          !d.plantName.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
    list.sort(
      (a, b) => _newestFirst
          ? b.scannedAt.compareTo(a.scannedAt)
          : a.scannedAt.compareTo(b.scannedAt),
    );
    return list;
  }

  Future<void> _openFilterSheet(List<DetectionModel> all) async {
    final plants = <String>{'Semua'};
    for (final d in all) {
      if (d.plantName.isNotEmpty) plants.add(d.plantName);
    }
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Filter riwayat', style: Tx.h2),
                  const SizedBox(height: 16),
                  const Text('Tanaman', style: Tx.label),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: plants
                        .map(
                          (p) => ChoiceChip(
                            label: Text(p),
                            selected: _plant == p,
                            onSelected: (_) {
                              setState(() => _plant = p);
                              setSheet(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text('Urutan', style: Tx.label),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Terbaru'),
                        selected: _newestFirst,
                        onSelected: (_) {
                          setState(() => _newestFirst = true);
                          setSheet(() {});
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Terlama'),
                        selected: !_newestFirst,
                        onSelected: (_) {
                          setState(() => _newestFirst = false);
                          setSheet(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  PrimaryButton(
                    label: 'Terapkan',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(DetectionModel d) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus hasil scan?',
      message: '"${d.diseaseName}" akan dihapus dari riwayat.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (ok && mounted) {
      await Get.find<DetectionController>().deleteDetection(d.detectionId);
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final all = Get.find<DetectionController>().history;
    final items = _filtered(all);
    final healthyCount = all.where((d) => d.isHealthy).length;

    return Column(
      children: [
        GreenHeader(
          title: 'Riwayat Scan',
          actions: [
            HeaderIconButton(
              icon: Icons.tune_rounded,
              label: 'Filter riwayat',
              onTap: () => _openFilterSheet(all),
            ),
          ],
        ),
        if (Get.find<DetectionController>().isSyncing.value)
          const LinearProgressIndicator(
            minHeight: 3,
            backgroundColor: AppColors.mintDeep,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => Get.find<DetectionController>().syncNow(),
            child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            children: [
              const _SyncBanner(),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: appInput(
                  hint: 'Cari tanaman atau penyakit',
                  icon: Icons.search_rounded,
                  suffix: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.muted,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterPill(
                      label: 'Semua',
                      selected: _status == 0,
                      onTap: () => setState(() => _status = 0),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Perlu perawatan',
                      selected: _status == 1,
                      onTap: () => setState(() => _status = 1),
                    ),
                    const SizedBox(width: 8),
                    _FilterPill(
                      label: 'Sehat',
                      selected: _status == 2,
                      onTap: () => setState(() => _status = 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.center_focus_strong_outlined,
                      bg: AppColors.mint,
                      fg: AppColors.primary,
                      value: '${all.length}',
                      label: 'Total scan',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.spa_outlined,
                      bg: AppColors.blueBg,
                      fg: AppColors.blueText,
                      value: '$healthyCount',
                      label: 'Hasil sehat',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (all.isEmpty)
                _EmptyHistory(onScan: () => navigateToTab(context, 1))
              else if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'Tidak ada hasil yang cocok dengan filter.',
                      style: Tx.body,
                    ),
                  ),
                )
              else
                ..._buildGroups(items),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Hasil scan adalah perkiraan awal, bukan diagnosis pasti.\nTekan lama pada kartu untuk menghapus.',
                  textAlign: TextAlign.center,
                  style: Tx.small,
                ),
              ),
            ],
          ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildGroups(List<DetectionModel> items) {
    final widgets = <Widget>[];
    String? currentMonth;
    for (final d in items) {
      final month = Fmt.monthYear(d.scannedAt);
      if (month != currentMonth) {
        currentMonth = month;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 4),
            child: Row(
              children: [
                Expanded(child: Text(month, style: Tx.h2)),
                InkWell(
                  onTap: () => setState(() => _newestFirst = !_newestFirst),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Text(
                          _newestFirst ? 'Terbaru' : 'Terlama',
                          style: Tx.small,
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _HistoryCard(
            detection: d,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ResultScreen(detection: d)),
            ),
            onLongPress: () => _confirmDelete(d),
          ),
        ),
      );
    }
    return widgets;
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(icon: icon, bg: bg, fg: fg, size: 44),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(label, style: Tx.small),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final DetectionModel detection;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _HistoryCard({
    required this.detection,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final d = detection;
    final plant = d.plantName.isEmpty ? '' : '${d.plantName} · ';
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      onLongPress: onLongPress,
      child: Row(
        children: [
          ScanThumb(path: d.displayImage, width: 78, height: 78, radius: 14),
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
                Text('$plant${Fmt.dateTimeDot(d.scannedAt)}', style: Tx.small),
                const SizedBox(height: 8),
                Row(
                  children: [
                    d.isHealthy
                        ? const StatusChip.healthy()
                        : const StatusChip.care(),
                    if (!d.synced) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.cloud_off_outlined,
                          size: 16, color: AppColors.amberText),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  final VoidCallback onScan;
  const _EmptyHistory({required this.onScan});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          const IconBadge(icon: Icons.history_rounded, size: 72),
          const SizedBox(height: 16),
          const Text('Belum ada riwayat scan', style: Tx.h2),
          const SizedBox(height: 6),
          const Text(
            'Hasil scan daunmu akan tersimpan di sini.',
            style: Tx.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 220,
            child: PrimaryButton(label: 'Mulai Scan', onPressed: onScan),
          ),
        ],
      ),
    );
  }
}


/// Status sinkronisasi: galat + "Coba lagi", atau jumlah data yang menunggu dikirim.
class _SyncBanner extends StatelessWidget {
  const _SyncBanner();

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final provider = Get.find<DetectionController>();
    final auth = Get.find<AuthController>();

    String? text;
    String actionLabel = 'Coba lagi';
    VoidCallback? action = () => provider.syncNow();
    var isError = false;

    if (auth.sessionExpired.value) {
      text = 'Sesi berakhir. Masuk lagi untuk menyinkronkan data.';
      actionLabel = 'Masuk lagi';
      isError = true;
      action = () async {
        final navigator = Navigator.of(context);
        final detection = Get.find<DetectionController>();
        await Get.find<AuthController>().logout();
        detection.clear();
        navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
      };
    } else if (provider.syncError.value != null) {
      text = provider.syncError.value;
      isError = true;
    } else if (provider.pendingCount > 0 && !provider.isSyncing.value) {
      text = '${provider.pendingCount} data menunggu dikirim ke server.';
      actionLabel = 'Kirim sekarang';
    }

    if (text == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: isError ? AppColors.roseBg : AppColors.amberBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.cloud_off_rounded : Icons.cloud_upload_outlined,
            size: 20,
            color: isError ? AppColors.roseText : AppColors.amberText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: isError ? AppColors.roseText : AppColors.amberText,
              ),
            ),
          ),
          TextButton(
            onPressed: action,
            child: Text(actionLabel,
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}
