import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage(this._prefs);

  static const String tokenKey = 'jwt_token';

  final SharedPreferences _prefs;

  String? readToken() => _prefs.getString(tokenKey);

  Future<void> saveToken(String token) async {
    await _prefs.setString(tokenKey, token);
  }

  Future<void> clearToken() async {
    await _prefs.remove(tokenKey);
  }
}

