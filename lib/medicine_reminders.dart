import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class MedicineReminders {
  MedicineReminders._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    timezone_data.initializeTimeZones();
    timezone.setLocalLocation(timezone.getLocation('Africa/Cairo'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
  }

  /// The schedule field accepts 24-hour times separated by commas, e.g. 08:00, 20:30.
  static Future<int> scheduleDaily(List<Map<String, String>> medicines) async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await _plugin.cancelAll();

    var scheduledCount = 0;
    for (var medicineIndex = 0;
        medicineIndex < medicines.length;
        medicineIndex++) {
      final medicine = medicines[medicineIndex];
      final name = medicine['name']?.trim() ?? '';
      final dose = medicine['dose']?.trim() ?? '';
      final times = (medicine['schedule'] ?? '')
          .split(RegExp(r'[,،;\s]+'))
          .where((value) => value.isNotEmpty);

      var timeIndex = 0;
      for (final value in times) {
        final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value);
        if (match == null) continue;
        final hour = int.parse(match.group(1)!);
        final minute = int.parse(match.group(2)!);
        if (hour > 23 || minute > 59) continue;

        final now = timezone.TZDateTime.now(timezone.local);
        var next = timezone.TZDateTime(
          timezone.local,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        if (!next.isAfter(now)) next = next.add(const Duration(days: 1));

        await _plugin.zonedSchedule(
          medicineIndex * 100 + timeIndex,
          'موعد الدواء',
          dose.isEmpty ? 'حان موعد $name' : 'حان موعد $name — الجرعة: $dose',
          next,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'medicine_reminders',
              'تذكير الأدوية',
              channelDescription: 'تذكير يومي بمواعيد الأدوية التي أدخلها المستخدم',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
        timeIndex++;
        scheduledCount++;
      }
    }
        return scheduledCount;
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
