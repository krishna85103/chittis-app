import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _emailKey = 'biometric_email';
  static const String _passwordKey = 'biometric_password';
  static const String _enabledKey = 'biometric_enabled';

  static Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {
    await _storage.write(
      key: _emailKey,
      value: email,
    );

    await _storage.write(
      key: _passwordKey,
      value: password,
    );

    await _storage.write(
      key: _enabledKey,
      value: 'true',
    );
  }

  static Future<String?> getEmail() async {
    return await _storage.read(key: _emailKey);
  }

  static Future<String?> getPassword() async {
    return await _storage.read(key: _passwordKey);
  }

  static Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(
      key: _enabledKey,
    );

    return value == 'true';
  }

  static Future<void> clearCredentials() async {
    await _storage.delete(key: _emailKey);
    await _storage.delete(key: _passwordKey);
    await _storage.delete(key: _enabledKey);
  }
}
