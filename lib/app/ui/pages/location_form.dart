import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/location_item.dart';
import '../../repositories/locations_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../widgets/app_drawer.dart';

class LocationForm extends StatefulWidget {
  const LocationForm({super.key});

  @override
  State<LocationForm> createState() => _LocationFormState();
}

class _LocationFormState extends State<LocationForm> {
  final List<LocationItem> _locations = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchLocations();
  }

  Future<void> _fetchLocations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final locations = await _loadLocations();
      if (!mounted) return;
      setState(() {
        _locations
          ..clear()
          ..addAll(locations);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<List<LocationItem>> _loadLocations() async {
    final authService = Get.find<AuthService>();
    final token = authService.token.value;
    if (token == null || token.isEmpty) {
      throw Exception('Токен не найден. Выполните вход заново.');
    }
    return Get.find<LocationsRepository>().fetchLocations(token: token);
  }

  Future<void> _openLocationEditor({LocationItem? location}) async {
    final result = await Get.toNamed(
      AppRoutes.locationAddEdit,
      arguments: location,
    );
    if (!mounted) return;
    if (result == true) {
      _fetchLocations();
    }
  }

  Future<bool> _confirmDelete(LocationItem location) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Внимание!', style: TextStyle(fontSize: 30)),
        content: const Text('Хотите удалить?', style: TextStyle(fontSize: 24)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Нет', style: TextStyle(fontSize: 24)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Да', style: TextStyle(fontSize: 24)),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return false;
    }

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }
      await Get.find<LocationsRepository>().deleteLocation(
        locationId: location.id,
        token: token,
      );
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка удаления локации: $error')),
        );
      }
      return false;
    }
  }

  void _removeLocation(LocationItem location) {
    setState(() {
      _locations.removeWhere((item) => item.id == location.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'локация ${location.nameLocation} удалена',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }

  Color _colorFromHex(String value) {
    final cleaned = value.trim().replaceAll('#', '');
    if (cleaned.isEmpty) {
      return Colors.grey.shade300;
    }
    final buffer = StringBuffer();
    if (cleaned.length == 6) {
      buffer.write('ff');
    }
    buffer.write(cleaned);
    final parsed = int.tryParse(buffer.toString(), radix: 16);
    if (parsed == null) {
      return Colors.grey.shade300;
    }
    return Color(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(
          size: 36,
          color: Colors.white,
        ),
        title: const Text(
          'Location',
          style: TextStyle(fontSize: 36, color: Colors.white),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await _openLocationEditor();
            },
            icon: const Icon(
              Icons.add_circle_outlined,
              size: 36,
              color: Colors.white,
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text('Ошибка загрузки локаций: $_errorMessage'))
              : _locations.isEmpty
                  ? const Center(child: Text('Локации не найдены'))
                  : Column(
                      children: [
                        Expanded(
                          child: ListView.separated(
                            itemCount: _locations.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final location = _locations[index];
                              final swatchColor =
                                  _colorFromHex(location.color);

                              return Dismissible(
                                key: ValueKey(location.id),
                                direction: DismissDirection.startToEnd,
                                background: Container(
                                  color: Colors.red,
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: const Icon(
                                    Icons.delete,
                                    color: Colors.white,
                                  ),
                                ),
                                confirmDismiss: (_) =>
                                    _confirmDelete(location),
                                onDismissed: (_) => _removeLocation(location),
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onLongPress: () =>
                                      _openLocationEditor(location: location),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: Colors.blue,
                                      child: Text(
                                        '${index + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      location.nameLocation.isNotEmpty
                                          ? location.nameLocation
                                          : '-',
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                    subtitle: Row(
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: swatchColor,
                                            border: Border.all(
                                              color: Colors.black12,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            location.color.isNotEmpty
                                                ? location.color
                                                : '-',
                                            style:
                                                const TextStyle(fontSize: 24),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
    );
  }
}
