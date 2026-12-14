import 'pocketbase_client.dart';

/// Umpan balik "hasil benar / salah" ke koleksi `feedback`.
class FeedbackRemoteDataSource {
  FeedbackRemoteDataSource([PocketBaseClient? api])
      : _api = api ?? PocketBaseClient.instance;

  final PocketBaseClient _api;

  Future<void> submit({
    required String userId,
    required String detectionServerId,
    required bool isCorrect,
    String comment = '',
  }) async {
    await _api.create('feedback', {
      'user': userId,
      'detection': detectionServerId,
      'isCorrect': isCorrect,
      'comment': comment.trim(),
    });
  }
}
