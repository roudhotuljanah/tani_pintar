import '../../data/models/detection_model.dart';
import '../../data/models/disease_model.dart';
import '../../data/sources/disease_catalog.dart';

/// Hasil penerjemahan label mentah model (labels.txt) menjadi info untuk UI.
class LabelInfo {
  final String plant; // 'Padi' / 'Cabai' / '' bila tidak diketahui
  final String name; // nama yang ditampilkan
  final String? catalogId; // id di DiseaseCatalog (d001...)
  final bool isHealthy;
  final bool isNonLeaf;

  const LabelInfo({
    required this.plant,
    required this.name,
    this.catalogId,
    this.isHealthy = false,
    this.isNonLeaf = false,
  });
}

class LabelMapper {
  LabelMapper._();

  /// Label model BARU (hasil notebook latih ulang) -> katalog aplikasi.
  static const Map<String, LabelInfo> _known = {
    'padi_hawar_daun_bakteri': LabelInfo(
      plant: 'Padi',
      name: 'Bercak Daun Bakteri',
      catalogId: 'd001',
    ),
    'padi_bercak_cokelat': LabelInfo(
      plant: 'Padi',
      name: 'Bercak Daun Cokelat',
      catalogId: 'd002',
    ),
    'padi_blast': LabelInfo(
      plant: 'Padi',
      name: 'Blast Padi',
      catalogId: 'd003',
    ),
    'padi_sehat': LabelInfo(plant: 'Padi', name: 'Daun Sehat', isHealthy: true),
    'cabai_bercak_daun': LabelInfo(
      plant: 'Cabai',
      name: 'Bercak Daun Cercospora',
      catalogId: 'd004',
    ),
    'cabai_antraknosa': LabelInfo(
      plant: 'Cabai',
      name: 'Antraknosa / Busuk Buah',
      catalogId: 'd005',
    ),
    'cabai_sehat': LabelInfo(
      plant: 'Cabai',
      name: 'Daun Sehat',
      isHealthy: true,
    ),
  };

  static LabelInfo resolve(String rawLabel) {
    final key = rawLabel.trim().toLowerCase();

    final known = _known[key];
    if (known != null) return known;

    if (key.contains('bukan_daun') ||
        key.contains('not_leaf') ||
        key == 'background' ||
        key == 'unknown') {
      return const LabelInfo(plant: '', name: 'Bukan daun', isNonLeaf: true);
    }

    String plant = '';
    String rest = key;
    if (key.startsWith('padi_')) {
      plant = 'Padi';
      rest = key.substring(5);
    } else if (key.startsWith('cabai_')) {
      plant = 'Cabai';
      rest = key.substring(6);
    }

    final healthy = rest == 'sehat' || rest == 'normal' || rest == 'healthy';
    if (healthy) {
      return LabelInfo(plant: plant, name: 'Daun Sehat', isHealthy: true);
    }

    return LabelInfo(plant: plant, name: _pretty(rest));
  }

  static String _pretty(String s) {
    return s
        .split('_')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  /// Cari data penyakit di katalog untuk sebuah hasil deteksi.
  static DiseaseModel? catalogFor(DetectionModel d) {
    if (d.isHealthy) return null;
    for (final item in DiseaseCatalog.all) {
      if (item.diseaseId == d.diseaseId) return item;
    }
    for (final item in DiseaseCatalog.all) {
      if (item.diseaseName.toLowerCase() == d.diseaseName.toLowerCase()) {
        return item;
      }
    }
    return null;
  }
}
