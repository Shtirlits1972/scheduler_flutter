import 'dart:convert';

import 'package:get/get.dart';

import '../config/api_config.dart';
import '../models/schedule_event.dart';

class ScheduleEventsRepository extends GetConnect {
  @override
  void onInit() {
    httpClient.baseUrl = ApiConfig.baseUrl;
    httpClient.timeout = const Duration(seconds: 30);
    super.onInit();
  }

  Future<List<ScheduleEvent>> fetchEvents({
    required String token,
    required DateTime date,
  }) async {
    final response = await get(
      '${ApiConfig.scheduleEventsPath}?dateTime=${_formatDate(date)}',
      headers: {
        'accept': 'text/plain',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return _parseEvents(response.body);
    }

    throw Exception(
      'Ошибка загрузки событий: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> addEvent({
    required String token,
    required int masterId,
    required String masterName,
    required int locationId,
    required String nameLocation,
    required DateTime startEvent,
    required DateTime finishEvent,
    required String subject,
    required String description,
    required String status,
    required String color,
  }) async {
    final response = await post(
      ApiConfig.scheduleEventsPath,
      _buildPayload(
        id: 0,
        masterId: masterId,
        masterName: masterName,
        locationId: locationId,
        nameLocation: nameLocation,
        startEvent: startEvent,
        finishEvent: finishEvent,
        subject: subject,
        description: description,
        status: status,
        color: color,
      ),
      headers: {
        'accept': 'text/plain',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return;
    }

    throw Exception(
      'Ошибка добавления события: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> updateEvent({
    required String token,
    required int id,
    required int masterId,
    required String masterName,
    required int locationId,
    required String nameLocation,
    required DateTime startEvent,
    required DateTime finishEvent,
    required String subject,
    required String description,
    required String status,
    required String color,
  }) async {
    final response = await put(
      ApiConfig.scheduleEventsPath,
      _buildPayload(
        id: id,
        masterId: masterId,
        masterName: masterName,
        locationId: locationId,
        nameLocation: nameLocation,
        startEvent: startEvent,
        finishEvent: finishEvent,
        subject: subject,
        description: description,
        status: status,
        color: color,
      ),
      headers: {
        'accept': '*/*',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return;
    }

    throw Exception(
      'Ошибка обновления события: ${response.statusCode} ${response.statusText}',
    );
  }

  Future<void> deleteEvent({
    required String token,
    required int id,
  }) async {
    final response = await delete(
      '${ApiConfig.scheduleEventsPath}/$id',
      headers: {
        'accept': '*/*',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      'Ошибка удаления события: ${response.statusCode} ${response.statusText}',
    );
  }

  String _formatDate(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    return local.toIso8601String().split('T').first;
  }

  Map<String, dynamic> _buildPayload({
    required int id,
    required int masterId,
    required String masterName,
    required int locationId,
    required String nameLocation,
    required DateTime startEvent,
    required DateTime finishEvent,
    required String subject,
    required String description,
    required String status,
    required String color,
  }) {
    return {
      'id': id,
      'masterId': masterId,
      'masterName': masterName,
      'locationId': locationId,
      'nameLocation': nameLocation,
      'start_event': startEvent.toIso8601String(),
      'finish_event': finishEvent.toIso8601String(),
      'subject': subject,
      'description': description,
      'status': status,
      'color': color,
    };
  }

  List<ScheduleEvent> _parseEvents(dynamic body) {
    if (body is List) {
      return body
          .whereType<Map>()
          .map((item) => ScheduleEvent.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    }

    if (body is String && body.isNotEmpty) {
      final decoded = jsonDecode(body);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (item) => ScheduleEvent.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      }
    }

    return const [];
  }
}
