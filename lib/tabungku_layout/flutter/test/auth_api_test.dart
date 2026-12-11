import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/models/pengguna.dart';
import 'package:tabungku/data/cache_store.dart';
import 'package:tabungku/services/api_client.dart';
import 'package:tabungku/services/api_exception.dart';
import 'package:tabungku/services/auth_api.dart';
import 'package:tabungku/services/token_storage.dart';
import 'package:tabungku/state/sesi.dart';

const _profil = {
  'id': 7,
  'nama': 'Budi',
  'email': 'budi@contoh.id',
  'target_harian': 20000,
};

void main() {
  late MemoryTokenStorage storage;

  setUp(() {
    cacheStore = MemoryCacheStore();
    storage = MemoryTokenStorage();
    penyimpanToken = storage;
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
  });

  tearDown(() {
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    penyimpanToken = const SecureTokenStorage();
  });

  test('login mengirim form dan menyimpan token serta profil', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/auth/login') {
        expect(request.method, 'POST');
        expect(
          request.headers['content-type'],
          contains('application/x-www-form-urlencoded'),
        );
        expect(Uri.splitQueryString(request.body), {
          'username': 'budi@contoh.id',
          'password': 'rahasia123',
        });
        return http.Response(
          jsonEncode({
            'access_token': 'token-budi',
            'refresh_token': 'refresh-budi',
          }),
          200,
        );
      }
      expect(request.url.path, '/users/me');
      expect(request.headers['authorization'], 'Bearer token-budi');
      return http.Response(jsonEncode(_profil), 200);
    });
    final auth = AuthApi(client: client);

    final hasil = await auth.masuk('budi@contoh.id', 'rahasia123');

    expect(hasil.nama, 'Budi');
    expect(accessToken, 'token-budi');
    expect(refreshToken, 'refresh-budi');
    expect(pengguna.value?.email, 'budi@contoh.id');
    expect(await storage.baca(kunciToken), 'token-budi');
    expect(await storage.baca(kunciRefreshToken), 'refresh-budi');
    expect(jsonDecode((await storage.baca(kunciPengguna))!)['nama'], 'Budi');
    auth.close();
  });

  test('login salah tidak menyimpan sesi', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({'detail': 'Email atau password salah'}),
        401,
      ),
    );
    final auth = AuthApi(client: client);

    await expectLater(
      auth.masuk('budi@contoh.id', 'salah'),
      throwsA(isA<ApiException>()),
    );
    expect(await storage.baca(kunciToken), isNull);
    expect(accessToken, isNull);
    auth.close();
  });

  test(
    'ubahTarget memakai PATCH users/me dan memperbarui profil tersimpan',
    () async {
      await simpanSesi('access', 'refresh', Pengguna.fromJson(_profil));
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/users/me');
        expect(request.headers['authorization'], 'Bearer access');
        expect(jsonDecode(request.body), {'target_harian': 500000});
        return http.Response(
          jsonEncode({..._profil, 'target_harian': 500000}),
          200,
        );
      });
      final updated = await AuthApi(client: client).ubahTarget(500000);
      expect(updated.targetHarian, 500000);
      expect(pengguna.value?.targetHarian, 500000);
      expect(
        jsonDecode((await storage.baca(kunciPengguna))!)['target_harian'],
        500000,
      );
      client.close();
    },
  );

  test('muatSesi memulihkan profil dan token dari storage', () async {
    await storage.tulis(kunciToken, 'token-tersimpan');
    await storage.tulis(kunciRefreshToken, 'refresh-tersimpan');
    await storage.tulis(kunciPengguna, jsonEncode(_profil));

    await muatSesi();

    expect(accessToken, 'token-tersimpan');
    expect(refreshToken, 'refresh-tersimpan');
    expect(pengguna.value?.nama, 'Budi');
  });

  test('ApiClient menambahkan header Bearer', () async {
    accessToken = 'token-uji';
    final inner = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer token-uji');
      return http.Response('{}', 200);
    });
    final client = ApiClient(inner);

    await client.get(Uri.parse('http://contoh.test/health'));

    client.close();
  });

  test('hapusSesi mengosongkan storage dan status login', () async {
    await simpanSesi(
      'token-logout',
      'refresh-logout',
      const Pengguna(
        id: 7,
        nama: 'Budi',
        email: 'budi@contoh.id',
        targetHarian: 20000,
      ),
    );

    await hapusSesi();

    expect(await storage.baca(kunciToken), isNull);
    expect(await storage.baca(kunciRefreshToken), isNull);
    expect(await storage.baca(kunciPengguna), isNull);
    expect(accessToken, isNull);
    expect(refreshToken, isNull);
    expect(pengguna.value, isNull);
  });
}
