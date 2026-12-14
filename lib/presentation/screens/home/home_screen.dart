import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/detection_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/detection_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/ui_kit.dart';
import '../encyclopedia/encyclopedia_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../scan/result_screen.dart';
import 'alerts_screen.dart';

/// Cangkang utama: menampung tab Home, Riwayat, Ensiklopedia, dan Profil.
/// Tab "Scan" membuka layar kamera penuh.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = Get.find<AuthController>().user;
      if (user != null) {
        Get.find<DetectionController>().loadHistory(user.userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final nav = Get.find<NavigationController>();

    return Obx(
      () => PopScope(
        canPop: nav.index.value == 0,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) nav.setIndex(0);
        },
        child: Scaffold(
          body: IndexedStack(
            index: nav.index.value,
            children: const [
              HomeDashboardContent(),
              SizedBox.shrink(), // tab Scan membuka layar kamera
              HistoryScreen(),
              EncyclopediaScreen(),
              ProfileScreen(),
            ],
          ),
          bottomNavigationBar: BottomNavBar(
            currentIndex: nav.index.value,
            onTap: (i) => navigateToTab(context, i),
          ),
        ),
      ),
    );
  }
}

class HomeDashboardContent extends StatelessWidget {
  const HomeDashboardContent({super.key});

  static const List<String> _tips = [
    'Cek bagian bawah daun secara rutin agar gejala awal tidak terlewat.',
    'Foto satu daun dari dekat dengan cahaya cukup agar hasil scan lebih akurat.',
    'Buang daun yang parah jauh dari kebun supaya penyakit tidak menyebar.',
    'Siram pangkal tanaman di pagi hari agar daun tidak lembap terlalu lama.',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final detection = Get.find<DetectionController>();
    final prefs = Get.find<PreferencesController>();
    final tip = _tips[DateTime.now().day % _tips.length];

    return Obx(() {
    final user = auth.user;
    final latest = detection.latest;
    final hasAlerts =
        prefs.notificationsOn.value && detection.history.any((d) => !d.isHealthy);

    return Column(
      children: [
        GreenHeader(
          bottomPadding: 22,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TANI PINTAR',
                      style: TextStyle(
                        color: Color(0xCCFFFFFF),
                        fontSize: 11.5,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Selamat datang,',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    Text(
                      '${user?.name ?? 'Petani'}.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                label: 'Peringatan',
                showDot: hasAlerts,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AlertsScreen())),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            children: [
              _WeatherCard(location: prefs.garden.value.location),
              const SizedBox(height: 22),
              const Text('Jaga kebun hari ini', style: Tx.h2),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MenuTile(
                      icon: Icons.center_focus_strong_outlined,
                      label: 'Scan Tanaman',
                      bg: AppColors.mint,
                      fg: AppColors.primary,
                      onTap: () => navigateToTab(context, 1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MenuTile(
                      icon: Icons.history_rounded,
                      label: 'Riwayat',
                      bg: AppColors.blueBg,
                      fg: AppColors.blueText,
                      onTap: () => navigateToTab(context, 2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MenuTile(
                      icon: Icons.menu_book_outlined,
                      label: 'Ensiklopedia',
                      bg: AppColors.amberBg,
                      fg: AppColors.amberText,
                      onTap: () => navigateToTab(context, 3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MenuTile(
                      icon: Icons.notifications_none_rounded,
                      label: 'Peringatan',
                      bg: AppColors.roseBg,
                      fg: AppColors.roseText,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AlertsScreen()),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                'Scan terakhir',
                actionLabel: 'Lihat semua',
                onAction: () => navigateToTab(context, 2),
              ),
              const SizedBox(height: 10),
              if (latest == null)
                const _EmptyLastScan()
              else
                _LastScanCard(detection: latest),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEBDD),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.spa_outlined,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tips kebun sehat', style: Tx.h3),
                          const SizedBox(height: 4),
                          Text(
                            tip,
                            style: const TextStyle(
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
            ],
          ),
        ),
      ],
    );
    });
  }
}

class _WeatherCard extends StatelessWidget {
  final String location;
  const _WeatherCard({required this.location});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: () => showInfoDialog(
        context,
        title: 'Data cuaca contoh',
        message: 'Kartu cuaca ini masih menampilkan data contoh. Aplikasi belum tersambung ke layanan cuaca.',
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: AppColors.amberBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wb_sunny_outlined,
              color: Color(0xFFE0A100),
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  location.isEmpty ? 'Lokasi kebun belum diatur' : location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Tx.small,
                ),
                const SizedBox(height: 2),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '28°C',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(width: 8),
                    Padding(
                      padding: EdgeInsets.only(bottom: 5),
                      child: Text('Cerah', style: Tx.label),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                const Text('Kelembapan 72% · Data contoh', style: Tx.small),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      child: Column(
        children: [
          IconBadge(icon: icon, bg: bg, fg: fg, size: 52),
          const SizedBox(height: 12),
          Text(label, style: Tx.h3, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _LastScanCard extends StatelessWidget {
  final DetectionModel detection;
  const _LastScanCard({required this.detection});

  @override
  Widget build(BuildContext context) {
    final d = detection;
    final plant = d.plantName.isEmpty ? '' : '${d.plantName} · ';
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ResultScreen(detection: d))),
      child: Row(
        children: [
          ScanThumb(path: d.displayImage, width: 74, height: 74, radius: 14),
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
                  '$plant${Fmt.relativeDay(d.scannedAt)}, ${Fmt.time(d.scannedAt)}',
                  style: Tx.small,
                ),
                const SizedBox(height: 8),
                d.isHealthy
                    ? const StatusChip.healthy()
                    : const StatusChip.care(),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}

class _EmptyLastScan extends StatelessWidget {
  const _EmptyLastScan();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => navigateToTab(context, 1),
      padding: const EdgeInsets.all(18),
      child: const Row(
        children: [
          IconBadge(icon: Icons.center_focus_strong_outlined, size: 48),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Belum ada scan', style: Tx.h3),
                SizedBox(height: 3),
                Text('Ketuk untuk memindai daun pertamamu.', style: Tx.small),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
