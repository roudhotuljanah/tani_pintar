import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/bindings/initial_binding.dart';
import 'app/routes/app_router.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/services/ml_service.dart';
import 'data/datasources/pocketbase_client.dart';
import 'database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Alamat server harus sudah terpasang sebelum layar pembuka memulihkan sesi.
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('server_url');
    if (saved != null && saved.isNotEmpty) {
      PocketBaseClient.instance.baseUrl = saved;
    }
  } catch (e) {
    debugPrint('Gagal membaca alamat server: $e');
  }

  // Database lokal (cache) harus siap sebelum dipakai.
  try {
    await DatabaseHelper.instance.database;
  } catch (e, st) {
    debugPrint('DATABASE ERROR: $e\n$st');
  }

  // Model AI dimuat di latar belakang agar layar pertama langsung tampil.
  final mlService = MLService();
  mlService.loadModel().catchError((e) {
    debugPrint('Preload model gagal di startup: $e');
  });

  runApp(TaniPintarApp(mlService: mlService));
}

class TaniPintarApp extends StatelessWidget {
  final MLService mlService;

  const TaniPintarApp({super.key, required this.mlService});

  @override
  Widget build(BuildContext context) {
    // GetMaterialApp menggantikan MultiProvider + MaterialApp.
    // onGenerateRoute lama tetap dipakai, jadi navigasi tidak perlu diubah dulu.
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialBinding: InitialBinding(mlService),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.generateRoute,
    );
  }
}
