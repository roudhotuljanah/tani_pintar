import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../controllers/detection_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/ui_kit.dart';
import '../scan/result_screen.dart';

/// Pengingat "pantau lagi" untuk scan yang masih perlu perawatan.
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  static const int _followUpDays = 4;

  @override
  Widget build(BuildContext context) {
    final prefs = Get.find<PreferencesController>();
    final detection = Get.find<DetectionController>();

    return Obx(() {
    final history = detection.history;
    final items = history.where((d) => !d.isHealthy).toList()
      ..sort((a, b) => a.scannedAt.compareTo(b.scannedAt));

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    return Scaffold(
      body: Column(
        children: [
          const GreenHeader(title: 'Peringatan', leading: HeaderBackButton()),
          Expanded(
            child: !prefs.notificationsOn.value
                ? _Message(
                    icon: Icons.notifications_off_outlined,
                    title: 'Notifikasi nonaktif',
                    text: 'Aktifkan lagi lewat Profil, Notifikasi, untuk melihat pengingat pantau ulang.',
                    actionLabel: 'Buka Profil',
                    onAction: () => navigateToTab(context, 4),
                  )
                : items.isEmpty
                ? _Message(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Tidak ada peringatan',
                    text: 'Semua hasil scanmu aman. Pengingat pantau ulang muncul di sini saat ada tanaman yang perlu perawatan.',
                    actionLabel: 'Scan Tanaman',
                    onAction: () => navigateToTab(context, 1),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final d = items[i];
                      final due = DateTime(
                        d.scannedAt.year,
                        d.scannedAt.month,
                        d.scannedAt.day,
                      ).add(const Duration(days: _followUpDays));
                      final daysLate = todayDate.difference(due).inDays;
                      final String status;
                      final Color bg;
                      final Color fg;
                      if (daysLate > 0) {
                        status = 'Terlambat $daysLate hari';
                        bg = AppColors.roseBg;
                        fg = AppColors.roseText;
                      } else if (daysLate == 0) {
                        status = 'Pantau hari ini';
                        bg = AppColors.amberBg;
                        fg = AppColors.amberText;
                      } else {
                        status = 'Pantau ${Fmt.dateShort(due)}';
                        bg = AppColors.mint;
                        fg = AppColors.primary;
                      }
                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ResultScreen(detection: d),
                          ),
                        ),
                        child: Row(
                          children: [
                            ScanThumb(path: d.displayImage,
                              width: 64,
                              height: 64,
                              radius: 14,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pantau ulang ${d.diseaseName}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Tx.h3,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${d.plantName.isEmpty ? '' : '${d.plantName} · '}Scan ${Fmt.dateShort(d.scannedAt)}',
                                    style: Tx.small,
                                  ),
                                  const SizedBox(height: 8),
                                  StatusChip(status, bg: bg, fg: fg),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.muted,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 0),
    );
    });
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(icon: icon, size: 72),
            const SizedBox(height: 18),
            Text(title, style: Tx.h2, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(text, style: Tx.body, textAlign: TextAlign.center),
            const SizedBox(height: 22),
            SizedBox(
              width: 220,
              child: PrimaryButton(label: actionLabel, onPressed: onAction),
            ),
          ],
        ),
      ),
    );
  }
}
