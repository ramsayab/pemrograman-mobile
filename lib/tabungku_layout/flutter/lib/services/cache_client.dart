import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/cache_store.dart';
import '../state/sesi.dart';
import '../state/offline_state.dart';

/// Network-first client; only GET responses with status 200 enter the cache.
class CacheClient extends http.BaseClient {
  CacheClient(this._inner, {CacheStore? store, int? Function()? accountId})
    : _store = store ?? cacheStore,
      _accountId = accountId ?? (() => pengguna.value?.id);
  final http.Client _inner;
  final CacheStore _store;
  final int? Function() _accountId;
  String _key(int accountId, Uri url) => '$accountId|$url';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final isGet = request.method.toUpperCase() == 'GET';
    final userId = _accountId();
    // Never use a shared anonymous cache for the first /users/me request
    // during login, before the authenticated profile has been stored.
    if (!isGet || userId == null) return _inner.send(request);
    final key = _key(userId, request.url);
    http.StreamedResponse response;
    try {
      response = await _inner.send(request);
    } catch (_) {
      if (!isGet) rethrow;
      final saved = await _store.baca(key);
      if (saved == null) rethrow;
      statusOffline.value = saved.waktu;
      final bytes = utf8.encode(saved.body);
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        200,
        contentLength: bytes.length,
        request: request,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (!isGet || response.statusCode != 200) return response;
    final bytes = await response.stream.toBytes();
    try {
      await _store.tulis(key, utf8.decode(bytes), DateTime.now());
      statusOffline.value = null;
    } catch (_) {
      // Cache failures should not turn a successful network response into an error.
    }
    return _copy(response, bytes);
  }

  http.StreamedResponse _copy(http.StreamedResponse r, List<int> bytes) =>
      http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        r.statusCode,
        contentLength: bytes.length,
        request: r.request,
        headers: r.headers,
        isRedirect: r.isRedirect,
        persistentConnection: r.persistentConnection,
        reasonPhrase: r.reasonPhrase,
      );
  @override
  void close() => _inner.close();
}
