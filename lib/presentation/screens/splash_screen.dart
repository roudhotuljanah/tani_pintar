import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../controllers/auth_controller.dart';
import '../controllers/disease_controller.dart';

/// Layar pembuka: memulihkan sesi login lalu menuju Home atau Login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final auth = Get.find<AuthController>();
    final diseases = Get.find<DiseaseController>();

    unawaited(diseases.load()); // ensiklopedia dimuat di latar belakang

    final results = await Future.wait<dynamic>([
      auth.restoreSession(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;

    final loggedIn = results.first == true;
    Navigator.of(context)
        .pushReplacementNamed(loggedIn ? AppRoutes.home : AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.header,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 104,
                height: 104,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.eco_outlined,
                    color: Colors.white, size: 58),
              ),
              const SizedBox(height: 22),
              const Text(
                'TANI PINTAR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Kenali penyakit. Rawat lebih tepat.',
                style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 13.5),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                    strokeWidth: 2.6, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
