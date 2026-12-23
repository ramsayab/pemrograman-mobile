import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<String?> baca(String kunci);
  Future<void> tulis(String kunci, String nilai);
  Future<void> hapusSemua();
}

/// Menyimpan token memakai Android Keystore atau iOS Keychain.
class SecureTokenStorage implements TokenStorage {
  const SecureTokenStorage();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> baca(String kunci) => _storage.read(key: kunci);

  @override
  Future<void> tulis(String kunci, String nilai) =>
      _storage.write(key: kunci, value: nilai);

  @override
  Future<void> hapusSemua() => _storage.deleteAll();
}

/// Penyimpanan sederhana untuk pengujian tanpa plugin native.
class MemoryTokenStorage implements TokenStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> baca(String kunci) async => _values[kunci];

  @override
  Future<void> tulis(String kunci, String nilai) async {
    _values[kunci] = nilai;
  }

  @override
  Future<void> hapusSemua() async => _values.clear();
}
