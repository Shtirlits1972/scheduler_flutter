class ScheduleEvent {
  ScheduleEvent({
    required this.id,
    required this.masterId,
    required this.masterName,
    required this.locationId,
    required this.nameLocation,
    required this.startEvent,
    required this.finishEvent,
    required this.subject,
    required this.description,
    required this.status,
    required this.color,
  });

  final int id;
  final int masterId;
  final String masterName;
  final int locationId;
  final String nameLocation;
  final DateTime? startEvent;
  final DateTime? finishEvent;
  final String subject;
  final String description;
  final String status;
  final String color;

  factory ScheduleEvent.fromJson(Map<String, dynamic> json) {
    return ScheduleEvent(
      id: _parseInt(json['id']),
      masterId: _parseInt(json['masterId'] ?? json['master_id']),
      masterName: (json['masterName'] ?? json['master_name'] ?? '').toString(),
      locationId: _parseInt(json['locationId'] ?? json['location_id']),
      nameLocation: (json['nameLocation'] ?? json['name_location'] ?? '')
          .toString(),
      startEvent: _parseDate(json['start_event'] ?? json['startEvent']),
      finishEvent: _parseDate(json['finish_event'] ?? json['finishEvent']),
      subject: (json['subject'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      color: (json['color'] ?? '').toString(),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is DateTime) {
      return value;
    }
    return DateTime.tryParse(value.toString());
  }
}
