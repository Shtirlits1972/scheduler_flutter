import 'dart:convert';

import 'package:get/get.dart';

import '../config/api_config.dart';
import '../models/user_item.dart';

class UsersRepository extends GetConnect {
  @override
  void onInit() {
    httpClient.baseUrl = ApiConfig.baseUrl;
    httpClient.timeout = const Duration(seconds: 30);
    super.onInit();
  }

  Future<List<UserItem>> fetchUsers({required String token}) async {
    final response = await get(
      ApiConfig.usersPath,
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return _parseUsers(response.body);
    }

    throw Exception(
      'Ошибка загрузки пользователей: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> deleteUser({
    required int userId,
    required String token,
  }) async {
    final response = await delete(
      '${ApiConfig.usersPath}/$userId',
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      'Ошибка удаления пользователя: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> addUser({
    required String email,
    required String password,
    required String role,
    required String usersName,
    required bool isAppruved,
    required String token,
  }) async {
    final response = await post(
      ApiConfig.usersPath,
      {
        'email': email,
        'password': password,
        'role': role,
        'usersName': usersName,
        'isAppruved': isAppruved,
      },
      headers: {
        'accept': 'text/plain',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return;
    }

    throw Exception(
      'Ошибка добавления пользователя: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> updateUser({
    required int userId,
    required String email,
    required String password,
    required String role,
    required String usersName,
    required bool isAppruved,
    required String token,
  }) async {
    final response = await put(
      '${ApiConfig.usersPath}/$userId',
      {
        'email': email,
        'password': password,
        'role': role,
        'usersName': usersName,
        'isAppruved': isAppruved,
      },
      headers: {
        'accept': '*/*',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      'Ошибка обновления пользователя: ${response.statusCode} ${response.statusText}',
    );
  }

  List<UserItem> _parseUsers(dynamic body) {
    if (body is List) {
      return body
          .whereType<Map>()
          .map((item) => UserItem.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    if (body is String && body.isNotEmpty) {
      final decoded = jsonDecode(body);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => UserItem.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      }
    }

    return const [];
  }
}
