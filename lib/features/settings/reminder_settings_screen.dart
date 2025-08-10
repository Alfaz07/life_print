import 'package:flutter/material.dart';
import '../../core/services/notification_service.dart';

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});
  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  bool _dailyEnabled = false;
  TimeOfDay _dailyTime = const TimeOfDay(hour: 20, minute: 0);
  bool _weeklyEnabled = false;
  int _weeklyDay = DateTime.sunday;
  TimeOfDay _weeklyTime = const TimeOfDay(hour: 18, minute: 0);

  Future<void> _pickTime({required bool isDaily}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isDaily ? _dailyTime : _weeklyTime,
    );
    if (picked != null) {
      setState(() {
        if (isDaily) {
          _dailyTime = picked;
        } else {
          _weeklyTime = picked;
        }
      });
    }
  }

  void _toggleDaily(bool value) async {
    setState(() => _dailyEnabled = value);
    if (value) {
      await NotificationService.scheduleDailyReminder(
        hour: _dailyTime.hour,
        minute: _dailyTime.minute,
        title: 'Record a Memory',
        body: 'Preserve a new memory in LifePrint today!',
      );
    } else {
      await NotificationService.cancelNotification(0);
    }
  }

  void _toggleWeekly(bool value) async {
    setState(() => _weeklyEnabled = value);
    if (value) {
      await NotificationService.scheduleWeeklyReminder(
        weekday: _weeklyDay,
        hour: _weeklyTime.hour,
        minute: _weeklyTime.minute,
        title: 'Family Reflection',
        body: 'Share a story or chat with your digital self!',
      );
    } else {
      await NotificationService.cancelNotification(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders & Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          SwitchListTile(
            value: _dailyEnabled,
            onChanged: _toggleDaily,
            title: const Text('Daily Memory Reminder'),
            subtitle: Text(
              'Remind me every day at ${_dailyTime.format(context)}',
            ),
            secondary: const Icon(Icons.calendar_today),
          ),
          if (_dailyEnabled)
            ListTile(
              title: const Text('Change Time'),
              trailing: Text(_dailyTime.format(context)),
              onTap: () => _pickTime(isDaily: true),
            ),
          const Divider(),
          SwitchListTile(
            value: _weeklyEnabled,
            onChanged: _toggleWeekly,
            title: const Text('Weekly Family Reflection'),
            subtitle: Text(
              'Remind me every week on ${_weekdayName(_weeklyDay)} at ${_weeklyTime.format(context)}',
            ),
            secondary: const Icon(Icons.family_restroom),
          ),
          if (_weeklyEnabled)
            ListTile(
              title: const Text('Change Day & Time'),
              trailing: Text(
                '${_weekdayName(_weeklyDay)}, ${_weeklyTime.format(context)}',
              ),
              onTap: () async {
                final pickedDay = await showDialog<int>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: const Text('Select Day'),
                    children: [
                      for (int i = 1; i <= 7; i++)
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(context, i),
                          child: Text(_weekdayName(i)),
                        ),
                    ],
                  ),
                );
                if (pickedDay != null) {
                  setState(() => _weeklyDay = pickedDay);
                }
                _pickTime(isDaily: false);
              },
            ),
        ],
      ),
    );
  }

  String _weekdayName(int weekday) {
    const names = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return names[weekday % 8];
  }
}
