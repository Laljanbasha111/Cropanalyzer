import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzData;

class NotificationService {
  // Singleton pattern
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
  FlutterLocalNotificationsPlugin();

  // Notification channel IDs
  static const String highPriorityChannelId = 'high_priority_channel';
  static const String defaultChannelId = 'default_channel';
  static const String lowPriorityChannelId = 'low_priority_channel';

  // Initialization
  Future<void> initialize(BuildContext context) async {
    tzData.initializeTimeZones();

    const AndroidInitializationSettings androidInitSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings iosInitSettings =
    DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      onDidReceiveLocalNotification: (id, title, body, payload) async {
        onNotificationTap(payload);
      },
    );

    final InitializationSettings initSettings = InitializationSettings(
      android: androidInitSettings,
      iOS: iosInitSettings,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        onNotificationTap(response.payload);
      },
    );

    await _createNotificationChannels();
  }

  // Request permissions
  Future<void> requestPermissions() async {
    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestPermission();

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  // Create Android notification channels
  Future<void> _createNotificationChannels() async {
    const AndroidNotificationChannel highPriorityChannel =
    AndroidNotificationChannel(
      highPriorityChannelId,
      'High Priority Notifications',
      description: 'Used for alerts and warnings',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('alert_sound'),
    );

    const AndroidNotificationChannel defaultChannel = AndroidNotificationChannel(
      defaultChannelId,
      'Default Notifications',
      description: 'Used for reminders and updates',
      importance: Importance.defaultImportance,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('default_sound'),
    );

    const AndroidNotificationChannel lowPriorityChannel =
    AndroidNotificationChannel(
      lowPriorityChannelId,
      'Low Priority Notifications',
      description: 'Used for general updates',
      importance: Importance.low,
    );

    final androidPlugin = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(highPriorityChannel);
      await androidPlugin.createNotificationChannel(defaultChannel);
      await androidPlugin.createNotificationChannel(lowPriorityChannel);
    }
  }

  // Get notification details
  NotificationDetails _getNotificationDetails({
    String channelId = defaultChannelId,
    String? sound,
  }) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      'Crop Analyzer Notifications',
      channelDescription: 'Notifications for Crop Analyzer app',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: sound != null
          ? RawResourceAndroidNotificationSound(sound)
          : const RawResourceAndroidNotificationSound('default_sound'),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction('view', 'View Details'),
        const AndroidNotificationAction('snooze', 'Snooze'),
        const AndroidNotificationAction('done', 'Mark as Done'),
        const AndroidNotificationAction('dismiss', 'Dismiss',
            cancelNotification: true),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      categoryIdentifier: 'CROP_ANALYZER_CATEGORY',
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }

  // Show instant notification
  Future<void> showNotification(String title, String body) async {
    await _flutterLocalNotificationsPlugin.show(
      0,
      title,
      body,
      _getNotificationDetails(channelId: defaultChannelId),
    );
  }

  // Show notification with payload
  Future<void> showNotificationWithPayload(
      String title, String body, String payload) async {
    await _flutterLocalNotificationsPlugin.show(
      1,
      title,
      body,
      _getNotificationDetails(channelId: defaultChannelId),
      payload: payload,
    );
  }

  // Schedule one-time notification
  Future<void> scheduleNotification(
      int id, String title, String body, DateTime scheduledDate) async {
    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        _getNotificationDetails(channelId: defaultChannelId),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }

  // Schedule daily notification
  Future<void> scheduleDailyNotification(
      int id, String title, String body, Time time) async {
    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        _nextInstanceOfTime(time),
        _getNotificationDetails(channelId: defaultChannelId),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling daily notification: $e');
    }
  }

  // Schedule weekly notification
  Future<void> scheduleWeeklyNotification(
      int id, String title, String body, Day day, Time time) async {
    try {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        _nextInstanceOfWeekday(day, time),
        _getNotificationDetails(channelId: defaultChannelId),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling weekly notification: $e');
    }
  }

  // Cancel specific notification
  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  // Get active notifications (Android 12+)
  Future<List<ActiveNotification>> getActiveNotifications() async {
    final androidPlugin = _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await androidPlugin?.getActiveNotifications() ?? [];
  }

  // Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  // Handle notification tap
  void onNotificationTap(String? payload) {
    if (payload == null) return;
    try {
      final data = parsePayload(payload);
      final type = data['type'];
      final id = data['id'];

      // Example navigation logic
      switch (type) {
        case 'crop':
          debugPrint('Navigate to Crop Details: $id');
          break;
        case 'disease':
          debugPrint('Navigate to Disease Details: $id');
          break;
        case 'weather':
          debugPrint('Navigate to Weather Screen');
          break;
        case 'fertilizer':
          debugPrint('Navigate to Fertilizer Schedule');
          break;
        case 'harvest':
          debugPrint('Navigate to Harvest Details');
          break;
        default:
          debugPrint('Unknown notification type');
      }
    } catch (e) {
      debugPrint('Error handling notification tap: $e');
    }
  }

  // Parse payload JSON
  Map<String, dynamic> parsePayload(String payload) {
    try {
      return jsonDecode(payload);
    } catch (_) {
      return {'type': 'unknown', 'data': payload};
    }
  }

  // Helper: next instance of time
  tz.TZDateTime _nextInstanceOfTime(Time time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, time.hour, time.minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  // Helper: next instance of weekday
  tz.TZDateTime _nextInstanceOfWeekday(Day day, Time time) {
    tz.TZDateTime scheduledDate = _nextInstanceOfTime(time);
    while (scheduledDate.weekday != day.value) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  // Example notification types
  Future<void> showCropWateringReminder() async {
    await showNotificationWithPayload(
      'Watering Reminder',
      'Time to water your crops!',
      jsonEncode({'type': 'crop', 'action': 'water'}),
    );
  }

  Future<void> showDiseaseDetectionAlert() async {
    await showNotificationWithPayload(
      'Disease Alert',
      'Possible disease detected in your field!',
      jsonEncode({'type': 'disease', 'action': 'view'}),
    );
  }

  Future<void> showWeatherWarning() async {
    await showNotificationWithPayload(
      'Weather Warning',
      'Heavy rain expected tomorrow. Take precautions.',
      jsonEncode({'type': 'weather', 'action': 'view'}),
    );
  }

  Future<void> showFertilizerReminder() async {
    await showNotificationWithPayload(
      'Fertilizer Reminder',
      'Apply fertilizer today for optimal growth.',
      jsonEncode({'type': 'fertilizer', 'action': 'apply'}),
    );
  }

  Future<void> showHarvestNotification() async {
    await showNotificationWithPayload(
      'Harvest Time',
      'Your crops are ready for harvest!',
      jsonEncode({'type': 'harvest', 'action': 'view'}),
    );
  }
}