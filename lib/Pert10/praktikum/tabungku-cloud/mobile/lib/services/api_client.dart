import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../state/sesi.dart';

enum _RefreshStatus { berhasil, ditolak, tidakTersedia }

class _RefreshResult {
  const _RefreshResult(this.status);

  final _RefreshStatus status;
}

class _RequestSalinan {
  const _RequestSalinan({
    required this.method,
    required this.url,
    required this.headers,
    required this.bodyBytes,
    required this.followRedirects,
    required this.maxRedirects,
    required this.persistentConnection,
  });

  final String method;
  final Uri url;
  final Map<String, String> headers;
  final List<int> bodyBytes;
  final bool followRedirects;
  final int maxRedirects;
  final bool persistentConnection;

  factory _RequestSalinan.from(http.Request request) => _RequestSalinan(
        method: request.method,
        url: request.url,
        headers: Map<String, String>.from(request.headers),
        bodyBytes: List<int>.from(request.bodyBytes),
        followRedirects: request.followRedirects,
        maxRedirects: request.maxRedirects,
        persistentConnection: request.persistentConnection,
      );

  http.Request buatUlang(String token) => http.Request(method, url)
    ..headers.addAll(headers)
    ..headers['Authorization'] = 'Bearer $token'
    ..bodyBytes = bodyBytes
    ..followRedirects = followRedirects
    ..maxRedirects = maxRedirects
    ..persistentConnection = persistentConnection;
}

/// Client HTTP yang menambahkan access token dan memperbaruinya sekali saat 401.
class ApiClient extends http.BaseClient {
  ApiClient([http.Client? inner]) : _inner = inner ?? http.Client();

  final http.Client _inner;
  static Future<_RefreshResult>? _refreshInProgress;

  Uri _refreshUri() =>
      Uri.parse('${apiUrl.replaceFirst(RegExp(r'/+$'), '')}/auth/refresh');

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final tokenSaatKirim = accessToken;
    if (tokenSaatKirim != null) {
      request.headers['Authorization'] = 'Bearer $tokenSaatKirim';
    }
    final authorizationSaatKirim = request.headers['authorization'];
    final salinan = request is http.Request
        ? _RequestSalinan.from(request)
        : null;

    final response = await _inner.send(request);
    if (response.statusCode != 401 || _lewatiRefresh(request.url.path)) {
      return response;
    }
    if (authorizationSaatKirim == null) return response;

    final bodyRespons = await response.stream.toBytes();
    final tokenSaatIni = accessToken;
    if (tokenSaatIni == null) {
      return _responsUlang(response, bodyRespons);
    }

    // Request lain mungkin sudah lebih dulu memperbarui token.
    if (authorizationSaatKirim != 'Bearer $tokenSaatIni') {
      final ulang = await _cobaUlang(salinan, tokenSaatIni);
      return ulang ?? _responsUlang(response, bodyRespons);
    }

    if (refreshToken == null) {
      await hapusSesi();
      return _responsUlang(response, bodyRespons);
    }

    final hasilRefresh = await _refreshBersama();
    if (hasilRefresh.status != _RefreshStatus.berhasil || accessToken == null) {
      return _responsUlang(response, bodyRespons);
    }
    final ulang = await _cobaUlang(salinan, accessToken!);
    return ulang ?? _responsUlang(response, bodyRespons);
  }

  bool _lewatiRefresh(String path) =>
      path.endsWith('/auth/login') || path.endsWith('/auth/refresh');

  Future<http.StreamedResponse?> _cobaUlang(
    _RequestSalinan? salinan,
    String token,
  ) async {
    if (salinan == null) return null;
    return _inner.send(salinan.buatUlang(token));
  }

  http.StreamedResponse _responsUlang(
    http.StreamedResponse response,
    List<int> bytes,
  ) =>
      http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        response.statusCode,
        contentLength: bytes.length,
        request: response.request,
        headers: response.headers,
        isRedirect: response.isRedirect,
        persistentConnection: response.persistentConnection,
        reasonPhrase: response.reasonPhrase,
      );

  Future<_RefreshResult> _refreshBersama() {
    final berjalan = _refreshInProgress;
    if (berjalan != null) return berjalan;

    final refreshBaru = _lakukanRefresh();
    _refreshInProgress = refreshBaru;
    return refreshBaru.whenComplete(() {
      if (identical(_refreshInProgress, refreshBaru)) {
        _refreshInProgress = null;
      }
    });
  }

  Future<_RefreshResult> _lakukanRefresh() async {
    final tokenRefreshSaatIni = refreshToken;
    if (tokenRefreshSaatIni == null) {
      await hapusSesi();
      return const _RefreshResult(_RefreshStatus.ditolak);
    }

    try {
      final response = await _inner
          .post(
            _refreshUri(),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': tokenRefreshSaatIni}),
          )
          .timeout(batasWaktu);

      if (response.statusCode >= 400 && response.statusCode < 500) {
        await hapusSesi();
        return const _RefreshResult(_RefreshStatus.ditolak);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const _RefreshResult(_RefreshStatus.tidakTersedia);
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final accessBaru = data['access_token'] as String;
      final refreshBaru = data['refresh_token'] as String;
      await perbaruiToken(accessBaru, refreshBaru);
      return const _RefreshResult(_RefreshStatus.berhasil);
    } catch (_) {
      // Jaringan/timeout/server bermasalah: pertahankan sesi agar bisa dicoba lagi.
      return const _RefreshResult(_RefreshStatus.tidakTersedia);
    }
  }

  @override
  void close() => _inner.close();
}
