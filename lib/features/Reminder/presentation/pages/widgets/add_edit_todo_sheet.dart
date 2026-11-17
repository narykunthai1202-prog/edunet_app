import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/todo_item.dart';
import '../theme/app_colors.dart';

/// Modal sheet to create or edit a task with rich settings:
/// - Title & Icon/Emoji (e.g. ☀️ Morning activation)
/// - Time of day (Morning, Afternoon, Evening, Night)
/// - Date picker (e.g. Jan 9, 2026)
/// - Duration (e.g. 1h 15m)
/// - Repeat (e.g. Daily, Weekly)
/// - Specific Alarm Time & Local Notification Reminder (Preserved!)
/// - Color palette (Preserved!)
/// - Sub-tasks list with ADD NEW + button
class AddEditTodoSheet extends StatefulWidget {
  final DateTime date;
  final TodoItem? existing;

  const AddEditTodoSheet({super.key, required this.date, this.existing});

  /// Convenience helper to open the sheet
  static Future<TodoItem?> show(
    BuildContext context, {
    required DateTime date,
    TodoItem? existing,
  }) {
    return showModalBottomSheet<TodoItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddEditTodoSheet(date: date, existing: existing),
    );
  }

  @override
  State<AddEditTodoSheet> createState() => _AddEditTodoSheetState();
}

class _AddEditTodoSheetState extends State<AddEditTodoSheet> {
  late final TextEditingController _titleController;
  late DateTime _selectedDate;
  late Color _selectedColor;
  late bool _hasReminder;
  TimeOfDay? _selectedTime;

  // New features matching the design
  late String _selectedIcon;
  late String _selectedTimeOfDay;
  late String _selectedDuration;
  late String _selectedRepeat;
  late List<SubTask> _subTasks;

  static const List<String> _availableIcons = [
    '☀️', '🌅', '💧', '🏃', '🍳', '📝', '☕', '📚', '💻', '🎯',
    '🌙', '🧘', '⏰', '🚶‍♂️', '🍎', '💪', '🧹', '🎨', '🎵', '🛒',
    '💊', '📖', '🚿', '🥗', '🚲', '🛌', '🏋️', '🛁', '🎧', '⚡',
  ];

  static const List<String> _timeOfDayOptions = [
    'Morning',
    'Afternoon',
    'Evening',
    'Night',
    'Anytime',
  ];

  static const List<String> _durationOptions = [
    '15m',
    '30m',
    '45m',
    '1h',
    '1h 15m',
    '1h 30m',
    '2h',
    '3h',
  ];

  static const List<String> _repeatOptions = [
    'None',
    'Daily',
    'Weekdays',
    'Weekly',
    'Monthly',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _selectedDate = existing?.date ?? widget.date;
    _selectedColor = existing?.color ?? AppColors.todoPalette.first;
    _hasReminder = existing?.hasReminder ?? false;
    _selectedTime = _parseTime(existing?.time);

    _selectedIcon = existing?.icon ?? '☀️';
    _selectedTimeOfDay = existing?.timeOfDay ?? 'Morning';
    _selectedDuration = existing?.duration ?? '1h 15m';
    _selectedRepeat = existing?.repeat ?? 'Daily';
    _subTasks = existing != null
        ? List<SubTask>.from(existing.subTasks.map((s) => s.copyWith()))
        : [];
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(am|pm)?$',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (match == null) return null;
    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final meridiem = match.group(3)?.toLowerCase();
    if (meridiem == 'pm' && hour != 12) hour += 12;
    if (meridiem == 'am' && hour == 12) hour = 0;
    if (hour > 23 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) {
    final hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour12:$minute $period';
  }

  String _formatDateLabel(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _timeOfDayIcon(String tod) {
    switch (tod.toLowerCase()) {
      case 'morning':
        return '☀️';
      case 'afternoon':
        return '🌤️';
      case 'evening':
        return '🌇';
      case 'night':
        return '🌙';
      default:
        return '✨';
    }
  }

  // Pick task emoji
  Future<void> _pickIcon() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Choose icon',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _availableIcons.map((icon) {
                  final isSelected = icon == _selectedIcon;
                  return GestureDetector(
                    onTap: () => Navigator.pop(ctx, icon),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF8B7FF5).withValues(alpha: 0.18)
                            : const Color(0xFFF3F4F8),
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: const Color(0xFF8B7FF5), width: 2)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(icon, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );

    if (chosen != null) {
      setState(() => _selectedIcon = chosen);
    }
  }

  // Pick Time of Day
  Future<void> _pickTimeOfDay() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Time of day',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              ..._timeOfDayOptions.map((opt) {
                final isSelected = opt == _selectedTimeOfDay;
                return ListTile(
                  leading: Text(_timeOfDayIcon(opt), style: const TextStyle(fontSize: 20)),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF8B7FF5) : const Color(0xFF1E232C),
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_rounded, color: Color(0xFF8B7FF5))
                      : null,
                  onTap: () => Navigator.pop(ctx, opt),
                );
              }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (chosen != null) {
      setState(() => _selectedTimeOfDay = chosen);
    }
  }

  // Pick Date
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: const Color(0xFF8B7FF5),
              ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // Pick Duration
  Future<void> _pickDuration() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Duration',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              ..._durationOptions.map((opt) {
                final isSelected = opt == _selectedDuration;
                return ListTile(
                  leading: const Icon(Icons.access_time_rounded, size: 20),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF8B7FF5) : const Color(0xFF1E232C),
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_rounded, color: Color(0xFF8B7FF5))
                      : null,
                  onTap: () => Navigator.pop(ctx, opt),
                );
              }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (chosen != null) {
      setState(() => _selectedDuration = chosen);
    }
  }

  // Pick Repeat
  Future<void> _pickRepeat() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Repeat frequency',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              ..._repeatOptions.map((opt) {
                final isSelected = opt == _selectedRepeat;
                return ListTile(
                  leading: const Icon(Icons.sync_rounded, size: 20),
                  title: Text(
                    opt,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF8B7FF5) : const Color(0xFF1E232C),
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_rounded, color: Color(0xFF8B7FF5))
                      : null,
                  onTap: () => Navigator.pop(ctx, opt),
                );
              }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (chosen != null) {
      setState(() => _selectedRepeat = chosen);
    }
  }

  // Pick exact time for push notification (preserved feature)
  Future<void> _pickExactTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: const Color(0xFF8B7FF5),
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _hasReminder = true;
      });
    }
  }

  void _clearExactTime() {
    setState(() {
      _selectedTime = null;
      _hasReminder = false;
    });
  }

  // Subtask management
  Future<void> _addNewSubTaskDialog() async {
    final textController = TextEditingController();
    String subtaskIcon = '📝';

    final result = await showDialog<SubTask>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Add Sub-task',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: textController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'e.g. Drink a glass of water',
                      filled: true,
                      fillColor: const Color(0xFFF3F4F8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Select icon:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['🤸‍♂️', '💧', '🚶‍♂️', '🍳', '📝', '☕', '📚', '🎯', '🍎', '🧘'].map((ic) {
                        final isSel = ic == subtaskIcon;
                        return GestureDetector(
                          onTap: () {
                            setDialogState(() => subtaskIcon = ic);
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isSel
                                  ? const Color(0xFF8B7FF5).withValues(alpha: 0.2)
                                  : const Color(0xFFF3F4F8),
                              shape: BoxShape.circle,
                              border: isSel
                                  ? Border.all(color: const Color(0xFF8B7FF5), width: 2)
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(ic, style: const TextStyle(fontSize: 18)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF8B7FF5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    final text = textController.text.trim();
                    if (text.isEmpty) return;
                    Navigator.pop(
                      ctx,
                      SubTask(
                        id: const Uuid().v4(),
                        title: text,
                        icon: subtaskIcon,
                      ),
                    );
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        _subTasks.add(result);
      });
    }
  }

  void _toggleSubTaskDone(int index) {
    setState(() {
      _subTasks[index].done = !_subTasks[index].done;
    });
  }

  void _deleteSubTask(int index) {
    setState(() {
      _subTasks.removeAt(index);
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final todo = TodoItem(
      id: widget.existing?.id ?? const Uuid().v4(),
      title: title,
      date: _selectedDate,
      time: _selectedTime != null ? _formatTime(_selectedTime!) : null,
      color: _selectedColor,
      done: widget.existing?.done ?? false,
      hasReminder: _hasReminder && _selectedTime != null,
      timeOfDay: _selectedTimeOfDay,
      duration: _selectedDuration,
      repeat: _selectedRepeat,
      icon: _selectedIcon,
      subTasks: _subTasks,
    );

    Navigator.of(context).pop(todo);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF4F5F9), // Soft background
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // 1. TOP BAR (X close, Title, ✓ save)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Left X close button in white circle
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF1E232C),
                      size: 22,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),

                // Center Title
                Text(
                  isEditing ? 'Edit task' : 'Add task',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E232C),
                  ),
                ),

                // Right ✓ checkmark button in purple circle
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Color(0xFF8B7FF5), // Purple action button
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ),

          // SCROLLABLE BODY
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // CARD 1: Task Title & Emoji Icon
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _titleController,
                            autofocus: !isEditing,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1E232C),
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Task title',
                              hintStyle: TextStyle(
                                color: Color(0xFF9EA3B0),
                                fontSize: 18,
                              ),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (_) => _save(),
                          ),
                        ),
                        // Emoji icon picker button
                        GestureDetector(
                          onTap: _pickIcon,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7ED),
                              borderRadius: BorderRadius.circular(21),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _selectedIcon,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // CARD 2: Settings (Time of day, Date, Duration, Repeat, Exact Alarm & Color)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // 1. Time of day
                        _buildSettingRow(
                          label: 'Time of day',
                          badge: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF2EB),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _timeOfDayIcon(_selectedTimeOfDay),
                                  style: const TextStyle(fontSize: 14),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _selectedTimeOfDay,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF333333),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          onTap: _pickTimeOfDay,
                        ),

                        const Divider(height: 1, color: Color(0xFFF1F2F6)),

                        // 2. Date
                        _buildSettingRow(
                          label: 'Date',
                          badge: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 15,
                                  color: Color(0xFF1E232C),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _formatDateLabel(_selectedDate),
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E232C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          onTap: _pickDate,
                        ),

                        const Divider(height: 1, color: Color(0xFFF1F2F6)),

                        // 3. Duration
                        _buildSettingRow(
                          label: 'Duration',
                          badge: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: Color(0xFF1E232C),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _selectedDuration,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E232C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          onTap: _pickDuration,
                        ),

                        const Divider(height: 1, color: Color(0xFFF1F2F6)),

                        // 4. Repeat
                        _buildSettingRow(
                          label: 'Repeat',
                          badge: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.sync_rounded,
                                  size: 16,
                                  color: Color(0xFF1E232C),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _selectedRepeat,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E232C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          onTap: _pickRepeat,
                        ),

                        const Divider(height: 1, color: Color(0xFFF1F2F6)),

                        // 5. Exact Reminder Time (Preserved feature!)
                        _buildSettingRow(
                          label: 'Alarm reminder',
                          badge: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _selectedTime != null
                                  ? const Color(0xFF8B7FF5).withValues(alpha: 0.12)
                                  : const Color(0xFFF4F5F9),
                              borderRadius: BorderRadius.circular(20),
                              border: _selectedTime != null
                                  ? Border.all(
                                      color: const Color(0xFF8B7FF5),
                                      width: 1,
                                    )
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _selectedTime != null
                                      ? Icons.notifications_active_rounded
                                      : Icons.notifications_none_rounded,
                                  size: 15,
                                  color: _selectedTime != null
                                      ? const Color(0xFF8B7FF5)
                                      : const Color(0xFF1E232C),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _selectedTime != null
                                      ? _formatTime(_selectedTime!)
                                      : 'Add time',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: _selectedTime != null
                                        ? const Color(0xFF8B7FF5)
                                        : const Color(0xFF1E232C),
                                  ),
                                ),
                                if (_selectedTime != null) ...[
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: _clearExactTime,
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: Color(0xFF8B7FF5),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          onTap: _pickExactTime,
                        ),

                        // Switch card when exact time is set
                        if (_selectedTime != null) ...[
                          const Divider(height: 1, color: Color(0xFFF1F2F6)),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                const Text(
                                  'Notify at exact time',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF1E232C),
                                  ),
                                ),
                                const Spacer(),
                                Switch(
                                  value: _hasReminder,
                                  activeThumbColor: const Color(0xFF8B7FF5),
                                  onChanged: (val) {
                                    setState(() => _hasReminder = val);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],

                        const Divider(height: 1, color: Color(0xFFF1F2F6)),

                        // 6. Color selection (Preserved feature!)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              const Text(
                                'Tag color',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1E232C),
                                ),
                              ),
                              const Spacer(),
                              Row(
                                children: AppColors.todoPalette.map((col) {
                                  final isSel =
                                      col.toARGB32() == _selectedColor.toARGB32();
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() => _selectedColor = col);
                                    },
                                    child: Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      width: isSel ? 28 : 22,
                                      height: isSel ? 28 : 22,
                                      decoration: BoxDecoration(
                                        color: col,
                                        shape: BoxShape.circle,
                                        border: isSel
                                            ? Border.all(
                                                color: Colors.black,
                                                width: 2,
                                              )
                                            : null,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // CARD 3: Sub-tasks Section
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      'Sub-tasks',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E232C),
                      ),
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Subtask items
                        if (_subTasks.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                'No sub-tasks yet. Break down this task below!',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ),
                          )
                        else
                          ...List.generate(_subTasks.length, (idx) {
                            final st = _subTasks[idx];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9FAFD),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFEFF0F4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Icon badge
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEEF0FA),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      st.icon,
                                      style: const TextStyle(fontSize: 18),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Title
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _toggleSubTaskDone(idx),
                                      child: Text(
                                        st.title,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: st.done
                                              ? Colors.grey
                                              : const Color(0xFF1E232C),
                                          decoration: st.done
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Drag / Dots handle or Delete
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 28,
                                      minHeight: 28,
                                    ),
                                    icon: const Icon(
                                      Icons.more_vert_rounded,
                                      size: 18,
                                      color: Color(0xFF9E9E9E),
                                    ),
                                    onPressed: () => _deleteSubTask(idx),
                                  ),
                                ],
                              ),
                            );
                          }),

                        const SizedBox(height: 6),

                        // ADD NEW + button
                        Center(
                          child: InkWell(
                            onTap: _addNewSubTaskDialog,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F8),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ADD NEW',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                      color: Color(0xFF555555),
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: Color(0xFF555555),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required String label,
    required Widget badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E232C),
              ),
            ),
            badge,
          ],
        ),
      ),
    );
  }
}
