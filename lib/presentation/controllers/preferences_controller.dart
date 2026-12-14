import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/datasources/pocketbase_client.dart';

class GardenInfo {
  final String name;
  final String location;
  final String area;
  final String mainCrop;

  const GardenInfo({
    this.name = 'Kebun Utama',
    this.location = '',
    this.area = '',
    this.mainCrop = '',
  });
}

/// Pengaturan lokal (pengganti PreferencesProvider).
class PreferencesController extends GetxController {
  static const _kSaved = 'saved_guides';
  static const _kNotif = 'notif_on';
  static const _kCrop = 'scan_crop';
  static const _kGName = 'garden_name';
  static const _kGLoc = 'garden_location';
  static const _kGArea = 'garden_area';
  static const _kGCrop = 'garden_crop';
  static const _kServer = 'server_url';

  final saved = <String>{}.obs; // RxSet
  final notificationsOn = true.obs;
  final scanCrop = 'Cabai'.obs;
  final garden = const GardenInfo().obs;
  final serverUrl = PocketBaseClient.defaultBaseUrl.obs;

  Set<String> get savedIds => Set.unmodifiable(saved);
  bool isSaved(String diseaseId) => saved.contains(diseaseId);

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      saved
        ..clear()
        ..addAll(p.getStringList(_kSaved) ?? const []);
      notificationsOn.value = p.getBool(_kNotif) ?? true;
      scanCrop.value = p.getString(_kCrop) ?? 'Cabai';
      serverUrl.value = p.getString(_kServer) ?? PocketBaseClient.defaultBaseUrl;
      PocketBaseClient.instance.baseUrl = serverUrl.value;
      garden.value = GardenInfo(
        name: p.getString(_kGName) ?? 'Kebun Utama',
        location: p.getString(_kGLoc) ?? '',
        area: p.getString(_kGArea) ?? '',
        mainCrop: p.getString(_kGCrop) ?? '',
      );
    } catch (e) {
      debugPrint('Preferences load error: $e');
    }
  }

  Future<void> toggleSaved(String diseaseId) async {
    if (!saved.add(diseaseId)) {
      saved.remove(diseaseId);
    }
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_kSaved, saved.toList());
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  Future<void> setNotifications(bool value) async {
    notificationsOn.value = value;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kNotif, value);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  Future<void> setScanCrop(String crop) async {
    scanCrop.value = crop;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kCrop, crop);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  Future<void> updateGarden(GardenInfo info) async {
    garden.value = info;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kGName, info.name);
      await p.setString(_kGLoc, info.location);
      await p.setString(_kGArea, info.area);
      await p.setString(_kGCrop, info.mainCrop);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  /// Ubah alamat server PocketBase (mis. http://192.168.1.10:8090).
  Future<void> setServerUrl(String url) async {
    var clean = url.trim();
    if (clean.isEmpty) clean = PocketBaseClient.defaultBaseUrl;
    if (!clean.startsWith('http://') && !clean.startsWith('https://')) {
      clean = 'http://$clean';
    }
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    serverUrl.value = clean;
    PocketBaseClient.instance.baseUrl = clean;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kServer, clean);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }
}
