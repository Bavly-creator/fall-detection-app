import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';
import 'sms_service.dart';

class FollowUpService {
  static const String _prefState = 'follow_up_state';
  static const String _prefStartTime = 'follow_up_start_time_ms';

  // State definitions:
  // 0 = none
  // 1 = timer started, waiting for 10 min to send Local Notification
  // 2 = Local Notification sent, waiting 5 more min (15 total) to send SMS

  static Future<void> startFollowUp() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefState, 1);
    await prefs.setInt(_prefStartTime, DateTime.now().millisecondsSinceEpoch);
    debugPrint('FollowUpService: Started follow-up timer.');
  }

  static Future<void> confirmOkay() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefState, 0);
    debugPrint('FollowUpService: User confirmed OK. Event logged.');
    // Here we can log the event to an analytics/history service if needed.
  }

  /// Called periodically from BackgroundMonitorService.
  static Future<void> processFollowUpTick({
    required String patientName,
    required String caregiverPhone,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final state = prefs.getInt(_prefState) ?? 0;
    if (state == 0) return;

    final startMs = prefs.getInt(_prefStartTime) ?? 0;
    if (startMs == 0) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final diffMs = nowMs - startMs;
    final diffMinutes = diffMs / (1000 * 60);

    if (state == 1 && diffMinutes >= 10.0) {
      // 10 minutes passed -> Send local notification
      debugPrint(
        'FollowUpService: 10 minutes passed. Sending check-in notification.',
      );
      await NotificationService.showFollowUpCheckIn();
      await prefs.setInt(_prefState, 2);
    } else if (state == 2 && diffMinutes >= 15.0) {
      // 15 minutes total passed without confirmation -> Send SMS
      debugPrint('FollowUpService: 15 minutes passed. Sending SOS SMS.');

      final msg =
          '⚠️ ${patientName.isEmpty ? 'Patient' : patientName} received a health alert 15 minutes ago and has not responded. Please check on them.';

      final ok = await SmsService.sendEmergency(
        phoneNumber: caregiverPhone,
        message: msg,
        requireGps: true,
      );

      if (ok) {
        debugPrint('FollowUpService: SMS Sent successfully.');
      }

      // Reset state so it doesn't trigger again
      await prefs.setInt(_prefState, 0);
    }
  }
}
