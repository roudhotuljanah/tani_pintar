class AppConstants {
  AppConstants._();

  static const String appName = 'Tani Pintar';
  static const String appTagline = 'Smart Farming Assistant';
  static const String appVersion = '1.0.0';
  static const String modelPath = 'assets/models/plant_disease_model.tflite';
  static const String labelsPath = 'assets/labels/disease_labels.txt';
  static const int inputSize = 224;
  static const double confidenceThreshold = 0.70;
  static const String dbName = 'tani_pintar.db';
  static const int dbVersion = 1;
  static const String tableDetections = 'detections';
  static const String tableDiseases = 'diseases';
}