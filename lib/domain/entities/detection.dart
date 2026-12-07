class Detection {
  final String id;
  final String diseaseName;
  final double confidence;
  final DateTime scannedAt;

  Detection({
    required this.id,
    required this.diseaseName,
    required this.confidence,
    required this.scannedAt,
  });
}