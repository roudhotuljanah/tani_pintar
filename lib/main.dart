import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'database_helper.dart';
import 'data/models/disease_model.dart';
import 'data/sources/disease_catalog.dart';
import 'presentation/screens/encyclopedia/disease_detail_screen.dart';

void main() {
  runApp(const TaniPintarApp());
}

const Color kPrimaryGreen = Color(0xFF2E7D32);
const Color kDarkGreen = Color(0xFF1B5E20);
const Color kBgColor = Color(0xFFF6F7F2);
const Color kLightGreenBg = Color(0xFFE8F5E9);

class TaniPintarApp extends StatelessWidget {
  const TaniPintarApp({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(AppController());
    return GetMaterialApp(
      title: 'Tani Pintar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: kBgColor,
        primaryColor: kPrimaryGreen,
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimaryGreen),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

// ==================== MODEL & CONTROLLER (GETX) ====================

class ScanRecord {
  String id;
  String title;
  String crop;
  String date;
  String status;
  bool isHealthy;
  String? imagePath;
  String imageUrl;

  ScanRecord({
    required this.id,
    required this.title,
    required this.crop,
    required this.date,
    required this.status,
    required this.isHealthy,
    this.imagePath,
    required this.imageUrl,
  });
}

class AppController extends GetxController {
  var fullName = ''.obs;
  var email = ''.obs;
  var location = ''.obs;
  var farmName = 'Kebun Cabai Utama'.obs;
  var farmArea = '0,5 hektare'.obs;
  var mainCrop = 'Cabai merah'.obs;

  var currentTab = 0.obs;
  var selectedCropForScan = 'Cabai'.obs;
  var capturedImage = Rxn<File>();

  var historyFilter = 'Semua'.obs;
  var historySearch = ''.obs;
  var ensikFilter = 'Semua'.obs;
  var ensikSearch = ''.obs;

  final ImagePicker _picker = ImagePicker();
  var historyList = <ScanRecord>[].obs;

  String get shortName {
    final trimmed = fullName.value.trim();
    if (trimmed.isEmpty) return 'Petani.';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return '${parts[0]}.';
    return '${parts[0]} ${parts[1]}.';
  }

  String get initials {
    final trimmed = fullName.value.trim();
    if (trimmed.isEmpty) return 'TP';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // === REGISTRASI KE SQLITE ===
  Future<void> registerUser(String nameInput, String emailInput, String locInput, String passInput) async {
    final cleanEmail = emailInput.trim().toLowerCase();
    
    await DatabaseHelper.instance.registerUser({
      'fullName': nameInput.trim(),
      'email': cleanEmail,
      'password': passInput,
      'location': locInput.trim(),
    });

    fullName.value = nameInput.trim();
    email.value = cleanEmail;
    location.value = locInput.trim();
    
    await _loadUserScans(cleanEmail);
    
    currentTab.value = 0;
    Get.offAll(() => const MainShell());
    Get.snackbar(
      'Pendaftaran Berhasil',
      'Selamat datang, $shortName',
      backgroundColor: kPrimaryGreen,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  // === LOGIN DARI SQLITE ===
  Future<bool> loginUser(String emailInput, String passInput) async {
    final user = await DatabaseHelper.instance.loginUser(emailInput, passInput);
    
    if (user != null) {
      final Map userData = user as Map; // Konversi agar tidak error Object?
      fullName.value = userData['fullName'] as String;
      email.value = userData['email'] as String;
      location.value = userData['location'] as String;
      
      await _loadUserScans(userData['email'] as String); 
      
      currentTab.value = 0;
      return true;
    }
    return false;
  }

  // === UBAH PROFIL ===
  Future<void> updateProfileData({
    required String newName,
    required String newEmail,
    required String newLocation,
    required String newFarmName,
    required String newArea,
    required String newCrop,
  }) async {
    final currentEmail = email.value;
    
    fullName.value = newName.trim();
    location.value = newLocation.trim();
    farmName.value = newFarmName.trim();
    farmArea.value = newArea.trim();
    mainCrop.value = newCrop.trim();

    await DatabaseHelper.instance.updateUser(currentEmail, {
      'fullName': fullName.value,
      'location': location.value,
    });
  }

  // === AMBIL GAMBAR & SIMPAN PERMANEN ===
  Future<void> pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      
      if (picked != null) {
        final directory = await getApplicationDocumentsDirectory();
        final String newId = DateTime.now().millisecondsSinceEpoch.toString();
        final String fileExtension = p.extension(picked.path); 
        final String permanentPath = p.join(directory.path, 'scan_$newId$fileExtension');
        
        final File permanentFile = await File(picked.path).copy(permanentPath);
        capturedImage.value = permanentFile;
        
        final String detectedName = selectedCropForScan.value == 'Padi'
            ? 'Blast Padi'
            : 'Bercak Daun Cercospora';

        final newRecord = ScanRecord(
          id: newId,
          title: detectedName,
          crop: selectedCropForScan.value,
          date: 'Hari ini · Baru saja',
          status: 'Perlu perawatan',
          isHealthy: false,
          imagePath: permanentFile.path, 
          imageUrl: '', 
        );
        
        historyList.insert(0, newRecord);

        await DatabaseHelper.instance.insertScan({
          'id': newId,
          'userEmail': email.value,
          'title': newRecord.title,
          'crop': newRecord.crop,
          'date': newRecord.date,
          'status': newRecord.status,
          'isHealthy': newRecord.isHealthy ? 1 : 0,
          'imagePath': newRecord.imagePath,
          'imageUrl': newRecord.imageUrl,
        });

        // Langsung arahkan ke halaman Hasil Deteksi (yang terhubung ke Ensiklopedia)
        Get.to(() => DetectionResultPage(record: newRecord));
      }
    } catch (e) {
      Get.snackbar('Gagal Menyimpan', 'Terjadi kesalahan saat mengakses kamera atau menyimpan gambar.');
    }
  }

  // === MUAT RIWAYAT DARI SQLITE ===
  Future<void> _loadUserScans(String userEmail) async {
    final scans = await DatabaseHelper.instance.getScansByUser(userEmail);
    
    historyList.value = scans.map((s) {
      final Map data = s as Map; // Konversi agar tidak error Object?
      return ScanRecord(
        id: data['id'] as String,
        title: data['title'] as String,
        crop: data['crop'] as String,
        date: data['date'] as String,
        status: data['status'] as String,
        isHealthy: data['isHealthy'] == 1,
        imagePath: data['imagePath'] as String?,
        imageUrl: (data['imageUrl'] as String?) ?? 'https://images.unsplash.com/photo-1591857177580-dc82b9ac4e1e?w=400',
      );
    }).toList();
  }
}

// ==================== 1. HALAMAN LOGIN ====================

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;

  void _handleLogin(AppController ctrl) async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    final success = await ctrl.loginUser(_emailCtrl.text, _passCtrl.text);
    setState(() => _isLoading = false);

    if (success) {
      Get.offAll(() => const MainShell());
    } else {
      Get.snackbar(
        'Gagal Masuk',
        'Email atau kata sandi salah, atau akun belum terdaftar.',
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    width: 72, height: 72,
                    decoration: const BoxDecoration(color: kPrimaryGreen, shape: BoxShape.circle),
                    child: const Icon(Icons.eco_outlined, color: Colors.white, size: 38),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('TANI PINTAR', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kPrimaryGreen, letterSpacing: 1.5)),
                const SizedBox(height: 4),
                Text('Kenali penyakit. Rawat lebih tepat.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                const SizedBox(height: 36),
                const Text('Selamat datang kembali', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E2923))),
                const SizedBox(height: 8),
                Text('Masuk untuk menjaga tanaman Anda tetap sehat dan produktif.', style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.4)),
                const SizedBox(height: 24),
                
                const Text('Email', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Email wajib diisi';
                    if (!GetUtils.isEmail(val.trim())) return 'Format email tidak valid';
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'Masukkan email Anda',
                    prefixIcon: const Icon(Icons.email_outlined),
                    filled: true, fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade300)),
                  ),
                ),
                const SizedBox(height: 18),
                
                const Text('Kata sandi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Kata sandi wajib diisi';
                    if (val.length < 6) return 'Minimal 6 karakter';
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'Masukkan kata sandi',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    filled: true, fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade300)),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: () {}, child: const Text('Lupa kata sandi?', style: TextStyle(color: kPrimaryGreen, fontWeight: FontWeight.w600))),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _isLoading ? null : () => _handleLogin(ctrl),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('MASUK', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('atau masuk dengan', style: TextStyle(color: Colors.grey.shade500, fontSize: 12))),
                    Expanded(child: Divider(color: Colors.grey.shade300)),
                  ],
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: kPrimaryGreen),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    backgroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Get.snackbar('Fitur', 'Gunakan "Daftar sekarang" atau masuk dengan akun terdaftar.');
                  },
                  icon: const Text('G', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kPrimaryGreen)),
                  label: const Text('Masuk dengan Google', style: TextStyle(color: kPrimaryGreen, fontWeight: FontWeight.w600, fontSize: 15)),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Belum punya akun? ', style: TextStyle(color: Colors.grey.shade600)),
                    GestureDetector(
                      onTap: () => Get.to(() => const RegisterPage()),
                      child: const Text('Daftar sekarang', style: TextStyle(color: kPrimaryGreen, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== 2. HALAMAN DAFTAR ====================

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _locCtrl = TextEditingController(text: 'Malang, Jawa Timur');
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0, foregroundColor: const Color(0xFF1E2923),
        title: const Text('Daftar Akun Baru', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Mulai bersama Tani Pintar', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E2923))),
                const SizedBox(height: 6),
                Text('Daftarkan diri Anda untuk memantau kesehatan tanaman.', style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
                const SizedBox(height: 24),
                
                const Text('Nama Lengkap', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameCtrl,
                  validator: (val) => (val == null || val.trim().isEmpty) ? 'Nama wajib diisi' : null,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Pak Budi Santoso', prefixIcon: const Icon(Icons.person_outline),
                    filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 16),
                
                const Text('Alamat Email', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Email wajib diisi';
                    if (!GetUtils.isEmail(val.trim())) return 'Format email tidak valid';
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'nama@email.com', prefixIcon: const Icon(Icons.email_outlined),
                    filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 16),
                
                const Text('Lokasi Kebun Saat Ini', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _locCtrl,
                  validator: (val) => (val == null || val.trim().isEmpty) ? 'Lokasi wajib diisi' : null,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Malang', prefixIcon: const Icon(Icons.location_on_outlined),
                    filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 16),
                
                const Text('Kata Sandi', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passCtrl,
                  obscureText: _obscure,
                  validator: (val) => (val == null || val.length < 6) ? 'Minimal 6 karakter' : null,
                  decoration: InputDecoration(
                    hintText: 'Minimal 6 karakter', prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => _obscure = !_obscure)),
                    filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 28),
                
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _isLoading ? null : () async {
                    if (_formKey.currentState!.validate()) {
                      setState(() => _isLoading = true);
                      await ctrl.registerUser(_nameCtrl.text, _emailCtrl.text, _locCtrl.text, _passCtrl.text);
                      setState(() => _isLoading = false);
                    }
                  },
                  child: _isLoading 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('DAFTAR SEKARANG', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== 3. NAVIGASI UTAMA ====================

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    final pages = [const HomeTab(), const ScanTab(), const HistoryTab(), const EncyclopediaTab(), const ProfileTab()];

    return Obx(() => Scaffold(
          body: pages[ctrl.currentTab.value],
          bottomNavigationBar: NavigationBar(
            selectedIndex: ctrl.currentTab.value,
            onDestinationSelected: (idx) => ctrl.currentTab.value = idx,
            backgroundColor: Colors.white, indicatorColor: kLightGreenBg,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: kPrimaryGreen), label: 'Home'),
              NavigationDestination(icon: Icon(Icons.crop_free_outlined), selectedIcon: Icon(Icons.crop_free, color: kPrimaryGreen), label: 'Scan'),
              NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history, color: kPrimaryGreen), label: 'Riwayat'),
              NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book, color: kPrimaryGreen), label: 'Ensik'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: kPrimaryGreen), label: 'Profil'),
            ],
          ),
        ));
  }
}

// ==================== 4. TAB BERANDA ====================

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity, padding: const EdgeInsets.fromLTRB(20, 56, 20, 28),
            decoration: const BoxDecoration(color: kPrimaryGreen),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('TANI PINTAR', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4), const Text('Selamat datang,', style: TextStyle(color: Colors.white, fontSize: 15)),
                      Obx(() => Text(ctrl.shortName, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
                  child: IconButton(icon: const Icon(Icons.notifications_none, color: Colors.white), onPressed: () {}),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))]),
                  child: Row(
                    children: [
                      Container(
                        width: 58, height: 58, decoration: const BoxDecoration(color: Color(0xFFFFF8E1), shape: BoxShape.circle),
                        child: const Icon(Icons.wb_sunny_outlined, color: Color(0xFFF57F17), size: 30),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Obx(() => Text(ctrl.location.value, style: TextStyle(color: Colors.grey.shade600, fontSize: 13))),
                            const SizedBox(height: 2),
                            const Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [Text('28°C', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)), SizedBox(width: 8), Text('Cerah', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500))]),
                            const SizedBox(height: 2), Text('Kelembapan 72% · Diperbarui 09.30', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Jaga kebun hari ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.35,
                  children: [
                    _QuickMenuCard(icon: Icons.crop_free, iconColor: kPrimaryGreen, bgColor: kLightGreenBg, label: 'Scan Tanaman', onTap: () => ctrl.currentTab.value = 1),
                    _QuickMenuCard(icon: Icons.history, iconColor: Colors.blue.shade700, bgColor: Colors.blue.shade50, label: 'Riwayat', onTap: () => ctrl.currentTab.value = 2),
                    _QuickMenuCard(icon: Icons.menu_book_outlined, iconColor: Colors.amber.shade800, bgColor: Colors.amber.shade50, label: 'Ensiklopedia', onTap: () => ctrl.currentTab.value = 3),
                    _QuickMenuCard(icon: Icons.notifications_active_outlined, iconColor: Colors.deepOrange.shade700, bgColor: Colors.deepOrange.shade50, label: 'Peringatan', onTap: () {}),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Scan terakhir', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(onPressed: () => ctrl.currentTab.value = 2, child: const Text('Lihat semua', style: TextStyle(color: kPrimaryGreen, fontWeight: FontWeight.w600))),
                  ],
                ),
                Obx(() {
                  if (ctrl.historyList.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(20), alignment: Alignment.center, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: const Text('Belum ada riwayat scan'),
                    );
                  }
                  final latest = ctrl.historyList.first;
                  return _HistoryItemCard(record: latest, onTap: () => Get.to(() => DetectionResultPage(record: latest)));
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMenuCard extends StatelessWidget {
  final IconData icon; final Color iconColor; final Color bgColor; final String label; final VoidCallback onTap;
  const _QuickMenuCard({required this.icon, required this.iconColor, required this.bgColor, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle), child: Icon(icon, color: iconColor)),
            const SizedBox(height: 10), Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

// ==================== 5. TAB SCAN TANAMAN ====================

class ScanTab extends StatelessWidget {
  const ScanTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return Scaffold(
      backgroundColor: const Color(0xFF0E1F14),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => ctrl.currentTab.value = 0),
                  const Text('Scan Tanaman', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.flash_off, color: Colors.white), onPressed: () {}),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Kenali dari sehelai daun', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4), const Text('Ambil foto dekat, jelas, dan cukup cahaya.', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 20),
              
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Obx(() {
                        if (ctrl.capturedImage.value != null) return Image.file(ctrl.capturedImage.value!, width: double.infinity, height: double.infinity, fit: BoxFit.cover);
                        return Container(color: Colors.black26, width: double.infinity, height: double.infinity); 
                      }),
                    ),
                    Container(margin: const EdgeInsets.all(28), decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.85), width: 2))),
                    Positioned(
                      bottom: 16,
                      child: Obx(() => PopupMenuButton<String>(
                            onSelected: (val) => ctrl.selectedCropForScan.value = val,
                            itemBuilder: (context) => [
                              const PopupMenuItem(value: 'Cabai', child: Text('Cabai')), const PopupMenuItem(value: 'Padi', child: Text('Padi')), const PopupMenuItem(value: 'Tomat', child: Text('Tomat')),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(20)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.spa_outlined, color: Colors.white, size: 16), const SizedBox(width: 6),
                                  Text(ctrl.selectedCropForScan.value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), const SizedBox(width: 4),
                                  const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
                                ],
                              ),
                            ),
                          )),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text('Posisikan daun di dalam kotak', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 4), const Text('Fokus pada satu daun yang menunjukkan gejala.', style: TextStyle(color: Colors.white60, fontSize: 12)),
              const SizedBox(height: 20),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      InkWell(
                        onTap: () => ctrl.pickImage(ImageSource.gallery), borderRadius: BorderRadius.circular(16),
                        child: Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.photo_library_outlined, color: Colors.white)),
                      ),
                      const SizedBox(height: 6), const Text('Galeri', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => ctrl.pickImage(ImageSource.camera),
                    child: Container(
                      width: 78, height: 78, padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                      child: Container(decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.eco_outlined, color: kPrimaryGreen, size: 34)),
                    ),
                  ),
                  Column(
                    children: [
                      InkWell(
                        onTap: () => ctrl.pickImage(ImageSource.camera), borderRadius: BorderRadius.circular(16),
                        child: Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.cameraswitch_outlined, color: Colors.white)),
                      ),
                      const SizedBox(height: 6), const Text('Balik', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== 6. HASIL DETEKSI ====================

class DetectionResultPage extends StatelessWidget {
  final ScanRecord record;
  const DetectionResultPage({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, title: const Text('Hasil Deteksi', style: TextStyle(fontWeight: FontWeight.bold))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: record.imagePath != null
                  ? Image.file(File(record.imagePath!), height: 210, width: double.infinity, fit: BoxFit.cover)
                  : Image.network(record.imageUrl, height: 210, width: double.infinity, fit: BoxFit.cover),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Obx(() => Text('${record.crop} · ${ctrl.farmName.value}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13))),
                Text(record.date, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(record.title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFFFF3CD), borderRadius: BorderRadius.circular(20)),
                  child: const Text('Perlu perhatian', style: TextStyle(color: Color(0xFF856404), fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Dugaan ${record.title.toLowerCase()} pada tanaman ${record.crop.toLowerCase()}.', style: TextStyle(color: Colors.grey.shade700, fontSize: 14)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: () {
                  final matchedDisease = DiseaseCatalog.findByName(record.title);
                  if (matchedDisease != null) {
                    Get.to(() => DiseaseDetailScreen(disease: matchedDisease));
                  } else {
                    Get.to(() => RecommendationPage(record: record));
                  }
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Lihat Detail & Penanganan (Ensiklopedia)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RecommendationPage extends StatelessWidget {
  final ScanRecord record;
  const RecommendationPage({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, title: const Text('Rekomendasi Perawatan', style: TextStyle(fontWeight: FontWeight.bold))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Langkah sederhana', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const _StepCard(number: '1', title: 'Pisahkan daun bergejala', desc: 'Pangkas daun yang parah dengan alat bersih.'),
            const _StepCard(number: '2', title: 'Kurangi kelembapan daun', desc: 'Siram pangkal tanaman pada pagi hari.'),
            const _StepCard(number: '3', title: 'Periksa obat', desc: 'Konsultasi penyuluh jika butuh kimiawi.'),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final String number; final String title; final String desc;
  const _StepCard({required this.number, required this.title, required this.desc});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 32, height: 32, alignment: Alignment.center, decoration: const BoxDecoration(color: kLightGreenBg, shape: BoxShape.circle), child: Text(number, style: const TextStyle(color: kPrimaryGreen, fontWeight: FontWeight.bold))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)), const SizedBox(height: 4), Text(desc, style: TextStyle(color: Colors.grey.shade700, fontSize: 13, height: 1.35))])),
        ],
      ),
    );
  }
}

// ==================== 7. TAB RIWAYAT ====================

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, title: const Text('Riwayat Scan', style: TextStyle(fontWeight: FontWeight.bold))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(() {
              if (ctrl.historyList.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Belum ada riwayat')));
              return Column(
                children: ctrl.historyList.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _HistoryItemCard(record: item, onTap: () => Get.to(() => DetectionResultPage(record: item))),
                )).toList(),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _HistoryItemCard extends StatelessWidget {
  final ScanRecord record; final VoidCallback onTap;
  const _HistoryItemCard({required this.record, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: record.imagePath != null
                  ? Image.file(File(record.imagePath!), width: 72, height: 72, fit: BoxFit.cover)
                  : Image.network(record.imageUrl, width: 72, height: 72, fit: BoxFit.cover),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(record.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4), Text('${record.crop} · ${record.date}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}


// ==================== 8. ENSIKLOPEDIA ====================

class EncyclopediaTab extends StatelessWidget {
  const EncyclopediaTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPrimaryGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Ensiklopedia Penyakit',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // 1. Kotak Pencarian
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: TextField(
              onChanged: (val) => ctrl.ensikSearch.value = val,
              decoration: InputDecoration(
                hintText: 'Cari penyakit atau tanaman (Padi/Cabai)...',
                prefixIcon: const Icon(Icons.search, color: kPrimaryGreen),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // 2. Filter Kategori Tanaman
          Obx(() => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: ['Semua', 'Padi', 'Cabai'].map((cat) {
                    final isSelected = ctrl.ensikFilter.value == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: kLightGreenBg,
                        labelStyle: TextStyle(
                          color: isSelected ? kPrimaryGreen : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) => ctrl.ensikFilter.value = cat,
                      ),
                    );
                  }).toList(),
                ),
              )),
          const SizedBox(height: 12),

          // 3. Daftar Penyakit dari DiseaseCatalog.all
          Expanded(
            child: Obx(() {
              final query = ctrl.ensikSearch.value.trim().toLowerCase();
              final filter = ctrl.ensikFilter.value;

              final filteredList = DiseaseCatalog.all.where((disease) {
                final matchCategory =
                    filter == 'Semua' || disease.plantName.toLowerCase() == filter.toLowerCase();
                final matchSearch = query.isEmpty ||
                    disease.diseaseName.toLowerCase().contains(query) ||
                    disease.plantName.toLowerCase().contains(query) ||
                    disease.scientificName.toLowerCase().contains(query);
                return matchCategory && matchSearch;
              }).toList();

              if (filteredList.isEmpty) {
                return const Center(
                  child: Text('Data penyakit tidak ditemukan.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: filteredList.length,
                itemBuilder: (context, index) {
                  final disease = filteredList[index];
                  return Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: kLightGreenBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.eco, color: kPrimaryGreen, size: 28),
                      ),
                      title: Text(
                        disease.diseaseName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '${disease.plantName} • ${disease.scientificName}',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: kPrimaryGreen),
                      onTap: () {
                        // Buka halaman detail penyakit & cara penanganannya!
                        Get.to(() => DiseaseDetailScreen(disease: disease));
                      },
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ==================== 9. TAB PROFIL ====================

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _showEditModal(BuildContext context, AppController ctrl) {
    final nameC = TextEditingController(text: ctrl.fullName.value);
    final emailC = TextEditingController(text: ctrl.email.value);
    final locC = TextEditingController(text: ctrl.location.value);
    final farmC = TextEditingController(text: ctrl.farmName.value);
    final areaC = TextEditingController(text: ctrl.farmArea.value);
    final cropC = TextEditingController(text: ctrl.mainCrop.value);

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Ubah Profil & Lokasi Kebun', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Nama Lengkap', border: OutlineInputBorder())), const SizedBox(height: 12),
              TextField(controller: locC, decoration: const InputDecoration(labelText: 'Lokasi', border: OutlineInputBorder())), const SizedBox(height: 12),
              TextField(controller: farmC, decoration: const InputDecoration(labelText: 'Nama Kebun', border: OutlineInputBorder())), const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(controller: areaC, decoration: const InputDecoration(labelText: 'Luas Lahan', border: OutlineInputBorder()))), const SizedBox(width: 12),
                Expanded(child: TextField(controller: cropC, decoration: const InputDecoration(labelText: 'Tanaman Utama', border: OutlineInputBorder()))),
              ]),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () {
                  ctrl.updateProfileData(newName: nameC.text, newEmail: emailC.text, newLocation: locC.text, newFarmName: farmC.text, newArea: areaC.text, newCrop: cropC.text);
                  Navigator.pop(ctx);
                  Get.snackbar('Berhasil Diperbarui', 'Data profil dan lokasi kebun telah disimpan.');
                },
                child: const Text('SIMPAN PERUBAHAN', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kPrimaryGreen, foregroundColor: Colors.white, title: const Text('Profil Saya', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => _showEditModal(context, ctrl))],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  Obx(() => Container(width: 64, height: 64, alignment: Alignment.center, decoration: const BoxDecoration(color: kLightGreenBg, shape: BoxShape.circle), child: Text(ctrl.initials, style: const TextStyle(color: kPrimaryGreen, fontSize: 22, fontWeight: FontWeight.bold)))),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Obx(() => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ctrl.fullName.value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 4),
                            Text(ctrl.email.value, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                          ],
                        )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: kLightGreenBg, borderRadius: BorderRadius.circular(20)),
              child: Obx(() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(children: [const Icon(Icons.spa_outlined, color: kPrimaryGreen), const SizedBox(width: 8), Text(ctrl.farmName.value, style: const TextStyle(color: kDarkGreen, fontSize: 17, fontWeight: FontWeight.bold))]),
                          GestureDetector(onTap: () => _showEditModal(context, ctrl), child: const Text('Ubah', style: TextStyle(color: kPrimaryGreen, fontWeight: FontWeight.bold, fontSize: 14))),
                        ],
                      ),
                      const SizedBox(height: 6), Text(ctrl.location.value, style: const TextStyle(color: kPrimaryGreen, fontSize: 13)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Luas lahan', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)), const SizedBox(height: 2), Text(ctrl.farmArea.value, style: const TextStyle(color: kDarkGreen, fontWeight: FontWeight.bold, fontSize: 15))])),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Tanaman utama', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)), const SizedBox(height: 2), Text(ctrl.mainCrop.value, style: const TextStyle(color: kDarkGreen, fontWeight: FontWeight.bold, fontSize: 15))])),
                        ],
                      ),
                    ],
                  )),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15), backgroundColor: Colors.white, side: BorderSide(color: Colors.red.shade200), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                onPressed: () => Get.offAll(() => const LoginPage()), icon: Icon(Icons.logout, color: Colors.red.shade700),
                label: Text('Keluar dari akun', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}