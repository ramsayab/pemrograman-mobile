import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/kategori.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'cache_client.dart';

class KategoriApi {
  KategoriApi({http.Client? client})
      : _client = client ?? CacheClient(ApiClient());

  final http.Client _client;

  Uri _uri(String path) =>
      Uri.parse('${apiUrl.replaceFirst(RegExp(r'/+$'), '')}$path');

  Future<List<Kategori>> daftar() async {
    final response = await _client.get(_uri('/kategori')).timeout(batasWaktu);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException.dariRespons(response);
    }
    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((item) => Kategori.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  void close() => _client.close();
}
