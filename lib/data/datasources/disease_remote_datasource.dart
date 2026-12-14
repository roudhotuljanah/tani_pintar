import '../models/disease_model.dart';
import 'pocketbase_client.dart';

/// Membaca ensiklopedia dari koleksi `diseases` dan `recommendations`.
class DiseaseRemoteDataSource {
  DiseaseRemoteDataSource([PocketBaseClient? api])
      : _api = api ?? PocketBaseClient.instance;

  final PocketBaseClient _api;

  Future<List<DiseaseModel>> fetchAll() async {
    final diseases = await _api.listAll('diseases', sort: 'plantName,diseaseName');
    final recs = await _api.listAll('recommendations');

    final byDisease = <String, List<Map<String, dynamic>>>{};
    for (final r in recs) {
      final code = (r['diseaseCode'] ?? '').toString();
      byDisease.putIfAbsent(code, () => []).add(r);
    }

    return diseases.map((d) {
      final code = (d['code'] ?? '').toString();
      final image = (d['image'] ?? '').toString();
      return DiseaseModel.fromRecord(
        d,
        byDisease[code] ?? const [],
        imageUrl: image.isEmpty
            ? null
            : _api.fileUrl('diseases', (d['id'] ?? '').toString(), image),
      );
    }).toList();
  }
}
