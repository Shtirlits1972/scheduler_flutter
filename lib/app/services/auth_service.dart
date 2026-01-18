import 'dart:convert';

import 'package:get/get.dart';

import 'token_storage.dart';

class AuthService extends GetxService {
  AuthService(this._storage);

  final TokenStorage _storage;

  final RxnString token = RxnString();

  Future<AuthService> init() async {
    final storedToken = _storage.readToken();
    if (storedToken != null && storedToken.isNotEmpty) {
      final trimmed = storedToken.trim();
      // Проверяем срок действия токена при старте приложения.
      if (_isTokenExpired(trimmed)) {
        await _storage.clearToken();
        token.value = null;
      } else {
        token.value = trimmed;
      }
    } else {
      token.value = null;
    }
    return this;
  }

  bool get isLoggedIn => (token.value?.isNotEmpty ?? false);

  Future<void> setToken(String newToken) async {
    final trimmed = newToken.trim();
    await _storage.saveToken(trimmed);
    token.value = trimmed;
  }

  Future<void> logout() async {
    await _storage.clearToken();
    token.value = null;
  }

  bool _isTokenExpired(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length < 2) {
        return false;
      }
      final payload = _decodeBase64(parts[1]);
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return false;
      }
      final expValue = decoded['exp'];
      final exp = _parseExp(expValue);
      if (exp == null) {
        return false;
      }
      final nowSeconds =
          DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      return nowSeconds >= exp;
    } catch (_) {
      return false;
    }
  }

  int? _parseExp(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '');
  }

  String _decodeBase64(String input) {
    final normalized = base64Url.normalize(input);
    return utf8.decode(base64Url.decode(normalized));
  }
}
