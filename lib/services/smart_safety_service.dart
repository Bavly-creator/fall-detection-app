import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_service.dart';
import 'sms_service.dart';
import 'health_rules_service.dart';
import 'medical_analysis_service.dart';

class SmartSafetyService {
  static const String _prefCheckActive = 'safety_check_active';
  static const String _prefCheckStartTime = 'safety_check_start_ms';
  static const String _prefCheckReason = 'safety_check_reason';
  static const String _prefLastAlertTime = 'safety_last_alert_ms';

  /// Evaluates current state and triggers a safety check if anything is "abnormal".
  static Future<void> evaluateSafety({
    required double heartRate,
    required double spo2,
    required double battery,
    required String activity,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    // Antispam cooldown: don't start a new check if one was finished very recently (e.g. 5 mins)
    final lastAlertMs = prefs.getInt(_prefLastAlertTime) ?? 0;
    final now = DateTime.now();
    if (now.millisecondsSinceEpoch - lastAlertMs < 5 * 60 * 1000) {
      return;
    }

    final isActive = prefs.getBool(_prefCheckActive) ?? false;
    if (isActive) return;

    String? reason;

    // Rule 1: Vital Signs
    if (HealthRulesService.isAbnormalVitals(heartRate: heartRate, spo2: spo2)) {
      reason =
          'Abnormal vital signs (HR: ${heartRate.toInt()}, SpO2: ${spo2.toInt()}%)';
    }
    // Rule 2: Low Battery
    else if (battery > 0 && battery < 10) {
      reason = 'Device battery is critically low (${battery.toInt()}%)';
    }
    // Rule 4: Smart Risk Assessment
    else {
      final assessment = MedicalAnalysisService.calculateRiskAssessment();
      if (assessment.riskLevel == 'HIGH' ||
          assessment.riskLevel == 'CRITICAL') {
        reason =
            'AI detected high health risk: ${assessment.riskFactors.first}';
      }
    }

    if (reason != null) {
      await _startCheck(reason);
    }
  }

  static Future<void> _startCheck(String reason) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefCheckActive, true);
    await prefs.setInt(
      _prefCheckStartTime,
      DateTime.now().millisecondsSinceEpoch,
    );
    await prefs.setString(_prefCheckReason, reason);

    await NotificationService.showPredictiveAlert(
      'Smart Safety Alert: $reason. Are you okay? Tap to confirm.',
    );
    debugPrint('SmartSafetyService: Alert triggered - $reason');
  }

  static Future<void> confirmOkay() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefCheckActive, false);
    await prefs.setInt(
      _prefLastAlertTime,
      DateTime.now().millisecondsSinceEpoch,
    );
    debugPrint('SmartSafetyService: User confirmed OK.');
  }

  static Future<void> processTick({
    required String patientName,
    required String caregiverPhone,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final isActive = prefs.getBool(_prefCheckActive) ?? false;
    if (!isActive) return;

    final startMs = prefs.getInt(_prefCheckStartTime) ?? 0;
    if (startMs == 0) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - startMs >= 2 * 60 * 1000) {
      // 2 minutes passed without confirmation
      final reason =
          prefs.getString(_prefCheckReason) ?? 'Unspecified safety concern';
      debugPrint(
        'SmartSafetyService: 2 minutes passed. Sending SMS for: $reason',
      );

      final msg =
          'URGENT SMART ALERT: $patientName did not respond to a safety check after 2 minutes.\nReason: $reason.\nPlease check on them immediately.';

      await SmsService.sendTextAlert(
        phoneNumber: caregiverPhone,
        message: msg,
        allowLaunchFallback: false,
      );

      // Reset so we don't spam SMS, but set last alert time to cool down
      await prefs.setBool(_prefCheckActive, false);
      await prefs.setInt(
        _prefLastAlertTime,
        DateTime.now().millisecondsSinceEpoch,
      );
    }
  }
}
