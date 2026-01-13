class UserItem {
  UserItem({
    required this.id,
    required this.email,
    required this.password,
    required this.role,
    required this.usersName,
    required this.isAppruved,
  });

  final int id;
  final String email;
  final String password;
  final String role;
  final String usersName;
  final bool isAppruved;

  factory UserItem.fromJson(Map<String, dynamic> json) {
    return UserItem(
      id: _parseInt(json['id']),
      email: (json['email'] ?? '').toString(),
      password: (json['password'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      usersName: (json['usersName'] ?? '').toString(),
      isAppruved: _parseBool(json['isAppruved']),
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

  static bool _parseBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    final text = value?.toString().toLowerCase();
    return text == 'true' || text == '1';
  }
}
