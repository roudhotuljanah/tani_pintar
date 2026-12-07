import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/detection_provider.dart';
import '../../providers/disease_provider.dart';
import '../encyclopedia/encyclopedia_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // 5 Halaman utama Bottom Navigation Bar
  final List<Widget> _pages = const [
    HomeDashboardContent(),
    HistoryScreen(),
    SizedBox(), // Tab tengah khusus untuk tombol Scan
    EncyclopediaScreen(),
    ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    // Jika menekan tombol tengah (Scan), langsung buka layar Scan
    if (index == 2) {
      Navigator.pushNamed(context, AppRoutes.scan);
      return;
    }

    setState(() {
      _currentIndex = index;
    });

    final userId = context.read<AuthProvider>().user?.userId ?? 'guest';
    if (index == 1) {
      context.read<DetectionProvider>().loadHistory(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onItemTapped,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner_rounded, size: 28),
            label: 'Scan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Ensiklopedia',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Tampilan Konten Utama Beranda (Dashboard)
class HomeDashboardContent extends StatelessWidget {
  const HomeDashboardContent({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tani Pintar'),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_rounded),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.profile);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner Menyapa Pengguna
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${user?.name ?? 'Petani Pintar'}! 👋',
                    style: AppTextStyles.heading2,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Deteksi penyakit tanaman padi dan cabai kamu secara cepat dengan AI.',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Menu Utama',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // 4 Grid Menu Utama di Tengah Layar
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _buildMenuCard(
                  context,
                  title: 'Deteksi Penyakit',
                  icon: Icons.qr_code_scanner_rounded,
                  color: Colors.green,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.scan),
                ),
                _buildMenuCard(
                  context,
                  title: 'Riwayat Scan',
                  icon: Icons.history_rounded,
                  color: Colors.blue,
                  onTap: () {
                    final userId = context.read<AuthProvider>().user?.userId ?? 'guest';
                    context.read<DetectionProvider>().loadHistory(userId);
                    Navigator.pushNamed(context, AppRoutes.history);
                  },
                ),
                _buildMenuCard(
                  context,
                  title: 'Ensiklopedia',
                  icon: Icons.menu_book_rounded,
                  color: Colors.orange,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.encyclopedia),
                ),
                _buildMenuCard(
                  context,
                  title: 'Profil Saya',
                  icon: Icons.person_rounded,
                  color: Colors.purple,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withOpacity(0.15),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}