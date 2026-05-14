import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/medication.dart';
import 'sms_service.dart';

class MedicationService {
  static const String _prefsKey = 'medications';
  static const String _takenKeyPrefix = 'med_taken_';

  static Future<List<Medication>> loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString(_prefsKey);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    try {
      final List<dynamic> list = json.decode(jsonStr);
      return list.map((m) => Medication.fromMap(m)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> markAsTaken(String medId) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T')[0];
    await prefs.setString('$_takenKeyPrefix$medId', today);
  }

  static Future<bool> isTakenToday(String medId) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T')[0];
    return prefs.getString('$_takenKeyPrefix$medId') == today;
  }

  /// Checks medications and sends SMS if any are overdue by 2 minutes without being marked as taken.
  static Future<void> checkOverdueMedications({
    required String patientName,
    required String caregiverPhone,
  }) async {
    if (caregiverPhone.trim().isEmpty) return;

    final meds = await loadMedications();
    final now = DateTime.now();
    final today = now.toIso8601String().split('T')[0];
    final prefs = await SharedPreferences.getInstance();

    for (final med in meds) {
      // Create a DateTime for today at the medication's hour and minute
      final scheduledTime = DateTime(
        now.year,
        now.month,
        now.day,
        med.hour,
        med.minute,
      );

      // If the scheduled time was within the last 30 minutes (to avoid sending for old meds)
      // and it was at least 2 minutes ago.
      final diff = now.difference(scheduledTime);
      if (diff.inMinutes >= 2 && diff.inMinutes < 30) {
        final taken = await isTakenToday(med.id);
        if (!taken) {
          // Check if we already sent an alert for this med today
          final lastAlertKey = 'med_alert_sent_${med.id}';
          if (prefs.getString(lastAlertKey) != today) {
            debugPrint('MedicationService: sending alert for ${med.name}');
            final ok = await SmsService.sendTextAlert(
              phoneNumber: caregiverPhone,
              message:
                  'URGENT: $patientName has not confirmed taking their medication (${med.name}) scheduled for ${med.hour.toString().padLeft(2, '0')}:${med.minute.toString().padLeft(2, '0')}. Please check in.',
              allowLaunchFallback: false,
            );
            if (ok) {
              await prefs.setString(lastAlertKey, today);
            }
          }
        }
      }
    }
  }

  static Future<void> sendMissedAlert({
    required String patientName,
    required String caregiverPhone,
    required String medName,
  }) async {
    if (caregiverPhone.trim().isEmpty) return;

    await SmsService.sendTextAlert(
      phoneNumber: caregiverPhone,
      message:
          'URGENT: $patientName has MISSED their medication: $medName. The alert was ignored for over 2 minutes.',
      allowLaunchFallback: false,
    );
  }
}
