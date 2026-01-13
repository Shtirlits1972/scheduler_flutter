import 'dart:convert';

import 'package:get/get.dart';

import '../config/api_config.dart';
import '../models/location_item.dart';

class LocationsRepository extends GetConnect {
  @override
  void onInit() {
    httpClient.baseUrl = ApiConfig.baseUrl;
    httpClient.timeout = const Duration(seconds: 30);
    super.onInit();
  }

  Future<List<LocationItem>> fetchLocations({required String token}) async {
    final response = await get(
      ApiConfig.locationPath,
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return _parseLocations(response.body);
    }

    throw Exception(
      'Ошибка загрузки локаций: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> deleteLocation({
    required int locationId,
    required String token,
  }) async {
    final response = await delete(
      '${ApiConfig.locationPath}/$locationId',
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      'Ошибка удаления локации: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> addLocation({
    required String nameLocation,
    required String color,
    required String token,
  }) async {
    final response = await post(
      ApiConfig.locationPath,
      {
        'id': 0,
        'nameLocation': nameLocation,
        'color': color,
      },
      headers: {
        'accept': 'text/plain',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return;
    }

    throw Exception(
      'Ошибка добавления локации: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> updateLocation({
    required int locationId,
    required String nameLocation,
    required String color,
    required String token,
  }) async {
    final response = await put(
      ApiConfig.locationPath,
      {
        'id': locationId,
        'nameLocation': nameLocation,
        'color': color,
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
      'Ошибка обновления локации: ${response.statusCode} ${response.statusText}',
    );
  }

  List<LocationItem> _parseLocations(dynamic body) {
    if (body is List) {
      return body
          .whereType<Map>()
          .map((item) => LocationItem.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    if (body is String && body.isNotEmpty) {
      final decoded = jsonDecode(body);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (item) => LocationItem.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }
    }

    return const [];
  }
}
