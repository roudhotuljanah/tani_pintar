import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Pengguna'),
        // Menambahkan tombol kembali ke halaman utama secara eksplisit
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Jika bisa pop kembali ke Home, lakukan pop
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              // Jika halaman profil dibuka sebagai tab utama, kembali ke Home
              Navigator.pushReplacementNamed(context, AppRoutes.home);
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, size: 50, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(user?.name ?? 'Petani Tani Pintar', style: AppTextStyles.heading2),
            Text(user?.email ?? 'petani@tanipintar.id', style: AppTextStyles.bodySmall),
            const SizedBox(height: 24),

            // Sub-menu Profil
            _buildMenuItem(
              icon: Icons.edit,
              title: 'Edit Profil',
              onTap: () => _showSubMenuInfo(
                context, 
                'Edit Profil', 
                'Fitur edit profil pengguna sedang diperbarui.',
              ),
            ),
            _buildMenuItem(
              icon: Icons.language,
              title: 'Pengaturan Bahasa',
              onTap: () => _showSubMenuInfo(
                context, 
                'Bahasa', 
                'Bahasa default saat ini: Bahasa Indonesia (ID).',
              ),
            ),
            _buildMenuItem(
              icon: Icons.notifications,
              title: 'Peringatan Dini & Notifikasi',
              onTap: () => _showSubMenuInfo(
                context, 
                'Notifikasi', 
                'Peringatan dini penyakit tanaman aktif.',
              ),
            ),
            _buildMenuItem(
              icon: Icons.info_outline,
              title: 'Tentang Aplikasi',
              onTap: () => _showSubMenuInfo(
                context, 
                'Tentang Tani Pintar', 
                'Tani Pintar v1.0.1 - Smart Farming berbasis On-Device Machine Learning (Kelompok 7).',
              ),
            ),

            const SizedBox(height: 24),

            // Tombol Logout dengan konfirmasi
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text(
                'Keluar (Logout)', 
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon, 
    required String title, 
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: AppTextStyles.body),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  void _showSubMenuInfo(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<AuthProvider>().logout();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context, 
                AppRoutes.login, 
                (route) => false,
              );
            },
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}