import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../models/schedule_event.dart';
import '../../models/user_item.dart';
import '../../repositories/schedule_events_repository.dart';
import '../../repositories/users_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../widgets/app_drawer.dart';

class SchedulerForm extends StatefulWidget {
  const SchedulerForm({super.key});

  @override
  State<SchedulerForm> createState() => _SchedulerFormState();
}

class _SchedulerFormState extends State<SchedulerForm> {
  static const int _tabDay = 0;
  static const int _tabWeek = 1;
  static const int _tabMonth = 2;
  static const List<DeviceOrientation> _allOrientations = [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];
  static const List<DeviceOrientation> _weekOrientations = [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  final Map<DateTime, List<ScheduleEvent>> _eventsByDay = {};
  final ScrollController _dayScrollController = ScrollController();
  final List<UserItem> _weekUsers = [];
  bool _isLoading = true;
  String? _errorMessage;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  int _selectedTabIndex = _tabMonth;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _fetchEventsFor(_focusedDay);
    _applyOrientationLock();
  }

  @override
  void dispose() {
    _dayScrollController.dispose();
    SystemChrome.setPreferredOrientations(_allOrientations);
    super.dispose();
  }

  Future<void> _fetchEventsFor(DateTime focusedDay) async {
    setState(() {
      _focusedDay = focusedDay;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final events = await _loadEvents(focusedDay);
      if (!mounted) return;
      setState(() {
        _eventsByDay
          ..clear()
          ..addAll(_groupEvents(events));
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

  Future<List<ScheduleEvent>> _loadEvents(DateTime date) async {
    final authService = Get.find<AuthService>();
    final token = authService.token.value;
    if (token == null || token.isEmpty) {
      throw Exception('Токен не найден. Выполните вход заново.');
    }
    return Get.find<ScheduleEventsRepository>().fetchEvents(
      token: token,
      date: date,
    );
  }

  Future<List<UserItem>> _loadUsers() async {
    final authService = Get.find<AuthService>();
    final token = authService.token.value;
    if (token == null || token.isEmpty) {
      throw Exception('Токен не найден. Выполните вход заново.');
    }
    return Get.find<UsersRepository>().fetchUsers(token: token);
  }

  Future<void> _fetchWeekData(DateTime focusedDay) async {
    setState(() {
      _focusedDay = focusedDay;
      _selectedDay = focusedDay;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final weekDays = _buildWeekDays(focusedDay);
      final usersFuture = _loadUsers();
      final eventsFuture = Future.wait(weekDays.map(_loadEvents));
      final results = await Future.wait([eventsFuture, usersFuture]);
      final weekEvents = results[0] as List<List<ScheduleEvent>>;
      final users = results[1] as List<UserItem>;

      final normalizedWeekDays =
          weekDays.map(_normalizeDate).toList(growable: false);
      final weekDaySet = normalizedWeekDays.toSet();
      final uniqueEvents = <String, ScheduleEvent>{};

      for (final dayEvents in weekEvents) {
        for (final event in dayEvents) {
          final key = _eventKey(event);
          uniqueEvents.putIfAbsent(key, () => event);
        }
      }

      final grouped = <DateTime, List<ScheduleEvent>>{
        for (final day in normalizedWeekDays) day: <ScheduleEvent>[],
      };

      for (final event in uniqueEvents.values) {
        final start = event.startEvent;
        if (start == null) {
          continue;
        }
        final key = _normalizeDate(start);
        if (!weekDaySet.contains(key)) {
          continue;
        }
        grouped[key]?.add(event);
      }

      if (!mounted) return;
      setState(() {
        _eventsByDay
          ..clear()
          ..addAll(grouped);
        _weekUsers
          ..clear()
          ..addAll(users);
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

  void _applyOrientationLock() {
    if (_selectedTabIndex == _tabWeek) {
      SystemChrome.setPreferredOrientations(_weekOrientations);
    } else {
      SystemChrome.setPreferredOrientations(_allOrientations);
    }
  }

  Map<DateTime, List<ScheduleEvent>> _groupEvents(
    List<ScheduleEvent> events,
  ) {
    final grouped = <DateTime, List<ScheduleEvent>>{};
    for (final event in events) {
      final start = event.startEvent;
      if (start == null) {
        continue;
      }
      final key = _normalizeDate(start);
      final dayEvents = grouped.putIfAbsent(key, () => []);
      dayEvents.add(event);
    }
    return grouped;
  }

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime _startOfWeek(DateTime date) {
    final normalized = _normalizeDate(date);
    final weekday = normalized.weekday;
    return normalized.subtract(Duration(days: weekday - 1));
  }

  String _eventKey(ScheduleEvent event) {
    if (event.id != 0) {
      return 'id:${event.id}';
    }
    final start = event.startEvent?.toIso8601String() ?? '';
    return 'tmp:${event.masterId}|${event.locationId}|$start|${event.subject}';
  }

  List<DateTime> _buildWeekDays(DateTime date) {
    final start = _startOfWeek(date);
    return List<DateTime>.generate(
      7,
      (index) => start.add(Duration(days: index)),
    );
  }

  List<ScheduleEvent> _getEventsForDay(DateTime day) {
    return _eventsByDay[_normalizeDate(day)] ?? const [];
  }

  void _setSelectedDay(
    DateTime day, {
    bool fetch = true,
    bool switchToDay = false,
  }) {
    setState(() {
      _selectedDay = day;
      _focusedDay = day;
      if (switchToDay) {
        _selectedTabIndex = _tabDay;
      }
    });
    if (switchToDay) {
      _applyOrientationLock();
    }
    if (fetch) {
      _fetchEventsFor(day);
    }
  }

  void _shiftDay(int offset) {
    final base = _selectedDay ?? _focusedDay;
    _setSelectedDay(base.add(Duration(days: offset)));
  }

  void _onTabSelected(int index) {
    if (index == _selectedTabIndex) {
      return;
    }
    setState(() => _selectedTabIndex = index);
    _applyOrientationLock();
    if (index == _tabDay) {
      final day = _selectedDay ?? _focusedDay;
      _setSelectedDay(day);
    } else if (index == _tabWeek) {
      final baseDay = _selectedDay ?? DateTime.now();
      _fetchWeekData(baseDay);
    }
  }

  void _shiftWeek(int offsetWeeks) {
    final updated = _focusedDay.add(Duration(days: offsetWeeks * 7));
    _fetchWeekData(updated);
  }

  Future<void> _openSchedulerEditor({ScheduleEvent? event}) async {
    final result = await Get.toNamed(
      AppRoutes.schedulerAddEdit,
      arguments: event,
    );
    if (!mounted) return;
    if (result == true) {
      if (_selectedTabIndex == _tabWeek) {
        _fetchWeekData(_focusedDay);
      } else {
        _fetchEventsFor(_focusedDay);
      }
    }
  }

  Color _parseEventColor(String value) {
    final raw = value.trim();
    if (raw.isEmpty) {
      return Colors.blueGrey;
    }
    var normalized = raw.toLowerCase();
    if (normalized.startsWith('0x')) {
      normalized = normalized.substring(2);
    }
    normalized = normalized.replaceAll('#', '');
    if (normalized.length == 6) {
      normalized = 'ff$normalized';
    }
    final colorValue = int.tryParse(normalized, radix: 16);
    if (colorValue == null || normalized.length != 8) {
      return Colors.blueGrey;
    }
    return Color(colorValue);
  }

  Widget _buildMarkers(List<ScheduleEvent> events) {
    final visibleEvents = events.take(4);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Wrap(
          spacing: 2,
          runSpacing: 2,
          children: [
            for (final event in visibleEvents)
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _parseEventColor(event.color),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayView() {
    final day = _selectedDay ?? _focusedDay;
    final events = _getEventsForDay(day);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: _buildDayHeader(day),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: _buildDayTimeline(events),
          ),
        ),
      ],
    );
  }

  Widget _buildDayHeader(DateTime day) {
    return Row(
      children: [
        IconButton(
          onPressed: () => _shiftDay(-1),
          icon: const Text(
            '<',
            style: TextStyle(fontSize: 28, color: Colors.blue),
          ),
        ),
        Expanded(
          child: Text(
            _formatDayTitle(day),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24),
          ),
        ),
        IconButton(
          onPressed: () => _shiftDay(1),
          icon: const Text(
            '>',
            style: TextStyle(fontSize: 28, color: Colors.blue),
          ),
        ),
      ],
    );
  }

  Widget _buildDayTimeline(List<ScheduleEvent> events) {
    const startHour = 8;
    const endHour = 20;
    const hourHeight = 64.0 * 3;
    const timeColumnWidth = 64.0;
    const minEventHeight = 24.0;
    const stepMinutes = 30;

    final totalHours = endHour - startHour;
    final totalMinutes = totalHours * 60;
    final totalSteps = totalMinutes ~/ stepMinutes;
    final timelineHeight = totalHours * hourHeight;
    final slots = _buildEventSlots(events, startHour, endHour);

    return LayoutBuilder(
      builder: (context, constraints) {
        return Scrollbar(
          controller: _dayScrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _dayScrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: timelineHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: timeColumnWidth,
                    height: timelineHeight,
                    child: Stack(
                      children: [
                        for (var i = 0; i <= totalSteps; i++)
                          Positioned(
                            top: _timeLabelTop(
                              i * stepMinutes / 60 * hourHeight,
                            ),
                            left: 0,
                            right: 0,
                            child: Text(
                              _formatTimeLabel(startHour, i * stepMinutes),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        for (var i = 0; i <= totalSteps; i++)
                          Positioned(
                            top: i * stepMinutes / 60 * hourHeight,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 1,
                              color: _isHourMark(startHour, i * stepMinutes)
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade200,
                            ),
                          ),
                        for (final slot in slots)
                          _buildEventCard(
                            slot,
                            constraints.maxWidth - timeColumnWidth,
                            hourHeight,
                            minEventHeight,
                            timelineHeight,
                            () => _openSchedulerEditor(event: slot.event),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEventCard(
    _EventSlot slot,
    double availableWidth,
    double hourHeight,
    double minHeight,
    double maxHeight,
    VoidCallback? onTap,
  ) {
    const dayTitleFontSize = 24.0;
    const timeScaleFontSize = 24.0;
    const columnGap = 6.0;
    final columnWidth =
        (availableWidth - columnGap * (slot.columns - 1)) / slot.columns;
    final left = slot.column * (columnWidth + columnGap);
    final top = slot.startMinutes / 60 * hourHeight;
    final rawHeight = (slot.endMinutes - slot.startMinutes) / 60 * hourHeight;
    var height = rawHeight < minHeight ? minHeight : rawHeight;
    if (top + height > maxHeight) {
      height = maxHeight - top;
    }
    if (height < 0) {
      height = 0;
    }
    if (height == 0) {
      return const SizedBox.shrink();
    }

    final background = _parseEventColor(slot.event.color);
    final textColor = _eventTextColor(background);
    final subject = slot.event.subject.isNotEmpty ? slot.event.subject : '-';
    final timeRange = _formatEventTime(slot.event);
    final master = slot.event.masterName.isNotEmpty
        ? slot.event.masterName
        : '-';
    final durationMinutes = slot.endMinutes - slot.startMinutes;
    final eventFontSize =
        durationMinutes >= 60 ? dayTitleFontSize : timeScaleFontSize;

    return Positioned(
      top: top,
      left: left,
      width: columnWidth,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Material(
          color: background,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxFontSize = constraints.maxHeight / 1.1;
                  final safeFontSize = maxFontSize < eventFontSize
                      ? maxFontSize
                      : eventFontSize;
                  final lineHeight = safeFontSize * 1.1;
                  const spacing = 2.0;
                  final showTime =
                      constraints.maxHeight >= lineHeight * 2 + spacing;
                  final showMaster =
                      constraints.maxHeight >= lineHeight * 3 + spacing * 2;

                  return DefaultTextStyle(
                    style: TextStyle(
                      fontSize: safeFontSize,
                      height: 1.1,
                      color: textColor,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: safeFontSize,
                            height: 1.1,
                            color: textColor,
                          ),
                        ),
                        if (showTime) ...[
                          const SizedBox(height: spacing),
                          Text(
                            timeRange,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: textColor, height: 1.1),
                          ),
                        ],
                        if (showMaster) ...[
                          const SizedBox(height: spacing),
                          Text(
                            master,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: textColor, height: 1.1),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_EventSlot> _buildEventSlots(
    List<ScheduleEvent> events,
    int startHour,
    int endHour,
  ) {
    final slots = <_EventSlot>[];
    final dayStartMinutes = startHour * 60;
    final totalMinutes = (endHour - startHour) * 60;

    for (final event in events) {
      final start = event.startEvent;
      final finish = event.finishEvent;
      if (start == null || finish == null) {
        continue;
      }
      var startMinutes =
          (start.hour * 60 + start.minute - dayStartMinutes).toDouble();
      var endMinutes =
          (finish.hour * 60 + finish.minute - dayStartMinutes).toDouble();

      if (endMinutes <= 0 || startMinutes >= totalMinutes) {
        continue;
      }

      startMinutes = _clampDouble(startMinutes, 0, totalMinutes.toDouble());
      endMinutes = _clampDouble(endMinutes, 0, totalMinutes.toDouble());

      if (endMinutes <= startMinutes) {
        endMinutes = _clampDouble(startMinutes + 15, 0, totalMinutes.toDouble());
      }

      slots.add(
        _EventSlot(
          event: event,
          startMinutes: startMinutes,
          endMinutes: endMinutes,
        ),
      );
    }

    slots.sort((a, b) {
      final startCompare = a.startMinutes.compareTo(b.startMinutes);
      if (startCompare != 0) return startCompare;
      return a.endMinutes.compareTo(b.endMinutes);
    });

    final arranged = <_EventSlot>[];
    final group = <_EventSlot>[];
    var groupEnd = -1.0;

    void finalizeGroup() {
      if (group.isEmpty) return;
      _assignColumns(group);
      arranged.addAll(group);
      group.clear();
    }

    for (final slot in slots) {
      if (group.isEmpty) {
        group.add(slot);
        groupEnd = slot.endMinutes;
        continue;
      }
      if (slot.startMinutes < groupEnd) {
        group.add(slot);
        if (slot.endMinutes > groupEnd) {
          groupEnd = slot.endMinutes;
        }
      } else {
        finalizeGroup();
        group.add(slot);
        groupEnd = slot.endMinutes;
      }
    }
    finalizeGroup();

    return arranged;
  }

  void _assignColumns(List<_EventSlot> group) {
    group.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    final columnEnds = <double>[];

    for (final slot in group) {
      var columnIndex = -1;
      for (var i = 0; i < columnEnds.length; i++) {
        if (columnEnds[i] <= slot.startMinutes) {
          columnIndex = i;
          break;
        }
      }
      if (columnIndex == -1) {
        columnIndex = columnEnds.length;
        columnEnds.add(slot.endMinutes);
      } else {
        columnEnds[columnIndex] = slot.endMinutes;
      }
      slot.column = columnIndex;
    }

    final totalColumns = columnEnds.length;
    for (final slot in group) {
      slot.columns = totalColumns;
    }
  }

  double _clampDouble(double value, double min, double max) {
    if (value < min) return min;
    if (value > max) return max;
    return value;
  }

  double _timeLabelTop(double position) {
    final offset = position - 8;
    return offset < 0 ? 0 : offset;
  }

  String _formatDayTitle(DateTime day) {
    return DateFormat('d MMMM yyyy', 'ru_RU').format(day);
  }

  String _formatWeekdayHeader(DateTime day) {
    const weekNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final index = day.weekday - 1;
    if (index < 0 || index >= weekNames.length) {
      return '';
    }
    return weekNames[index];
  }

  String _formatShortDate(DateTime day) {
    return DateFormat('dd.MM.yyyy', 'ru_RU').format(day);
  }

  String _formatTimeLabel(int startHour, int offsetMinutes) {
    final totalMinutes = startHour * 60 + offsetMinutes;
    final hour = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '${hour.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }

  bool _isHourMark(int startHour, int offsetMinutes) {
    final totalMinutes = startHour * 60 + offsetMinutes;
    return totalMinutes % 60 == 0;
  }

  String _formatEventTime(ScheduleEvent event) {
    final start = event.startEvent;
    final finish = event.finishEvent;
    if (start == null || finish == null) {
      return '-';
    }
    final format = DateFormat('HH:mm', 'ru_RU');
    return '${format.format(start)} - ${format.format(finish)}';
  }

  Color _eventTextColor(Color background) {
    final luminance = background.computeLuminance();
    return luminance < 0.5 ? Colors.white : Colors.black;
  }

  Widget _buildWeekView() {
    if (_isLoading && _weekUsers.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_weekUsers.isEmpty) {
      return const Center(
        child: Text('Мастера не найдены', style: TextStyle(fontSize: 24)),
      );
    }

    final weekDays = _buildWeekDays(_focusedDay);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          _buildWeekHeader(weekDays.first, weekDays.last),
          const SizedBox(height: 8),
          Expanded(child: _buildWeekTable(weekDays)),
        ],
      ),
    );
  }

  Widget _buildWeekHeader(DateTime start, DateTime end) {
    final text = '${_formatShortDate(start)} - ${_formatShortDate(end)}';

    return Row(
      children: [
        IconButton(
          onPressed: () => _shiftWeek(-1),
          icon: const Text(
            '<',
            style: TextStyle(fontSize: 28, color: Colors.blue),
          ),
        ),
        Expanded(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          onPressed: () => _shiftWeek(1),
          icon: const Text(
            '>',
            style: TextStyle(fontSize: 28, color: Colors.blue),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekTable(List<DateTime> weekDays) {
    const cellSize = 56.0;
    const dayColumnWidth = 120.0;
    const headerStyle = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
    );

    final rows = <TableRow>[
      TableRow(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            alignment: Alignment.center,
            child: const Text(
              'Мастер',
              style: headerStyle,
              textAlign: TextAlign.center,
            ),
          ),
          for (final day in weekDays)
            Container(
              padding: const EdgeInsets.all(8),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatWeekdayHeader(day),
                    style: headerStyle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatShortDate(day),
                    style: const TextStyle(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
        ],
      ),
      for (final user in _weekUsers)
        TableRow(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              alignment: Alignment.centerLeft,
              child: Text(
                user.usersName.isNotEmpty ? user.usersName : user.email,
                style: const TextStyle(fontSize: 18),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            for (final day in weekDays)
              _buildWeekCell(
                user,
                day,
                cellSize,
              ),
          ],
        ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder.all(color: Colors.grey.shade300),
          columnWidths: {
            0: const FixedColumnWidth(180),
            for (var i = 1; i <= weekDays.length; i++)
              i: const FixedColumnWidth(dayColumnWidth),
          },
          children: rows,
        ),
      ),
    );
  }

  Widget _buildWeekCell(UserItem user, DateTime day, double size) {
    final events = _getEventsForDay(day)
        .where(
          (event) =>
              event.masterId == user.id ||
              (event.masterId == 0 && event.masterName == user.usersName),
        )
        .toList();

    return InkWell(
      onTap: () => _setSelectedDay(day, switchToDay: true),
      child: Container(
        height: size + 24,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(6),
        child: _buildWeekMarkers(events),
      ),
    );
  }

  Widget _buildWeekMarkers(List<ScheduleEvent> events) {
    if (events.isEmpty) {
      return const SizedBox.shrink();
    }
    final visibleEvents = events.take(6);
    return Wrap(
      spacing: 3,
      runSpacing: 3,
      children: [
        for (final event in visibleEvents)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: _parseEventColor(event.color),
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }

  Widget _buildMonthView() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _buildCalendar(),
    );
  }

  Widget _buildCalendar() {
    const dayHeaderTextStyle = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: Color(0xFF4F4F4F),
    );

    return TableCalendar<ScheduleEvent>(
      locale: 'ru_RU',
      firstDay: DateTime.utc(2020, 1, 1),
      lastDay: DateTime.utc(2035, 12, 31),
      focusedDay: _focusedDay,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      eventLoader: _getEventsForDay,
      onDaySelected: (selectedDay, focusedDay) {
        _setSelectedDay(selectedDay, switchToDay: true);
      },
      onPageChanged: (focusedDay) {
        _fetchEventsFor(focusedDay);
      },
      daysOfWeekHeight: 32,
      startingDayOfWeek: StartingDayOfWeek.monday,
      headerStyle: HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextFormatter: (date, locale) =>
            DateFormat('LLLL yyyy', 'ru_RU').format(date),
        titleTextStyle: dayHeaderTextStyle,
        leftChevronIcon: const Text('<', style: dayHeaderTextStyle),
        rightChevronIcon: const Text('>', style: dayHeaderTextStyle),
      ),
      daysOfWeekStyle: DaysOfWeekStyle(
        dowTextFormatter: (date, locale) =>
            DateFormat.E('ru_RU').format(date),
        weekdayStyle: dayHeaderTextStyle,
        weekendStyle: dayHeaderTextStyle,
      ),
      calendarStyle: CalendarStyle(
        outsideDaysVisible: true,
        cellMargin: EdgeInsets.zero,
        tableBorder: TableBorder.all(
          color: Colors.grey.shade300,
          width: 1,
        ),
        defaultTextStyle: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        weekendTextStyle: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        outsideTextStyle: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Color(0xFFAEAEAE),
        ),
        todayTextStyle: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Color(0xFFFAFAFA),
        ),
        selectedTextStyle: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Color(0xFFFAFAFA),
        ),
      ),
      calendarBuilders: CalendarBuilders<ScheduleEvent>(
        markerBuilder: (context, day, events) {
          if (events.isEmpty) {
            return null;
          }
          return _buildMarkers(events);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasBlockingError = _errorMessage != null && _eventsByDay.isEmpty;
    final isInitialLoading = _isLoading && _eventsByDay.isEmpty;
    final showTopLoader = _isLoading && !isInitialLoading;

    Widget content;
    if (isInitialLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (hasBlockingError) {
      content = Center(
        child: Text(
          'Ошибка загрузки событий: $_errorMessage',
          textAlign: TextAlign.center,
        ),
      );
    } else {
      switch (_selectedTabIndex) {
        case _tabDay:
          content = _buildDayView();
          break;
        case _tabWeek:
          content = _buildWeekView();
          break;
        case _tabMonth:
        default:
          content = _buildMonthView();
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(
          size: 36,
          color: Colors.white,
        ),
        title: const Text(
          'Scheduler',
          style: TextStyle(fontSize: 36, color: Colors.white),
        ),
        actions: [
          IconButton(
            onPressed: () => _openSchedulerEditor(),
            icon: const Icon(
              Icons.add_circle_outlined,
              size: 36,
              color: Colors.white,
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          if (showTopLoader) const LinearProgressIndicator(),
          Expanded(child: content),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        onTap: _onTabSelected,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.view_day),
            label: 'День',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.view_week),
            label: 'Неделя',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Месяц',
          ),
        ],
      ),
    );
  }
}

class _EventSlot {
  _EventSlot({
    required this.event,
    required this.startMinutes,
    required this.endMinutes,
  });

  final ScheduleEvent event;
  final double startMinutes;
  final double endMinutes;

  int column = 0;
  int columns = 1;
}
