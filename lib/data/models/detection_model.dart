import 'dart:convert';

class DetectionModel {
  final String detectionId;
  final String userId;
  final String diseaseId;
  final String diseaseName;
  final double confidence;
  final String imagePath;
  final DateTime scannedAt;
  final String? notes;
  final bool synced;

  DetectionModel({
    required this.detectionId,
    required this.userId,
    required this.diseaseId,
    required this.diseaseName,
    required this.confidence,
    required this.imagePath,
    required this.scannedAt,
    this.notes,
    this.synced = false,
  });

  Map<String, dynamic> toMap() => {
    'detectionId': detectionId,
    'userId': userId,
    'diseaseId': diseaseId,
    'diseaseName': diseaseName,
    'confidence': confidence,
    'imagePath': imagePath,
    'scannedAt': scannedAt.toIso8601String(),
    'notes': notes,
    'synced': synced ? 1 : 0,
  };

  factory DetectionModel.fromMap(Map<String, dynamic> map) => DetectionModel(
    detectionId: map['detectionId'] ?? '',
    userId: map['userId'] ?? '',
    diseaseId: map['diseaseId'] ?? '',
    diseaseName: map['diseaseName'] ?? '',
    confidence: (map['confidence'] ?? 0).toDouble(),
    imagePath: map['imagePath'] ?? '',
    scannedAt: DateTime.parse(map['scannedAt']),
    notes: map['notes'],
    synced: map['synced'] == 1,
  );

  String toJson() => jsonEncode(toMap());
}