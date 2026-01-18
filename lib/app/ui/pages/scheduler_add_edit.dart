import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../models/location_item.dart';
import '../../models/schedule_event.dart';
import '../../models/user_item.dart';
import '../../repositories/locations_repository.dart';
import '../../repositories/schedule_events_repository.dart';
import '../../repositories/users_repository.dart';
import '../../services/auth_service.dart';

class SchedulerAddEditForm extends StatefulWidget {
  const SchedulerAddEditForm({super.key});

  @override
  State<SchedulerAddEditForm> createState() => _SchedulerAddEditFormState();
}

class _SchedulerAddEditFormState extends State<SchedulerAddEditForm> {
  static const List<String> _statusOptions = [
    'Вне офиса',
    'Занят',
    'Предварительно',
    'Свободен',
  ];

  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _startController = TextEditingController();
  final _finishController = TextEditingController();

  final List<UserItem> _users = [];
  final List<LocationItem> _locations = [];

  ScheduleEvent? _editingEvent;
  int? _selectedUserId;
  int? _selectedLocationId;
  DateTime? _startEvent;
  DateTime? _finishEvent;
  String _status = _statusOptions.last;

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is ScheduleEvent) {
      _editingEvent = args;
      _subjectController.text = args.subject;
      _descriptionController.text = args.description;
      _startEvent = args.startEvent;
      _finishEvent = args.finishEvent;
      _status = _normalizeStatus(args.status);
      _updateDateText();
    }
    _fetchData();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _startController.dispose();
    _finishController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }

      final results = await Future.wait([
        Get.find<UsersRepository>().fetchUsers(token: token),
        Get.find<LocationsRepository>().fetchLocations(token: token),
      ]);

      if (!mounted) return;
      setState(() {
        _users
          ..clear()
          ..addAll(results[0] as List<UserItem>);
        _locations
          ..clear()
          ..addAll(results[1] as List<LocationItem>);
        _initSelections();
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

  void _initSelections() {
    final editing = _editingEvent;
    if (editing != null) {
      _selectedUserId = editing.masterId != 0 ? editing.masterId : null;
      _selectedLocationId =
          editing.locationId != 0 ? editing.locationId : null;
    }

    if (_selectedUserId == null || _findUser(_selectedUserId!) == null) {
      _selectedUserId = _users.isNotEmpty ? _users.first.id : null;
    }
    if (_selectedLocationId == null ||
        _findLocation(_selectedLocationId!) == null) {
      _selectedLocationId = _locations.isNotEmpty ? _locations.first.id : null;
    }
  }

  UserItem? _findUser(int id) {
    for (final user in _users) {
      if (user.id == id) {
        return user;
      }
    }
    return null;
  }

  LocationItem? _findLocation(int id) {
    for (final location in _locations) {
      if (location.id == id) {
        return location;
      }
    }
    return null;
  }

  String _normalizeStatus(String value) {
    if (_statusOptions.contains(value)) {
      return value;
    }
    return _statusOptions.last;
  }

  void _updateDateText() {
    _startController.text = _formatDateTime(_startEvent);
    _finishController.text = _formatDateTime(_finishEvent);
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) {
      return '';
    }
    return DateFormat('dd.MM.yyyy HH:mm', 'ru_RU').format(value);
  }

  Future<void> _selectStart() async {
    final picked = await _pickDateTime(_startEvent ?? DateTime.now());
    if (!mounted || picked == null) return;
    setState(() {
      _startEvent = picked;
      _startController.text = _formatDateTime(picked);
    });
  }

  Future<void> _selectFinish() async {
    final picked = await _pickDateTime(_finishEvent ?? DateTime.now());
    if (!mounted || picked == null) return;
    setState(() {
      _finishEvent = picked;
      _finishController.text = _formatDateTime(picked);
    });
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      helpText: 'Выберите дату',
      cancelText: 'Отмена',
      confirmText: 'Ок',
      fieldLabelText: 'Дата',
      fieldHintText: 'дд.мм.гггг',
    );
    if (date == null) {
      return null;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Выберите время',
      cancelText: 'Отмена',
      confirmText: 'Ок',
      builder: (context, child) {
        final data = MediaQuery.of(context).copyWith(
          alwaysUse24HourFormat: true,
        );
        return MediaQuery(
          data: data,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (time == null) {
      return null;
    }

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    if (_isSaving) return;

    final selectedUserId = _selectedUserId;
    final selectedLocationId = _selectedLocationId;
    final startEvent = _startEvent;
    final finishEvent = _finishEvent;

    if (selectedUserId == null) {
      _showError('Выберите мастера');
      return;
    }
    if (selectedLocationId == null) {
      _showError('Выберите локацию');
      return;
    }
    if (startEvent == null) {
      _showError('Укажите время начала');
      return;
    }
    if (finishEvent == null) {
      _showError('Укажите время окончания');
      return;
    }
    if (finishEvent.isBefore(startEvent)) {
      _showError('Время окончания раньше времени начала');
      return;
    }

    final user = _findUser(selectedUserId);
    final location = _findLocation(selectedLocationId);
    if (user == null || location == null) {
      _showError('Проверьте выбранные данные');
      return;
    }

    final subject = _subjectController.text.trim();
    if (subject.isEmpty) {
      _showError('Введите тему');
      return;
    }

    final description = _descriptionController.text.trim();
    final normalizedColor = _normalizeHex(location.color);
    if (!_isValidColor(normalizedColor)) {
      _showError('Некорректный цвет у выбранной локации');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }

      final editing = _editingEvent;
      if (editing != null) {
        await Get.find<ScheduleEventsRepository>().updateEvent(
          token: token,
          id: editing.id,
          masterId: user.id,
          masterName: user.usersName,
          locationId: location.id,
          nameLocation: location.nameLocation,
          startEvent: startEvent,
          finishEvent: finishEvent,
          subject: subject,
          description: description,
          status: _status,
          color: normalizedColor,
        );
      } else {
        await Get.find<ScheduleEventsRepository>().addEvent(
          token: token,
          masterId: user.id,
          masterName: user.usersName,
          locationId: location.id,
          nameLocation: location.nameLocation,
          startEvent: startEvent,
          finishEvent: finishEvent,
          subject: subject,
          description: description,
          status: _status,
          color: normalizedColor,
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

  Future<void> _delete() async {
    if (_isSaving) return;
    final editing = _editingEvent;
    if (editing == null) return;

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
      return;
    }

    setState(() => _isSaving = true);

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }

      await Get.find<ScheduleEventsRepository>().deleteEvent(
        token: token,
        id: editing.id,
      );

      if (!mounted) return;
      Get.back(result: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ошибка удаления: $error',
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

  bool _isValidColor(String value) {
    return RegExp(r'^#[0-9A-F]{6}$', caseSensitive: false).hasMatch(value);
  }

  Color _colorFromHex(String value) {
    final cleaned = _normalizeHex(value).replaceAll('#', '');
    final parsed = int.tryParse('ff$cleaned', radix: 16);
    if (parsed == null) {
      return Colors.grey.shade300;
    }
    return Color(parsed);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.blue,
          centerTitle: true,
          iconTheme: const IconThemeData(size: 36, color: Colors.white),
          title: const Text(
            'Scheduler',
            style: TextStyle(fontSize: 36, color: Colors.white),
          ),
        ),
        body: Center(
          child: Text(
            'Ошибка загрузки данных: $_errorMessage',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(size: 36, color: Colors.white),
        title: const Text(
          'Scheduler',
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
                const Text('мастер', style: TextStyle(fontSize: 24)),
                const SizedBox(height: 8),
                DropdownButton<int>(
                  value: _selectedUserId,
                  isExpanded: true,
                  onChanged: _users.isEmpty
                      ? null
                      : (value) => setState(() => _selectedUserId = value),
                  items: _users.map((user) {
                    final label = user.usersName.isNotEmpty
                        ? user.usersName
                        : user.email;
                    return DropdownMenuItem<int>(
                      value: user.id,
                      child: Text(label, style: const TextStyle(fontSize: 24)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text('локация', style: TextStyle(fontSize: 24)),
                const SizedBox(height: 8),
                DropdownButton<int>(
                  value: _selectedLocationId,
                  isExpanded: true,
                  onChanged: _locations.isEmpty
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _selectedLocationId = value);
                        },
                  items: _locations.map((location) {
                    final swatchColor = _colorFromHex(location.color);
                    return DropdownMenuItem<int>(
                      value: location.id,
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
                              location.nameLocation,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _startController,
                  readOnly: true,
                  onTap: _selectStart,
                  decoration: const InputDecoration(
                    labelText: 'начало',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _finishController,
                  readOnly: true,
                  onTap: _selectFinish,
                  decoration: const InputDecoration(
                    labelText: 'окончание',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _subjectController,
                  decoration: const InputDecoration(
                    labelText: 'тема',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'описание',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 16),
                const Text('статус', style: TextStyle(fontSize: 24)),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: _status,
                  isExpanded: true,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _status = value);
                  },
                  items: _statusOptions.map((status) {
                    return DropdownMenuItem<String>(
                      value: status,
                      child: Text(status, style: const TextStyle(fontSize: 24)),
                    );
                  }).toList(),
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
                    if (_editingEvent != null)
                      Column(
                        children: [
                          IconButton(
                            onPressed: _isSaving ? null : _delete,
                            icon: const Icon(Icons.delete),
                            color: Colors.red,
                            iconSize: 36,
                          ),
                          const Text(
                            'удалить',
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
