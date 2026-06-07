import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'api_client.dart';
import 'sync_models.dart';

/// Real [ApiClient] over HTTP against the endpoints in README §Backend Connection.
/// Built for when a backend is deployed; `ApiConfig.useMockApi` selects it.
class HttpApiClient implements ApiClient {
  final String baseUrl;
  final http.Client _http;

  HttpApiClient(this.baseUrl, {http.Client? client})
      : _http = client ?? http.Client();

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/sync/push'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(request.toJson()),
    );
    if (response.statusCode >= 400) {
      throw HttpException('push failed: ${response.statusCode}');
    }
    return SyncPushResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<SyncPullResponse> pull({
    required int since,
    required List<String> datasets,
  }) async {
    final uri = Uri.parse('$baseUrl/sync/pull').replace(queryParameters: {
      'since': '$since',
      'datasets': datasets.join(','),
    });
    final response = await _http.get(uri);
    if (response.statusCode >= 400) {
      throw HttpException('pull failed: ${response.statusCode}');
    }
    return SyncPullResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<ImageUploadResponse> uploadImage(String recordId, String imagePath) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/records/$recordId/image'),
    )..files.add(await http.MultipartFile.fromPath('image', imagePath));
    final streamed = await _http.send(request);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode >= 400) {
      throw HttpException('image upload failed: ${response.statusCode}');
    }
    return ImageUploadResponse.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<String> downloadImage(String downloadUrl) async {
    final response = await _http.get(Uri.parse(downloadUrl));
    if (response.statusCode >= 400) {
      throw HttpException('image download failed: ${response.statusCode}');
    }
    final fileName = p.basename(Uri.parse(downloadUrl).path);
    final file = File(p.join(Directory.systemTemp.path, fileName));
    await file.writeAsBytes(response.bodyBytes);
    return file.path;
  }
}
