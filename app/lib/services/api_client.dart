import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<Map<String, dynamic>> pushSync(Map<String, dynamic> payload) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/sync/push'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Sync push failed: ${response.statusCode}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> pullSync({
    required String since,
    String datasets = 'users,farms,cows,records',
    int limit = 200,
  }) async {
    final url = Uri.parse(
      '$baseUrl/sync/pull?since=$since&limit=$limit&datasets=$datasets',
    );

    final response = await _client.get(url);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Sync pull failed: ${response.statusCode}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> uploadRecordImage({
    required String recordId,
    required File file,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/records/$recordId/image'),
    );
    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Upload failed: ${response.statusCode}');
    }

    return jsonDecode(body) as Map<String, dynamic>;
  }
}
