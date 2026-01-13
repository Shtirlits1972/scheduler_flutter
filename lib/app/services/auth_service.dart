import 'package:get/get.dart';

import 'token_storage.dart';

class AuthService extends GetxService {
  AuthService(this._storage);

  final TokenStorage _storage;

  final RxnString token = RxnString();

  Future<AuthService> init() async {
    token.value = _storage.readToken();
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
}

