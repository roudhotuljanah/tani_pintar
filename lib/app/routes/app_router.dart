import 'package:flutter/material.dart';

import '../../data/models/disease_model.dart';
import '../../presentation/screens/auth/login_screen.dart';
import '../../presentation/screens/auth/register_screen.dart';
import '../../presentation/screens/encyclopedia/disease_detail_screen.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/scan/recommendation_screen.dart';
import '../../presentation/screens/splash_screen.dart';
import '../../presentation/screens/scan/result_screen.dart';
import '../../presentation/screens/scan/scan_screen.dart';
import 'app_routes.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );

      case AppRoutes.login:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case AppRoutes.register:
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );

      // Tab Riwayat / Ensiklopedia / Profil berada di dalam HomeScreen.
      case AppRoutes.home:
      case AppRoutes.history:
      case AppRoutes.encyclopedia:
      case AppRoutes.profile:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );

      case AppRoutes.scan:
        return MaterialPageRoute(
          builder: (_) => const ScanScreen(),
          settings: settings,
        );

      case AppRoutes.result:
        return MaterialPageRoute(
          builder: (_) => const ResultScreen(),
          settings: settings,
        );

      case AppRoutes.recommendation:
        return MaterialPageRoute(
          builder: (_) => const RecommendationScreen(),
          settings: settings,
        );

      case AppRoutes.diseaseDetail:
        return MaterialPageRoute(
          builder: (_) => DiseaseDetailScreen(
            disease: settings.arguments is DiseaseModel
                ? settings.arguments as DiseaseModel
                : null,
          ),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('Halaman tidak ditemukan: ${settings.name}'),
            ),
          ),
        );
    }
  }
}
