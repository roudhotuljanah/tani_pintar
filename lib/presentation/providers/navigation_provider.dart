import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes/app_routes.dart';

/// Menyimpan tab aktif pada cangkang utama (Home / Riwayat / Ensik / Profil).
class NavigationProvider extends ChangeNotifier {
  int _index = 0;
  int get index => _index;

  void setIndex(int i) {
    if (_index == i) return;
    _index = i;
    notifyListeners();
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
  context.read<NavigationProvider>().setIndex(index);
}
