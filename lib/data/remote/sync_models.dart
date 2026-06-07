/// A single database/cloud row, keyed by column name.
typedef Row = Map<String, Object?>;

/// Body of `POST /sync/push` — the PENDING rows grouped by dataset
/// (README §Sync Flow step 1).
class SyncPushRequest {
  final Map<String, List<Row>> datasets;
  const SyncPushRequest({required this.datasets});

  Map<String, dynamic> toJson() => {'datasets': datasets};
}

/// Response of `POST /sync/push`.
class SyncPushResponse {
  final bool ok;
  final int serverTime;
  const SyncPushResponse({required this.ok, required this.serverTime});

  factory SyncPushResponse.fromJson(Map<String, dynamic> json) => SyncPushResponse(
        ok: json['ok'] == true,
        serverTime: (json['serverTime'] as num?)?.toInt() ?? 0,
      );
}

/// Response of `GET /sync/pull?since=..&datasets=..` — rows changed since `since`,
/// grouped by dataset (README §Sync Flow step 2).
class SyncPullResponse {
  final Map<String, List<Row>> datasets;
  final int serverTime;
  const SyncPullResponse({required this.datasets, required this.serverTime});

  factory SyncPullResponse.fromJson(Map<String, dynamic> json) {
    final raw = (json['datasets'] as Map?) ?? const {};
    final parsed = <String, List<Row>>{};
    raw.forEach((key, value) {
      parsed[key as String] = ((value as List?) ?? const [])
          .map((e) => Row.from(e as Map))
          .toList();
    });
    return SyncPullResponse(
      datasets: parsed,
      serverTime: (json['serverTime'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Response of `POST /records/:recordId/image` (README §Image Sync).
class ImageUploadResponse {
  final String imageKey;
  const ImageUploadResponse({required this.imageKey});

  factory ImageUploadResponse.fromJson(Map<String, dynamic> json) =>
      ImageUploadResponse(imageKey: (json['image_key'] as String?) ?? '');
}
