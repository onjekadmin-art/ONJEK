import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const String _tokenKey = 'onjek_auth_token';
  static const String _loginKey = 'onjek_saved_login';
  static const String _passwordKey = 'onjek_saved_password';
  static const String _rememberKey = 'onjek_remember_me';

  final FlutterSecureStorage _storage =
      const FlutterSecureStorage();

  Future<void> saveToken(String token) async {
    await _storage.write(
      key: _tokenKey,
      value: token,
    );
  }

  Future<String?> getToken() async {
    return _storage.read(
      key: _tokenKey,
    );
  }

  Future<void> deleteToken() async {
    await _storage.delete(
      key: _tokenKey,
    );
  }

  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> saveCredentials({
    required String login,
    required String password,
  }) async {
    await _storage.write(
      key: _loginKey,
      value: login,
    );

    await _storage.write(
      key: _passwordKey,
      value: password,
    );

    await _storage.write(
      key: _rememberKey,
      value: 'true',
    );
  }

  Future<String?> getSavedLogin() async {
    return _storage.read(
      key: _loginKey,
    );
  }

  Future<String?> getSavedPassword() async {
    return _storage.read(
      key: _passwordKey,
    );
  }

  Future<bool> getRememberMe() async {
    final value = await _storage.read(
      key: _rememberKey,
    );

    return value == 'true';
  }

  Future<void> deleteCredentials() async {
    await _storage.delete(
      key: _loginKey,
    );

    await _storage.delete(
      key: _passwordKey,
    );

    await _storage.delete(
      key: _rememberKey,
    );
  }
}
