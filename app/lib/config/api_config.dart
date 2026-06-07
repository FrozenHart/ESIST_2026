/// Configuration for the backend connection described in `README.md`.
///
/// The app talks to the cloud through an [ApiClient] (see `lib/data/remote/`).
/// Until a real backend exists, [useMockApi] keeps an in-memory simulated cloud
/// so the full sync flow (PENDING → SYNCED, image upload/download) is observable.
/// Flip [useMockApi] to `false` and point [baseUrl] at the server to go live.
class ApiConfig {
  const ApiConfig._();

  /// Base URL of the backend. Endpoints (see README §Backend Connection):
  /// - `POST /sync/push`
  /// - `GET  /sync/pull`
  /// - `POST /records/:recordId/image`
  static const String baseUrl = 'https://api.precision-livestock.example';

  /// When true the app uses `MockApiClient` instead of hitting [baseUrl].
  /// Default `true` because no backend is deployed yet.
  static const bool useMockApi = true;

  /// Datasets requested on `GET /sync/pull` (README §Sync Flow step 2).
  static const List<String> pullDatasets = ['users', 'farms', 'cows', 'records'];
}
