import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/pengguna.dart';
import '../services/token_storage.dart';
import '../data/cache_store.dart';
import 'offline_state.dart';

const kunciToken = 'access_token';
const kunciRefreshToken = 'refresh_token';
const kunciPengguna = 'pengguna';

final pengguna = ValueNotifier<Pengguna?>(null);
String? accessToken;
String? refreshToken;
TokenStorage penyimpanToken = const SecureTokenStorage();

Future<void> muatSesi() async {
  final token = await penyimpanToken.baca(kunciToken);
  final tokenRefresh = await penyimpanToken.baca(kunciRefreshToken);
  final jsonPengguna = await penyimpanToken.baca(kunciPengguna);
  if (token == null || tokenRefresh == null || jsonPengguna == null) {
    accessToken = null;
    refreshToken = null;
    pengguna.value = null;
    if (token != null || tokenRefresh != null || jsonPengguna != null) {
      await penyimpanToken.hapusSemua();
    }
    return;
  }

  try {
    final data = jsonDecode(jsonPengguna) as Map<String, dynamic>;
    accessToken = token;
    refreshToken = tokenRefresh;
    pengguna.value = Pengguna.fromJson(data);
  } catch (_) {
    await hapusSesi();
  }
}

Future<void> simpanSesi(
  String token,
  String tokenRefresh,
  Pengguna profil,
) async {
  await penyimpanToken.tulis(kunciToken, token);
  await penyimpanToken.tulis(kunciRefreshToken, tokenRefresh);
  await penyimpanToken.tulis(kunciPengguna, jsonEncode(profil.toJson()));
  accessToken = token;
  refreshToken = tokenRefresh;
  pengguna.value = profil;
}

Future<void> perbaruiToken(String token, String tokenRefresh) async {
  await penyimpanToken.tulis(kunciToken, token);
  await penyimpanToken.tulis(kunciRefreshToken, tokenRefresh);
  accessToken = token;
  refreshToken = tokenRefresh;
}

Future<void> hapusSesi() async {
  await cacheStore.hapusSemua();
  statusOffline.value = null;
  await penyimpanToken.hapusSemua();
  accessToken = null;
  refreshToken = null;
  pengguna.value = null;
}
