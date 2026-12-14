import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';

/// Menyimpan tab aktif pada cangkang utama (Home / Riwayat / Ensik / Profil).
class NavigationController extends GetxController {
  final index = 0.obs;

  void setIndex(int i) {
    if (index.value == i) return;
    index.value = i;
  }
}

/// Pindah tab dari layar mana pun.
/// 0 Home, 1 Scan (layar penuh), 2 Riwayat, 3 Ensiklopedia, 4 Profil.
void navigateToTab(BuildContext context, int index) {
  final navigator = Navigator.of(context);
  navigator.popUntil((route) => route.isFirst);
  if (index == 1) {
    navigator.pushNamed(AppRoutes.scan);
    return;
  }
  Get.find<NavigationController>().setIndex(index);
}
