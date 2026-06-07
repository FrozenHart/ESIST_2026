import 'sync_models.dart';

/// The dedicated API client layer for all network calls (README §Backend Connection).
/// Implemented by [HttpApiClient] (real backend) and `MockApiClient` (in-memory cloud
/// used until a backend is deployed). The UI never talks to this directly — only the
/// [SyncService] does.
abstract class ApiClient {
  /// `POST /sync/push` — upload locally-pending rows.
  Future<SyncPushResponse> push(SyncPushRequest request);

  /// `GET /sync/pull?since=<since>&datasets=<datasets>` — fetch cloud updates.
  Future<SyncPullResponse> pull({
    required int since,
    required List<String> datasets,
  });

  /// `POST /records/:recordId/image` — upload a captured image, returns its `image_key`.
  Future<ImageUploadResponse> uploadImage(String recordId, String imagePath);

  /// Downloads an image from a `download_url` and returns the saved local file path.
  Future<String> downloadImage(String downloadUrl);
}
