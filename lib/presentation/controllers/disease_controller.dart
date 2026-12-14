import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/datasources/disease_remote_datasource.dart';
import '../../data/datasources/pocketbase_client.dart';
import '../../data/models/disease_model.dart';
import '../../data/sources/disease_catalog.dart';

/// Asal data ensiklopedia yang sedang ditampilkan.
enum DiseaseSource { bawaan, cache, server }

/// Pengganti DiseaseProvider.
class DiseaseController extends GetxController {
  DiseaseController({DiseaseRemoteDataSource? remote})
      : _remote = remote ?? DiseaseRemoteDataSource();

  static const _kCache = 'diseases_cache';

  final DiseaseRemoteDataSource _remote;

  final diseases = <DiseaseModel>[].obs;
  final source = DiseaseSource.bawaan.obs;
  final isLoading = false.obs;
  final error = RxnString();
  final searchQuery = ''.obs;
  final selectedCategory = 'Semua'.obs;

  @override
  void onInit() {
    super.onInit();
    diseases.assignAll(DiseaseCatalog.all);
  }

  String get sourceLabel {
    switch (source.value) {
      case DiseaseSource.server:
        return 'Data terbaru dari server';
      case DiseaseSource.cache:
        return 'Data tersimpan (offline)';
      case DiseaseSource.bawaan:
        return 'Data bawaan aplikasi (offline)';
    }
  }

  /// Fitur tambahan: search + filter kategori.
  List<DiseaseModel> get filteredDiseases {
    final q = searchQuery.value.trim().toLowerCase();
    final cat = selectedCategory.value;
    return diseases.where((d) {
      final matchQuery = q.isEmpty ||
          d.diseaseName.toLowerCase().contains(q) ||
          d.plantName.toLowerCase().contains(q) ||
          d.symptoms.toLowerCase().contains(q);
      final matchCategory = cat == 'Semua' || d.plantName == cat;
      return matchQuery && matchCategory;
    }).toList();
  }

  List<String> get categories {
    final set = <String>{'Semua'};
    for (final d in diseases) {
      if (d.plantName.isNotEmpty) set.add(d.plantName);
    }
    return set.toList();
  }

  void setSearchQuery(String q) => searchQuery.value = q;
  void setCategory(String c) => selectedCategory.value = c;

  DiseaseModel? findById(String id) {
    if (id.isEmpty) return null;
    for (final d in diseases) {
      if (d.diseaseId == id) return d;
    }
    return null;
  }

  /// Muat dari server. Bila gagal, pakai cache; bila belum ada, data bawaan.
  Future<void> load() async {
    if (isLoading.value) return;
    isLoading.value = true;
    error.value = null;

    if (source.value == DiseaseSource.bawaan) {
      await _loadCache();
    }

    try {
      final fresh = await _remote.fetchAll();
      if (fresh.isNotEmpty) {
        diseases.assignAll(fresh);
        source.value = DiseaseSource.server;
        await _saveCache(fresh);
      } else {
        error.value = 'Server belum berisi data penyakit.';
      }
    } on ApiException catch (e) {
      error.value = e.message;
    } catch (e) {
      debugPrint('Load diseases error: $e');
      error.value = 'Gagal memuat data penyakit.';
    }

    isLoading.value = false;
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
        diseases.assignAll(list);
        source.value = DiseaseSource.cache;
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
