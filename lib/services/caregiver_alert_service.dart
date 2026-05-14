import 'package:intl/intl.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'sms_service.dart';

class CaregiverAlertService {
  CaregiverAlertService._();

  static Future<bool> sendFallDetectedAlerts({
    required String patientName,
    required String caregiverPhone,
    required String caregiverEmail,
    required double heartRate,
    required double tiltAngle,
    required double spo2,
    required DateTime fallTime,
    String? gpsLocation,
    String? mapsUrl,
  }) async {
    bool smsSent = false;
    bool emailSent = false;

    if (caregiverPhone.trim().isNotEmpty) {
      smsSent = await SmsService.sendFallAlert(
        phoneNumber: caregiverPhone,
        patientName: patientName,
        heartRate: heartRate,
        tiltAngle: tiltAngle,
        spo2: spo2,
        fallTime: fallTime,
        gpsLocation: gpsLocation,
        mapsUrl: mapsUrl,
        requireGps: false,
      );
    }

    if (caregiverEmail.trim().isNotEmpty) {
      final formattedTime = DateFormat(
        'MMM dd, yyyy - hh:mm a',
      ).format(fallTime);
      final emailBody = StringBuffer()
        ..writeln('FALL ALERT')
        ..writeln('Patient: $patientName')
        ..writeln('Time: $formattedTime')
        ..writeln('Heart Rate: ${heartRate.toInt()} BPM')
        ..writeln('SpO2: ${spo2.toStringAsFixed(1)}%')
        ..writeln('Tilt Angle: ${tiltAngle.toStringAsFixed(1)} deg')
        ..writeln('GPS: ${gpsLocation ?? 'Unavailable'}');

      if (mapsUrl != null && mapsUrl.isNotEmpty) {
        emailBody.writeln('Map: $mapsUrl');
      }

      emailBody
        ..writeln()
        ..writeln('Immediate attention may be required.')
        ..write('- Fall Detection System');

      emailSent = await sendEmailAlert(
        toEmail: caregiverEmail,
        subject: 'Critical Fall Alert - $patientName',
        body: emailBody.toString(),
      );
    }

    return smsSent || emailSent;
  }

  static Future<bool> sendCriticalHealthAssessmentAlert({
    required String patientName,
    required String caregiverPhone,
    required String caregiverEmail,
    required int age,
    required String heartDisease,
    required String spo2Level,
    required DateTime alertTime,
  }) async {
    final formattedTime = DateFormat(
      'MMM dd, yyyy - hh:mm a',
    ).format(alertTime);

    final message = StringBuffer()
      ..writeln('CRITICAL HEALTH ALERT')
      ..writeln('Patient: $patientName')
      ..writeln('Age: $age')
      ..writeln('Heart Disease: $heartDisease')
      ..writeln('SpO2 Status: $spo2Level')
      ..writeln('Time: $formattedTime')
      ..writeln()
      ..writeln('This patient has been classified as CRITICAL.')
      ..write('- SmartBrace Medical App');

    bool smsSent = false;
    bool emailSent = false;

    if (caregiverPhone.trim().isNotEmpty) {
      smsSent = await SmsService.sendTextAlert(
        phoneNumber: caregiverPhone,
        message: message.toString(),
      );
    }

    if (caregiverEmail.trim().isNotEmpty) {
      emailSent = await sendEmailAlert(
        toEmail: caregiverEmail,
        subject: 'Critical Medical Result - $patientName',
        body: message.toString(),
      );
    }

    return smsSent || emailSent;
  }

  static Future<bool> sendEmailAlert({
    required String toEmail,
    required String subject,
    required String body,
  }) async {
    final recipient = toEmail.trim();
    if (recipient.isEmpty) return false;

    try {
      final smtpServer = gmail(
        'khayrat.h2024@gmail.com',
        'yuzt gtya aabw wixm',
      );

      final message = Message()
        ..from = const Address('khayrat.h2024@gmail.com', 'Kings Safety App')
        ..recipients.add(recipient)
        ..subject = subject
        ..text = body;

      await send(message, smtpServer);
      return true;
    } catch (_) {
      return false;
    }
  }
}
