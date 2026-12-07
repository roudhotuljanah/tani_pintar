import 'package:flutter/material.dart';
import '../../data/models/disease_model.dart';
import '../../data/sources/disease_catalog.dart';

class DiseaseProvider extends ChangeNotifier {
  final List<DiseaseModel> _diseases = DiseaseCatalog.all;

  String _searchQuery = '';
  String _selectedCategory = 'Semua';

  List<DiseaseModel> get diseases => _diseases;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  List<DiseaseModel> get filteredDiseases {
    return _diseases.where((d) {
      final matchQuery = _searchQuery.isEmpty ||
          d.diseaseName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          d.plantName.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchCategory =
          _selectedCategory == 'Semua' || d.plantName == _selectedCategory;
      return matchQuery && matchCategory;
    }).toList();
  }

  List<String> get categories {
    final set = <String>{'Semua'};
    for (final d in _diseases) {
      set.add(d.plantName);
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
    try {
      return _diseases.firstWhere((d) => d.diseaseId == id);
    } catch (_) {
      return null;
    }
  }
}