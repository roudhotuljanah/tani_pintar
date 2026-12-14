import 'dart:convert';

class DetectionModel {
  final String detectionId; // id lokal (dipakai juga sebagai localId di server)
  final String? serverId; // id record di PocketBase (null = belum terkirim)
  final String userId;
  final String diseaseId; // id katalog (d001...) atau '' bila tidak ada
  final String diseaseName;
  final String plantName; // 'Padi' / 'Cabai' / ''
  final double confidence;
  final String imagePath; // file di perangkat ('' bila hanya ada di server)
  final String imageUrl; // alamat foto di server ('' bila belum ada)
  final DateTime scannedAt;
  final bool isHealthy;
  final String rawLabel;
  final String? notes;
  final bool synced; // true = server sudah sama dengan data lokal

  DetectionModel({
    required this.detectionId,
    required this.userId,
    required this.diseaseId,
    required this.diseaseName,
    required this.confidence,
    required this.imagePath,
    required this.scannedAt,
    this.serverId,
    this.imageUrl = '',
    this.plantName = '',
    this.isHealthy = false,
    this.rawLabel = '',
    this.notes,
    this.synced = false,
  });

  /// Sumber gambar yang bisa ditampilkan: file lokal dulu, lalu alamat server.
  String get displayImage => imagePath.isNotEmpty ? imagePath : imageUrl;

  DetectionModel copyWith({
    String? serverId,
    String? imagePath,
    String? imageUrl,
    String? notes,
    bool? synced,
  }) {
    return DetectionModel(
      detectionId: detectionId,
      serverId: serverId ?? this.serverId,
      userId: userId,
      diseaseId: diseaseId,
      diseaseName: diseaseName,
      plantName: plantName,
      confidence: confidence,
      imagePath: imagePath ?? this.imagePath,
      imageUrl: imageUrl ?? this.imageUrl,
      scannedAt: scannedAt,
      isHealthy: isHealthy,
      rawLabel: rawLabel,
      notes: notes ?? this.notes,
      synced: synced ?? this.synced,
    );
  }

  /// Untuk tabel SQLite (kolom `deleted` diatur terpisah oleh DatabaseHelper).
  Map<String, dynamic> toMap() => {
        'detectionId': detectionId,
        'serverId': serverId,
        'userId': userId,
        'diseaseId': diseaseId,
        'diseaseName': diseaseName,
        'plantName': plantName,
        'confidence': confidence,
        'imagePath': imagePath,
        'imageUrl': imageUrl,
        'scannedAt': scannedAt.toIso8601String(),
        'isHealthy': isHealthy ? 1 : 0,
        'rawLabel': rawLabel,
        'notes': notes,
        'synced': synced ? 1 : 0,
        'deleted': 0,
      };

  factory DetectionModel.fromMap(Map<String, dynamic> map) => DetectionModel(
        detectionId: map['detectionId'] ?? '',
        serverId: (map['serverId'] == null || '${map['serverId']}'.isEmpty)
            ? null
            : '${map['serverId']}',
        userId: map['userId'] ?? '',
        diseaseId: map['diseaseId'] ?? '',
        diseaseName: map['diseaseName'] ?? '',
        plantName: map['plantName'] ?? '',
        confidence: (map['confidence'] ?? 0).toDouble(),
        imagePath: map['imagePath'] ?? '',
        imageUrl: map['imageUrl'] ?? '',
        scannedAt: DateTime.tryParse('${map['scannedAt']}') ?? DateTime.now(),
        isHealthy: map['isHealthy'] == 1 || map['isHealthy'] == true,
        rawLabel: map['rawLabel'] ?? '',
        notes: map['notes'],
        synced: map['synced'] == 1 || map['synced'] == true,
      );

  String toJson() => jsonEncode(toMap());
}
