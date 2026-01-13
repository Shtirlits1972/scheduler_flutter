class LocationItem {
  LocationItem({
    required this.id,
    required this.nameLocation,
    required this.color,
  });

  final int id;
  final String nameLocation;
  final String color;

  factory LocationItem.fromJson(Map<String, dynamic> json) {
    return LocationItem(
      id: _parseInt(json['id']),
      nameLocation: (json['nameLocation'] ?? '').toString(),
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
}
