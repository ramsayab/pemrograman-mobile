import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/config/api_config.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/services/api_client.dart';
import 'package:tabungku/services/token_storage.dart';
import 'package:tabungku/state/sesi.dart';

void main() {
  late MemoryTokenStorage storage;

  setUp(() async {
    cacheStore = MemoryCacheStore();
    storage = MemoryTokenStorage();
    penyimpanToken = storage;
    await simpanSesi(
      'access-lama',
      'refresh-lama',
      const Pengguna(
        id: 4,
        nama: 'Ani',
        email: 'ani@contoh.id',
        targetHarian: 20000,
      ),
    );
  });

  tearDown(() async {
    await hapusSesi();
    penyimpanToken = const SecureTokenStorage();
  });

  test(
    '401 memicu refresh lalu mengulang request dengan access token baru',
    () async {
      var jumlahRequestData = 0;
      var jumlahRefresh = 0;
      final inner = MockClient((request) async {
        if (request.url.path == '/auth/refresh') {
          jumlahRefresh++;
          expect(jsonDecode(request.body), {'refresh_token': 'refresh-lama'});
          return http.Response(
            jsonEncode({
              'access_token': 'access-baru',
              'refresh_token': 'refresh-baru',
              'token_type': 'bearer',
            }),
            200,
          );
        }
        jumlahRequestData++;
        if (request.headers['authorization'] == 'Bearer access-lama') {
          return http.Response('{"detail":"expired"}', 401);
        }
        expect(request.headers['authorization'], 'Bearer access-baru');
        return http.Response('{"ok":true}', 200);
      });
      final client = ApiClient(inner);

      final response = await client.get(Uri.parse('$apiUrl/kegiatan'));

      expect(response.statusCode, 200);
      expect(jumlahRequestData, 2);
      expect(jumlahRefresh, 1);
      expect(accessToken, 'access-baru');
      expect(refreshToken, 'refresh-baru');
      expect(await storage.baca(kunciRefreshToken), 'refresh-baru');
      client.close();
    },
  );

  test('refresh ditolak menghapus sesi', () async {
    final inner = MockClient((request) async {
      if (request.url.path == '/auth/refresh') {
        return http.Response('{"detail":"refresh tidak valid"}', 401);
      }
      return http.Response('{"detail":"expired"}', 401);
    });
    final client = ApiClient(inner);

    final response = await client.get(Uri.parse('$apiUrl/kegiatan'));

    expect(response.statusCode, 401);
    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(pengguna.value, isNull);
    expect(await storage.baca(kunciToken), isNull);
    client.close();
  });

  test('server tidak tersedia saat refresh tidak menghapus sesi', () async {
    final inner = MockClient((request) async {
      if (request.url.path == '/auth/refresh') {
        throw http.ClientException('server tidak tersedia');
      }
      return http.Response('{"detail":"expired"}', 401);
    });
    final client = ApiClient(inner);

    final response = await client.get(Uri.parse('$apiUrl/kegiatan'));

    expect(response.statusCode, 401);
    expect(accessToken, 'access-lama');
    expect(refreshToken, 'refresh-lama');
    expect(pengguna.value?.nama, 'Ani');
    client.close();
  });

  test('beberapa 401 bersamaan hanya meminta satu refresh', () async {
    final jawabanRefresh = Completer<http.Response>();
    var jumlahRefresh = 0;
    var jumlahRequestDenganTokenBaru = 0;
    final inner = MockClient((request) async {
      if (request.url.path == '/auth/refresh') {
        jumlahRefresh++;
        return jawabanRefresh.future;
      }
      if (request.headers['authorization'] == 'Bearer access-lama') {
        return http.Response('{"detail":"expired"}', 401);
      }
      jumlahRequestDenganTokenBaru++;
      return http.Response('{"ok":true}', 200);
    });
    final client = ApiClient(inner);

    final requestA = client.get(Uri.parse('$apiUrl/laporan/harian'));
    final requestB = client.get(Uri.parse('$apiUrl/laporan/rentang'));
    final requestC = client.get(Uri.parse('$apiUrl/users/me'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(jumlahRefresh, 1);

    jawabanRefresh.complete(
      http.Response(
        jsonEncode({
          'access_token': 'access-baru',
          'refresh_token': 'refresh-baru',
          'token_type': 'bearer',
        }),
        200,
      ),
    );
    final responses = await Future.wait([requestA, requestB, requestC]);

    expect(responses.map((response) => response.statusCode), [200, 200, 200]);
    expect(jumlahRefresh, 1);
    expect(jumlahRequestDenganTokenBaru, 3);
    client.close();
  });

  test('401 dari endpoint login tidak memicu refresh', () async {
    var jumlahRefresh = 0;
    final inner = MockClient((request) async {
      if (request.url.path == '/auth/refresh') jumlahRefresh++;
      return http.Response('{"detail":"login gagal"}', 401);
    });
    final client = ApiClient(inner);

    final response = await client.post(Uri.parse('$apiUrl/auth/login'));

    expect(response.statusCode, 401);
    expect(jumlahRefresh, 0);
    expect(accessToken, 'access-lama');
    client.close();
  });
}
