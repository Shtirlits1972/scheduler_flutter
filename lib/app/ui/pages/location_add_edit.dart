import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:get/get.dart';

import '../../models/location_item.dart';
import '../../repositories/locations_repository.dart';
import '../../services/auth_service.dart';

const String _customColorKey = 'custom';

class _ColorPreset {
  const _ColorPreset(this.label, this.hex);

  final String label;
  final String hex;
}

const List<_ColorPreset> _colorPresets = [
  _ColorPreset('Чёрный', '#000000'),
  _ColorPreset('Белый', '#FFFFFF'),
  _ColorPreset('Красный', '#FF0000'),
  _ColorPreset('Оранжевый', '#FFA500'),
  _ColorPreset('Жёлтый', '#FFFF00'),
  _ColorPreset('Зелёный', '#00FF00'),
  _ColorPreset('Голубой', '#00BFFF'),
  _ColorPreset('Синий', '#0000FF'),
  _ColorPreset('Фиолетовый', '#8B00FF'),
  _ColorPreset('Свой цвет', _customColorKey),
];

class LocationAddEditForm extends StatefulWidget {
  const LocationAddEditForm({super.key});

  @override
  State<LocationAddEditForm> createState() => _LocationAddEditFormState();
}

class _LocationAddEditFormState extends State<LocationAddEditForm> {
  final _nameController = TextEditingController();

  LocationItem? _editingLocation;
  bool _isSaving = false;
  String _selectedPreset = _colorPresets.first.hex;
  String _colorHex = _colorPresets.first.hex;
  Color _pickerColor = Colors.white;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is LocationItem) {
      _editingLocation = args;
      _nameController.text = args.nameLocation;
      _applyColorHex(args.color);
    } else {
      _applyColorHex(_colorHex);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _applyColorHex(String value) {
    final normalized = _normalizeHex(value);
    _colorHex = normalized;
    _pickerColor = _colorFromHex(normalized);
    _selectedPreset = _matchPreset(normalized);
  }

  String _matchPreset(String normalized) {
    final upper = normalized.toUpperCase();
    for (final preset in _colorPresets) {
      if (preset.hex.toUpperCase() == upper) {
        return preset.hex;
      }
    }
    return _customColorKey;
  }

  Color _colorFromHex(String value) {
    final cleaned = _normalizeHex(value).replaceAll('#', '');
    final parsed = int.tryParse('ff$cleaned', radix: 16);
    if (parsed == null) {
      return Colors.grey.shade300;
    }
    return Color(parsed);
  }

  String _normalizeHex(String value) {
    final cleaned = value.trim().replaceAll('#', '');
    if (cleaned.isEmpty) {
      return '#FFFFFF';
    }
    if (cleaned.length == 6) {
      return '#${cleaned.toUpperCase()}';
    }
    if (cleaned.length == 8) {
      return '#${cleaned.substring(2).toUpperCase()}';
    }
    return '#${cleaned.padLeft(6, '0').toUpperCase()}';
  }

  String _colorToHex(Color color) {
    final value = color.value & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();

    if (name.length < 3) {
      _showError('Название должно быть не короче 3 символов');
      return;
    }

    final normalizedColor = _normalizeHex(_colorHex);
    final isValidColor =
        RegExp(r'^#[0-9A-F]{6}$', caseSensitive: false)
            .hasMatch(normalizedColor);
    if (!isValidColor) {
      _showError('Некорректный цвет');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }

      final editingLocation = _editingLocation;
      if (editingLocation != null) {
        await Get.find<LocationsRepository>().updateLocation(
          locationId: editingLocation.id,
          nameLocation: name,
          color: normalizedColor,
          token: token,
        );
      } else {
        await Get.find<LocationsRepository>().addLocation(
          nameLocation: name,
          color: normalizedColor,
          token: token,
        );
      }

      if (!mounted) return;
      Get.back(result: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ошибка сохранения: $error',
            style: TextStyle(fontSize: 24),
          ),
        ),
      );
    }
  }

  void _cancel() {
    if (_isSaving) return;
    Get.back(result: false);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: TextStyle(fontSize: 24))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(size: 36, color: Colors.white),
        title: const Text(
          'Location',
          style: TextStyle(fontSize: 36, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'название локации',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 16),
                const Text('цвет', style: TextStyle(fontSize: 24)),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: _selectedPreset,
                  isExpanded: true,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedPreset = value;
                      if (value != _customColorKey) {
                        _applyColorHex(value);
                      }
                    });
                  },
                  items: _colorPresets.map((preset) {
                    final swatchColor = preset.hex == _customColorKey
                        ? _pickerColor
                        : _colorFromHex(preset.hex);
                    final labelHex = preset.hex == _customColorKey
                        ? _colorHex
                        : preset.hex;

                    return DropdownMenuItem<String>(
                      value: preset.hex,
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: swatchColor,
                              border: Border.all(color: Colors.black12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${preset.label} ($labelHex)',
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  'код: $_colorHex',
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(height: 12),
                ColorPicker(
                  pickerColor: _pickerColor,
                  onColorChanged: (color) {
                    setState(() {
                      _pickerColor = color;
                      _colorHex = _colorToHex(color);
                      _selectedPreset = _customColorKey;
                    });
                  },
                  enableAlpha: false,
                  labelTypes: const [ColorLabelType.hex],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        IconButton(
                          onPressed: _isSaving ? null : _save,
                          icon: const Icon(Icons.save),
                          color: Colors.green,
                          iconSize: 36,
                        ),
                        const Text(
                          'сохранить',
                          style: TextStyle(color: Colors.green, fontSize: 24),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        IconButton(
                          onPressed: _isSaving ? null : _cancel,
                          icon: const Icon(Icons.close),
                          color: Colors.red,
                          iconSize: 36,
                        ),
                        const Text(
                          'отмена',
                          style: TextStyle(color: Colors.red, fontSize: 24),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
