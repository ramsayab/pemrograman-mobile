import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/pengumuman.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'cache_client.dart';

class PengumumanApi {
  PengumumanApi({http.Client? client})
      : _client = client ?? CacheClient(ApiClient());

  final http.Client _client;

  Uri _uri() =>
      Uri.parse('${apiUrl.replaceFirst(RegExp(r'/+$'), '')}/pengumuman');

  Future<List<Pengumuman>> daftar() async {
    final response = await _client.get(_uri()).timeout(batasWaktu);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException.dariRespons(response);
    }
    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((item) => Pengumuman.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  void close() => _client.close();
}
