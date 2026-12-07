class DiseaseModel {
  final String diseaseId;
  final String plantName;
  final String diseaseName;
  final String scientificName;
  final String symptoms;
  final String cause;
  final String? imageUrl;
  final List<RecommendationModel> recommendations;

  DiseaseModel({
    required this.diseaseId,
    required this.plantName,
    required this.diseaseName,
    required this.scientificName,
    required this.symptoms,
    required this.cause,
    this.imageUrl,
    this.recommendations = const [],
  });

  Map<String, dynamic> toMap() => {
    'diseaseId': diseaseId,
    'plantName': plantName,
    'diseaseName': diseaseName,
    'scientificName': scientificName,
    'symptoms': symptoms,
    'cause': cause,
    'imageUrl': imageUrl,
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