import 'package:flutter/material.dart';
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

/// Pengaturan lokal: panduan tersimpan, notifikasi, tanaman scan, data kebun.
class PreferencesProvider extends ChangeNotifier {
  static const _kSaved = 'saved_guides';
  static const _kNotif = 'notif_on';
  static const _kCrop = 'scan_crop';
  static const _kGName = 'garden_name';
  static const _kGLoc = 'garden_location';
  static const _kGArea = 'garden_area';
  static const _kGCrop = 'garden_crop';
  static const _kServer = 'server_url';

  final Set<String> _saved = {};
  bool _notificationsOn = true;
  String _scanCrop = 'Cabai';
  GardenInfo _garden = const GardenInfo();
  String _serverUrl = PocketBaseClient.defaultBaseUrl;

  PreferencesProvider() {
    _load();
  }

  Set<String> get savedIds => Set.unmodifiable(_saved);
  bool get notificationsOn => _notificationsOn;
  String get scanCrop => _scanCrop;
  GardenInfo get garden => _garden;
  String get serverUrl => _serverUrl;

  bool isSaved(String diseaseId) => _saved.contains(diseaseId);

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _saved
        ..clear()
        ..addAll(p.getStringList(_kSaved) ?? const []);
      _notificationsOn = p.getBool(_kNotif) ?? true;
      _scanCrop = p.getString(_kCrop) ?? 'Cabai';
      _serverUrl = p.getString(_kServer) ?? PocketBaseClient.defaultBaseUrl;
      PocketBaseClient.instance.baseUrl = _serverUrl;
      _garden = GardenInfo(
        name: p.getString(_kGName) ?? 'Kebun Utama',
        location: p.getString(_kGLoc) ?? '',
        area: p.getString(_kGArea) ?? '',
        mainCrop: p.getString(_kGCrop) ?? '',
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Preferences load error: $e');
    }
  }

  Future<void> toggleSaved(String diseaseId) async {
    if (!_saved.add(diseaseId)) {
      _saved.remove(diseaseId);
    }
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_kSaved, _saved.toList());
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  Future<void> setNotifications(bool value) async {
    _notificationsOn = value;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kNotif, value);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  Future<void> setScanCrop(String crop) async {
    _scanCrop = crop;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kCrop, crop);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }

  Future<void> updateGarden(GardenInfo info) async {
    _garden = info;
    notifyListeners();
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
    _serverUrl = clean;
    PocketBaseClient.instance.baseUrl = clean;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kServer, clean);
    } catch (e) {
      debugPrint('Preferences save error: $e');
    }
  }
}
