import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 1001;
  static const String _reminderChannelId = 'expense_tracker_notifications';
  static const String _budgetChannelId = 'expense_tracker_budget_alerts';

  static bool _initialized = false;
  static Timer? _windowsReminderTimer;
  static tz.Location? _dhaka;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  static bool get _isSupportedPlatform => _isAndroid || _isWindows;

  /// Initialize local notifications safely across Android, Windows, and Web.
  static Future<void> initialize() async {
    if (_initialized || !_isSupportedPlatform) return;

    try {
      tz_data.initializeTimeZones();
      _dhaka = tz.getLocation('Asia/Dhaka');

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      final windowsSettings = WindowsInitializationSettings(
        appName: 'Smart Expense Tracker',
        appUserModelId: 'com.example.expense_tracker',
        guid: 'd49b0314-ee7a-4626-bf79-97cdb8a991bb',
      );

      final initializationSettings = InitializationSettings(
        android: androidSettings,
        windows: windowsSettings,
      );

      await _plugin.initialize(
        settings: initializationSettings,
      );

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService initialization skipped: $e');
    }
  }

  /// Enable daily reminders and request notification permission on Android.
  static Future<bool> enableNotifications() async {
    if (kIsWeb) {
      // Budget alerts appear in-app on Web; OS scheduling is native-only.
      return true;
    }

    await initialize();
    if (!_initialized) return false;

    if (_isAndroid) {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        final notificationPermission =
            await androidPlugin.requestNotificationsPermission();

        if (notificationPermission == false) {
          return false;
        }

        final exactAlarmPermission =
            await androidPlugin.requestExactAlarmsPermission();

        await _scheduleAndroidReminder(
          exactAlarmGranted: exactAlarmPermission == true,
        );
      }
    } else if (_isWindows) {
      _scheduleWindowsReminder();
    }

    return true;
  }

  /// Disable scheduled daily reminders.
  static Future<void> disableNotifications() async {
    _windowsReminderTimer?.cancel();
    _windowsReminderTimer = null;

    if (!_initialized) return;

    try {
      await _plugin.cancel(id: _dailyReminderId);
    } catch (e) {
      debugPrint('Failed to cancel reminder notification: $e');
    }
  }

  static Future<void> _scheduleAndroidReminder({
    required bool exactAlarmGranted,
  }) async {
    final location = _dhaka ?? tz.UTC;
    final now = tz.TZDateTime.now(location);

    var scheduledDate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      22,
      0,
    );

    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _plugin.cancel(id: _dailyReminderId);

    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: 'Daily Expense Reminder',
      body: 'Don\'t forget to log today\'s income & expenses!',
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannelId,
          'Expense Tracker Reminders',
          channelDescription: 'Daily expense entry reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: exactAlarmGranted
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static void _scheduleWindowsReminder() {
    _windowsReminderTimer?.cancel();

    final location = _dhaka ?? tz.UTC;
    final now = tz.TZDateTime.now(location);

    var nextReminder = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      22,
      0,
    );

    if (!nextReminder.isAfter(now)) {
      nextReminder = nextReminder.add(const Duration(days: 1));
    }

    final duration = nextReminder.difference(now);

    _windowsReminderTimer = Timer(duration, () async {
      await showDailyReminder();
      _scheduleWindowsReminder();
    });
  }

  /// Show daily reminder immediately.
  static Future<void> showDailyReminder() async {
    if (!_isSupportedPlatform) return;
    await initialize();
    if (!_initialized) return;

    await _plugin.show(
      id: _dailyReminderId,
      title: 'Daily Expense Reminder',
      body: 'Don\'t forget to log today\'s income & expenses!',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannelId,
          'Expense Tracker Reminders',
          channelDescription: 'Daily expense entry reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        windows: WindowsNotificationDetails(),
      ),
    );
  }

  /// Trigger a high-priority notification when a category budget is exceeded.
  static Future<void> showBudgetExceeded({
    required int notificationId,
    required String category,
    required double spent,
    required double limit,
    required String currencySymbol,
  }) async {
    if (!_isSupportedPlatform) return;
    await initialize();
    if (!_initialized) return;

    final exceededBy = (spent - limit).clamp(0, double.infinity);

    try {
      if (_isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
      }

      await _plugin.show(
        id: 2000 + (notificationId.abs() % 10000),
        title: 'Budget Limit Crossed — $category',
        body:
            'Your $category budget limit ($currencySymbol${limit.toStringAsFixed(0)}) '
            'has been crossed! Spent: $currencySymbol${spent.toStringAsFixed(0)} '
            '(+$currencySymbol${exceededBy.toStringAsFixed(0)} over).',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _budgetChannelId,
            'Budget Limit Alerts',
            channelDescription: 'Alerts when spending crosses a category budget',
            importance: Importance.max,
            priority: Priority.high,
          ),
          windows: WindowsNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Budget exceeded notification failed: $e');
    }
  }
}
