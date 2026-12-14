import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/datasources/disease_remote_datasource.dart';
import '../../data/datasources/pocketbase_client.dart';
import '../../data/models/disease_model.dart';
import '../../data/sources/disease_catalog.dart';

/// Asal data ensiklopedia yang sedang ditampilkan.
enum DiseaseSource { bawaan, cache, server }

class DiseaseProvider extends ChangeNotifier {
  DiseaseProvider({DiseaseRemoteDataSource? remote})
      : _remote = remote ?? DiseaseRemoteDataSource();

  static const _kCache = 'diseases_cache';

  final DiseaseRemoteDataSource _remote;

  // Awalnya data bawaan aplikasi, lalu diganti data server / cache.
  List<DiseaseModel> _diseases = List.of(DiseaseCatalog.all);
  DiseaseSource _source = DiseaseSource.bawaan;
  bool _isLoading = false;
  String? _error;

  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  List<DiseaseModel> get diseases => _diseases;
  DiseaseSource get source => _source;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  String get sourceLabel {
    switch (_source) {
      case DiseaseSource.server:
        return 'Data terbaru dari server';
      case DiseaseSource.cache:
        return 'Data tersimpan (offline)';
      case DiseaseSource.bawaan:
        return 'Data bawaan aplikasi (offline)';
    }
  }

  List<DiseaseModel> get filteredDiseases {
    final q = _searchQuery.trim().toLowerCase();
    return _diseases.where((d) {
      final matchQuery = q.isEmpty ||
          d.diseaseName.toLowerCase().contains(q) ||
          d.plantName.toLowerCase().contains(q) ||
          d.symptoms.toLowerCase().contains(q);
      final matchCategory =
          _selectedCategory == 'Semua' || d.plantName == _selectedCategory;
      return matchQuery && matchCategory;
    }).toList();
  }

  List<String> get categories {
    final set = <String>{'Semua'};
    for (final d in _diseases) {
      if (d.plantName.isNotEmpty) set.add(d.plantName);
    }
    return set.toList();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setCategory(String c) {
    _selectedCategory = c;
    notifyListeners();
  }

  DiseaseModel? findById(String id) {
    if (id.isEmpty) return null;
    for (final d in _diseases) {
      if (d.diseaseId == id) return d;
    }
    return null;
  }

  /// Muat dari server. Bila gagal, pakai cache; bila belum ada cache, data bawaan.
  Future<void> load() async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    // tampilkan cache lebih dulu agar layar tidak kosong
    if (_source == DiseaseSource.bawaan) {
      await _loadCache();
    }

    try {
      final fresh = await _remote.fetchAll();
      if (fresh.isNotEmpty) {
        _diseases = fresh;
        _source = DiseaseSource.server;
        await _saveCache(fresh);
      } else {
        _error = 'Server belum berisi data penyakit.';
      }
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      debugPrint('Load diseases error: $e');
      _error = 'Gagal memuat data penyakit.';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadCache() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_kCache);
      if (raw == null) return;
      final list = (jsonDecode(raw) as List)
          .map((e) => DiseaseModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (list.isNotEmpty) {
        _diseases = list;
        _source = DiseaseSource.cache;
      }
    } catch (e) {
      debugPrint('Load diseases cache error: $e');
    }
  }

  Future<void> _saveCache(List<DiseaseModel> list) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(
        _kCache,
        jsonEncode(list.map((d) => d.toMap()).toList()),
      );
    } catch (e) {
      debugPrint('Save diseases cache error: $e');
    }
  }
}
