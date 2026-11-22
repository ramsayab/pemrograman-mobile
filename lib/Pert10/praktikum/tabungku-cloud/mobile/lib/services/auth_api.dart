import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/pengguna.dart';
import '../state/sesi.dart';
import 'api_client.dart';
import 'api_exception.dart';

class AuthApi {
  AuthApi({http.Client? client}) : _client = client ?? ApiClient();

  final http.Client _client;

  Uri _uri(String path) =>
      Uri.parse('${apiUrl.replaceFirst(RegExp(r'/+$'), '')}$path');

  http.Response _cek(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException.dariRespons(response);
    }
    return response;
  }

  Future<Pengguna> daftar({
    required String nama,
    required String email,
    required String password,
  }) async {
    final response = _cek(
      await _client
          .post(
            _uri('/auth/register'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nama': nama,
              'email': email,
              'password': password,
            }),
          )
          .timeout(batasWaktu),
    );
    return Pengguna.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Pengguna> masuk(String email, String password) async {
    final response = _cek(
      await _client
          .post(
            _uri('/auth/login'),
            body: {'username': email, 'password': password},
          )
          .timeout(batasWaktu),
    );
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final token = data['access_token'] as String;
    final tokenRefresh = data['refresh_token'] as String;
    final profilSaya = await profil(token);
    await simpanSesi(token, tokenRefresh, profilSaya);
    return profilSaya;
  }

  Future<Pengguna> profil(String token) async {
    final response = _cek(
      await _client
          .get(
            _uri('/users/me'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(batasWaktu),
    );
    return Pengguna.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  void close() => _client.close();
}
