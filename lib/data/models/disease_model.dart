class DiseaseModel {
  final String diseaseId;
  final String plantName;
  final String diseaseName;
  final String scientificName;
  final String symptoms;
  final String cause;
  final String? imageUrl;
  final String prevention;
  final List<RecommendationModel> recommendations;

  DiseaseModel({
    required this.diseaseId,
    required this.plantName,
    required this.diseaseName,
    required this.scientificName,
    required this.symptoms,
    required this.cause,
    this.imageUrl,
    this.prevention = '',
    this.recommendations = const [],
  });

  /// Lokasi foto di aset. Taruh foto bernama <diseaseId>.jpg (mis. d001.jpg)
  /// di folder assets/images/. Bila file tidak ada, layar menampilkan ilustrasi daun.
  String get imageAsset => imageUrl ?? 'assets/images/$diseaseId.jpg';

  /// Jenis infeksi untuk label kecil di kartu.
  String get infectionType {
    final c = '$cause $scientificName'.toLowerCase();
    if (c.contains('jamur')) return 'Infeksi jamur';
    if (c.contains('bakteri')) return 'Infeksi bakteri';
    if (c.contains('virus')) return 'Infeksi virus';
    return 'Penyakit tanaman';
  }

  String get preventionText => prevention.isNotEmpty
      ? prevention
      : 'Gunakan bibit sehat, jaga sirkulasi udara, hindari kelembapan berlebih, dan bersihkan sisa tanaman bergejala.';

  /// Dari data PocketBase (koleksi diseases + recommendations).
  factory DiseaseModel.fromRecord(
    Map<String, dynamic> r,
    List<Map<String, dynamic>> recs, {
    String? imageUrl,
  }) {
    final code = (r['code'] ?? '').toString();
    return DiseaseModel(
      diseaseId: code,
      plantName: (r['plantName'] ?? '').toString(),
      diseaseName: (r['diseaseName'] ?? '').toString(),
      scientificName: (r['scientificName'] ?? '').toString(),
      symptoms: (r['symptoms'] ?? '').toString(),
      cause: (r['cause'] ?? '').toString(),
      prevention: (r['prevention'] ?? '').toString(),
      imageUrl: imageUrl,
      recommendations: recs
          .map((x) => RecommendationModel(
                recommendationId: (x['code'] ?? x['id'] ?? '').toString(),
                diseaseId: code,
                type: (x['type'] ?? '').toString(),
                description: (x['description'] ?? '').toString(),
                severity: (x['severity'] ?? '').toString(),
              ))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
    'diseaseId': diseaseId,
    'plantName': plantName,
    'diseaseName': diseaseName,
    'scientificName': scientificName,
    'symptoms': symptoms,
    'cause': cause,
    'imageUrl': imageUrl,
    'prevention': prevention,
    'recommendations': recommendations.map((r) => r.toMap()).toList(),
  };

  factory DiseaseModel.fromMap(Map<String, dynamic> map) => DiseaseModel(
    diseaseId: map['diseaseId'] ?? '',
    plantName: map['plantName'] ?? '',
    diseaseName: map['diseaseName'] ?? '',
    scientificName: map['scientificName'] ?? '',
    symptoms: map['symptoms'] ?? '',
    cause: map['cause'] ?? '',
    imageUrl: map['imageUrl'],
    prevention: map['prevention'] ?? '',
    recommendations: (map['recommendations'] as List? ?? [])
        .map((r) => RecommendationModel.fromMap(r))
        .toList(),
  );
}

class RecommendationModel {
  final String recommendationId;
  final String diseaseId;
  final String type;
  final String description;
  final String severity;

  RecommendationModel({
    required this.recommendationId,
    required this.diseaseId,
    required this.type,
    required this.description,
    required this.severity,
  });

  Map<String, dynamic> toMap() => {
    'recommendationId': recommendationId,
    'diseaseId': diseaseId,
    'type': type,
    'description': description,
    'severity': severity,
  };

  factory RecommendationModel.fromMap(Map<String, dynamic> map) =>
      RecommendationModel(
        recommendationId: map['recommendationId'] ?? '',
        diseaseId: map['diseaseId'] ?? '',
        type: map['type'] ?? 'organik',
        description: map['description'] ?? '',
        severity: map['severity'] ?? 'sedang',
      );
}
