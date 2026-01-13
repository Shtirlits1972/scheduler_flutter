import 'package:get/get.dart';

import '../config/api_config.dart';

class AuthRepository extends GetConnect {
  @override
  void onInit() {
    httpClient.baseUrl = ApiConfig.baseUrl;
    httpClient.timeout = const Duration(seconds: 30);
    super.onInit();
  }

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final response = await post(
      ApiConfig.loginPath,
      {
        'email': email,
        'password': password,
      },
      headers: const {
        'accept': 'text/plain',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final token = _extractToken(response);
      if (token != null && token.isNotEmpty) {
        return token;
      }
      throw Exception('Пустой токен в ответе');
    }

    throw Exception('Ошибка авторизации: ${response.statusCode} ${response.statusText}');
  }

  Future<String> register({
    required String email,
    required String password,
    required String usersName,
  }) async {
    final response = await post(
      ApiConfig.registerPath,
      {
        'email': email,
        'password': password,
        'usersName': usersName,
      },
      headers: const {
        'accept': 'text/plain',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final token = _extractToken(response);
      if (token != null && token.isNotEmpty) {
        return token;
      }
      throw Exception('Пустой токен в ответе');
    }

    throw Exception('Ошибка регистрации: ${response.statusCode} ${response.statusText}');
  }

  String? _extractToken(Response response) {
    final body = response.body;
    if (body is String) {
      return body.trim();
    }

    if (body is Map) {
      final token = body['token'] ?? body['jwtToken'] ?? body['access_token'];
      if (token is String) {
        return token.trim();
      }
    }

    final fallback = body?.toString();
    return fallback?.trim();
  }
}

