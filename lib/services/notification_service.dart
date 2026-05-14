import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'voice_service.dart';
import 'ble_service.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _isInitialized = false;

  /// Application context may not be available in background isolate.
  static Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final tzi = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzi.identifier));
      }
    } catch (_) {
      // Fallback if failing
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false, // We request manually
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    final InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    // Provide a handler for when a notification is tapped
    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          _onDidReceiveBackgroundNotificationResponse,
    );

    _isInitialized = true;
  }

  static Future<void> requestPermissions() async {
    if (Platform.isIOS) {
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } else if (Platform.isAndroid) {
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  @pragma('vm:entry-point')
  static void _onDidReceiveBackgroundNotificationResponse(
    NotificationResponse response,
  ) {
    _handlePayload(response.payload, response.actionId);
  }

  static void _onDidReceiveNotificationResponse(NotificationResponse response) {
    _handlePayload(response.payload, response.actionId);
  }

  static void _handlePayload(String? payload, String? actionId) {
    if (payload == null) return;

    // We will handle 'medication_taken' and 'follow_up_ok' outside or here by SharedPreferences
    debugPrint('Notification tapped with payload: $payload, action: $actionId');
  }

  static Future<void> showPredictiveAlert(String message) async {
    const androidDetails = AndroidNotificationDetails(
      'predictive_alerts',
      'Predictive Alerts',
      channelDescription: 'Early warnings based on AI and vitals',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      color: Colors.orange,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentSound: true,
      presentBadge: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    await _notificationsPlugin.show(
      id: 1001,
      title: 'Health Warning',
      body: message,
      notificationDetails: details,
    );

    // Voice, Haptic & Bracelet
    unawaited(VoiceService.speak("Health warning: $message"));
    unawaited(HapticFeedback.vibrate());
    unawaited(BleService.sendVibrateCommand());
  }

  static Future<void> showLowGlucoseAlert() async {
    const androidDetails = AndroidNotificationDetails(
      'glucose_alerts',
      'Glucose Alerts',
      importance: Importance.high,
      priority: Priority.high,
      color: Colors.red,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id: 1002,
      title: 'Low Blood Sugar',
      body: '🍬 Your blood sugar is low. Please eat something now.',
      notificationDetails: details,
    );

    unawaited(
      VoiceService.speak(
        "Attention: Your blood sugar is low. Please eat something now.",
      ),
    );
    unawaited(HapticFeedback.heavyImpact());
  }

  static Future<void> showFollowUpCheckIn() async {
    const androidDetails = AndroidNotificationDetails(
      'follow_up_channel',
      'Follow-Up Check-In',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      color: Colors.blue,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'im_okay_action',
          'I\'m okay',
          showsUserInterface: true,
        ),
      ],
    );
    const details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      id: 1003,
      title: 'Health Check-In',
      body: 'Are you feeling okay? Tap to confirm.',
      notificationDetails: details,
      payload: 'follow_up',
    );

    unawaited(VoiceService.speak("Health check-in: Are you feeling okay?"));
    unawaited(HapticFeedback.mediumImpact());
  }

  static Future<void> showFollowUpMedicationCheck(String medName) async {
    const androidDetails = AndroidNotificationDetails(
      'medication_alerts',
      'Medication Alerts',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      id: 2000 + medName.hashCode.abs() % 1000,
      title: 'Medication Reminder',
      body: 'Reminder: Did you take your $medName?',
      notificationDetails: details,
      payload: 'med_$medName',
    );
  }

  /// Schedule daily medication reminder
  static Future<void> scheduleMedicationReminder({
    required String id,
    required String name,
    required String dose,
    required int hour,
    required int minute,
  }) async {
    final int notificationId = id.hashCode;

    const androidDetails = AndroidNotificationDetails(
      'medication_reminders',
      'Medication Reminders',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
    );
    const details = NotificationDetails(android: androidDetails);

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _notificationsPlugin.zonedSchedule(
      id: notificationId,
      title: 'Medication Reminder',
      body: '💊 Time to take your $name — $dose',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'med_$id',
    );

    // Note: We can't speak from here if we are in background,
    // but the app state timer will handle it when open.
  }

  static Future<void> cancelMedicationReminder(String id) async {
    await _notificationsPlugin.cancel(id: id.hashCode);
  }

  static Future<void> cancelAll() async {
    await _notificationsPlugin.cancelAll();
  }
}
