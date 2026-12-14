import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/detection_controller.dart';
import '../../controllers/navigation_controller.dart';
import '../../controllers/preferences_controller.dart';
import '../../widgets/server_settings_dialog.dart';
import '../../widgets/ui_kit.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu perlu masuk lagi untuk melihat riwayat scan.',
      confirmLabel: 'Keluar',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    final navigator = Navigator.of(context);
    final nav = Get.find<NavigationController>();
    final detection = Get.find<DetectionController>();
    await Get.find<AuthController>().logout();
    detection.clear();
    nav.setIndex(0);
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  void _openAccountSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _AccountSheet(),
    );
  }

  Future<void> _editGarden(BuildContext context) async {
    final prefs = Get.find<PreferencesController>();
    final g = prefs.garden.value;
    final name = TextEditingController(text: g.name);
    final loc = TextEditingController(text: g.location);
    final area = TextEditingController(text: g.area);
    final crop = TextEditingController(text: g.mainCrop);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah data kebun', style: Tx.h2),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: appInput(
                  hint: 'Nama kebun',
                  icon: Icons.landscape_outlined,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: loc,
                decoration: appInput(
                  hint: 'Lokasi (mis. Malang, Jawa Timur)',
                  icon: Icons.place_outlined,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: area,
                decoration: appInput(
                  hint: 'Luas lahan (mis. 0,5 hektare)',
                  icon: Icons.square_foot_outlined,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: crop,
                decoration: appInput(
                  hint: 'Tanaman utama (mis. Cabai merah)',
                  icon: Icons.spa_outlined,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Simpan',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (saved == true) {
      await prefs.updateGarden(
        GardenInfo(
          name: name.text.trim().isEmpty ? 'Kebun Utama' : name.text.trim(),
          location: loc.text.trim(),
          area: area.text.trim(),
          mainCrop: crop.text.trim(),
        ),
      );
    }
    name.dispose();
    loc.dispose();
    area.dispose();
    crop.dispose();
  }

  void _notificationDialog(BuildContext context) {
    final prefs = Get.find<PreferencesController>();
    showDialog<void>(
      context: context,
      builder: (ctx) => Obx(
        () => AlertDialog(
          title: const Text('Notifikasi', style: Tx.h2),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pengingat pantau ulang', style: Tx.label),
                value: prefs.notificationsOn.value,
                onChanged: (v) => prefs.setNotifications(v),
              ),
              const SizedBox(height: 4),
              const Text(
                'Menampilkan penanda di beranda dan daftar pengingat di halaman Peringatan. Aplikasi belum mengirim notifikasi ke layar kunci.',
                style: Tx.small,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  void _languageDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bahasa', style: Tx.h2),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.radio_button_checked,
                color: AppColors.primary,
              ),
              title: Text('Indonesia'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: false,
              leading: Icon(Icons.radio_button_unchecked),
              title: Text('English'),
              subtitle: Text('Segera hadir'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _helpSheet(BuildContext context) {
    const faqs = <(String, String)>[
      (
        'Bagaimana cara scan yang baik?',
        'Ambil foto satu daun dari dekat, cahaya cukup, dan latar sederhana. Pilih jenis tanaman (Cabai atau Padi) di layar scan.',
      ),
      (
        'Seberapa akurat hasilnya?',
        'Hasil adalah perkiraan awal dari model AI di perangkat. Angka keyakinan membantu menilai, tetapi bukan diagnosis pasti.',
      ),
      (
        'Kenapa foto saya ditolak?',
        'Foto ditolak bila model kurang yakin atau objek tidak terlihat seperti daun padi/cabai. Coba foto ulang lebih dekat dan jelas.',
      ),
      (
        'Di mana data saya disimpan?',
        'Akun dan riwayat scan tersimpan di server dan disalin ke perangkat ini, sehingga riwayat tetap bisa dibuka saat offline dan akan disinkronkan saat tersambung.',
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            const Text('Pusat bantuan', style: Tx.h2),
            const SizedBox(height: 12),
            for (final f in faqs)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                title: Text(f.$1, style: Tx.h3),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(f.$2, style: Tx.body)],
              ),
          ],
        ),
      ),
    );
  }

  void _extensionSheet(BuildContext context) {
    final user = Get.find<AuthController>().user;
    final latest = Get.find<DetectionController>().latest;
    final garden = Get.find<PreferencesController>().garden.value;

    final message = StringBuffer()
      ..writeln('Selamat ${_greeting()}, saya ${user?.name ?? 'petani'}.')
      ..writeln(
        'Saya ingin berkonsultasi tentang tanaman${garden.location.isEmpty ? '' : ' di ${garden.location}'}.',
      );
    if (latest != null) {
      message
        ..writeln(
          'Hasil scan terakhir (${Fmt.dateShort(latest.scannedAt)}): ${latest.plantName.isEmpty ? '' : '${latest.plantName} - '}${latest.diseaseName}, keyakinan AI ${(latest.confidence * 100).round()}%.',
        )
        ..writeln('Mohon arahan pemeriksaan dan penanganannya. Terima kasih.');
    } else {
      message.writeln('Mohon arahan perawatan tanaman. Terima kasih.');
    }
    final text = message.toString();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hubungi penyuluh', style: Tx.h2),
            const SizedBox(height: 8),
            const Text(
              'Hubungi Penyuluh Pertanian Lapangan (PPL) atau dinas pertanian setempat. Salin pesan di bawah dan kirim lewat WhatsApp atau SMS.',
              style: Tx.body,
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.ink,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Salin Pesan',
              icon: Icons.copy_rounded,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  showSnack(context, 'Pesan disalin.');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'pagi';
    if (h < 15) return 'siang';
    if (h < 18) return 'sore';
    return 'malam';
  }

  @override
  Widget build(BuildContext context) => Obx(() => _buildContent(context));

  Widget _buildContent(BuildContext context) {
    final user = Get.find<AuthController>().user;
    final prefs = Get.find<PreferencesController>();
    final g = prefs.garden.value;
    final name = user?.name ?? 'Pengguna';

    return Column(
      children: [
        GreenHeader(
          title: 'Profil Saya',
          actions: [
            HeaderIconButton(
              icon: Icons.settings_outlined,
              label: 'Pengaturan akun',
              onTap: () => _openAccountSheet(context),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.mint,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        Fmt.initials(name),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Tx.h2,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '-',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Tx.small,
                          ),
                          if (user != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Petani mitra sejak ${Fmt.monthYear(user.createdAt)}',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCEBDD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.spa_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            g.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Tx.h3,
                          ),
                        ),
                        InkWell(
                          onTap: () => _editGarden(context),
                          borderRadius: BorderRadius.circular(8),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Text(
                              'Ubah',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      g.location.isEmpty ? 'Lokasi belum diatur' : g.location,
                      style: Tx.small,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _GardenStat(
                            label: 'Luas lahan',
                            value: g.area.isEmpty ? '-' : g.area,
                          ),
                        ),
                        Expanded(
                          child: _GardenStat(
                            label: 'Tanaman utama',
                            value: g.mainCrop.isEmpty ? '-' : g.mainCrop,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text('Akun & preferensi', style: Tx.h2),
              const SizedBox(height: 10),
              _MenuGroup(
                children: [
                  _MenuRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Data akun',
                    onTap: () => _openAccountSheet(context),
                  ),
                  _MenuRow(
                    icon: Icons.notifications_none_rounded,
                    label: 'Notifikasi',
                    trailing: prefs.notificationsOn.value ? 'Aktif' : 'Nonaktif',
                    onTap: () => _notificationDialog(context),
                  ),
                  _MenuRow(
                    icon: Icons.language_rounded,
                    label: 'Bahasa',
                    trailing: 'Indonesia',
                    onTap: () => _languageDialog(context),
                    last: true,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text('Kami siap membantu', style: Tx.h2),
              const SizedBox(height: 10),
              _MenuGroup(
                children: [
                  _MenuRow(
                    icon: Icons.help_outline_rounded,
                    label: 'Pusat bantuan',
                    onTap: () => _helpSheet(context),
                  ),
                  _MenuRow(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Hubungi penyuluh',
                    onTap: () => _extensionSheet(context),
                    last: true,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.roseText,
                  size: 20,
                ),
                label: const Text(
                  'Keluar dari akun',
                  style: TextStyle(
                    color: AppColors.roseText,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(54),
                  side: const BorderSide(color: AppColors.divider),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text('TANI PINTAR · Versi 1.0.0', style: Tx.small),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GardenStat extends StatelessWidget {
  final String label;
  final String value;
  const _GardenStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Tx.small),
        const SizedBox(height: 2),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Tx.h3),
      ],
    );
  }
}

class _MenuGroup extends StatelessWidget {
  final List<Widget> children;
  const _MenuGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;
  final bool last;

  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(label, style: Tx.label.copyWith(fontSize: 14.5)),
                ),
                if (trailing != null) ...[
                  Text(trailing!, style: Tx.small),
                  const SizedBox(width: 6),
                ],
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
        if (!last)
          const Divider(height: 1, indent: 52, color: AppColors.divider),
      ],
    );
  }
}

class _AccountSheet extends StatefulWidget {
  const _AccountSheet();

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  late final TextEditingController _name;
  final _oldPass = TextEditingController();
  final _newPass = TextEditingController();
  String? _message;
  bool _isError = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: Get.find<AuthController>().user?.name ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _oldPass.dispose();
    _newPass.dispose();
    super.dispose();
  }

  void _setMessage(String text, {required bool error}) {
    setState(() {
      _message = text;
      _isError = error;
      _busy = false;
    });
  }

  Future<void> _saveName() async {
    setState(() => _busy = true);
    final err = await Get.find<AuthController>().updateName(_name.text);
    if (!mounted) return;
    _setMessage(err ?? 'Nama berhasil disimpan.', error: err != null);
  }

  Future<void> _changePassword() async {
    setState(() => _busy = true);
    final err = await Get.find<AuthController>().changePassword(
      _oldPass.text,
      _newPass.text,
    );
    if (!mounted) return;
    if (err == null) {
      _oldPass.clear();
      _newPass.clear();
    }
    _setMessage(err ?? 'Kata sandi berhasil diganti.', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Data akun', style: Tx.h2),
            const SizedBox(height: 14),
            const Text('Email', style: Tx.label),
            const SizedBox(height: 6),
            Obx(() => Text(
              Get.find<AuthController>().user?.email ?? '-',
              style: Tx.body,
            )),
            const SizedBox(height: 14),
            const Text('Nama', style: Tx.label),
            const SizedBox(height: 6),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: appInput(
                hint: 'Nama lengkap',
                icon: Icons.person_outline,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _busy ? null : _saveName,
                child: const Text('Simpan nama'),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Ganti kata sandi', style: Tx.label),
            const SizedBox(height: 6),
            TextField(
              controller: _oldPass,
              obscureText: true,
              decoration: appInput(
                hint: 'Kata sandi lama',
                icon: Icons.lock_outline_rounded,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _newPass,
              obscureText: true,
              decoration: appInput(
                hint: 'Kata sandi baru (min. 8 karakter)',
                icon: Icons.lock_reset_rounded,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _busy ? null : _changePassword,
                child: const Text('Ganti kata sandi'),
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                style: TextStyle(
                  color: _isError ? AppColors.roseText : AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
