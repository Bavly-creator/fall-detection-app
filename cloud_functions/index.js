const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const admin = require('firebase-admin');
const nodemailer = require('nodemailer');

admin.initializeApp();

function createMailer() {
  const gmailUser = (process.env.GMAIL_USER || '').trim();
  const gmailAppPassword = (process.env.GMAIL_APP_PASSWORD || '').trim();

  if (!gmailUser || !gmailAppPassword) {
    return null;
  }

  return nodemailer.createTransport({
    service: 'gmail',
    auth: {
      user: gmailUser,
      pass: gmailAppPassword,
    },
  });
}

exports.onSafetyAlertCreated = onDocumentCreated(
  'users/{childDeviceId}/safety_alerts/{alertId}',
  async (event) => {
    const alert = event.data?.data();
    if (!alert) return;

    const parentDeviceId = (alert.parentDeviceId || '').trim();
    if (!parentDeviceId) return;

    const parentDoc = await admin
      .firestore()
      .collection('users')
      .doc(parentDeviceId)
      .get();

    if (!parentDoc.exists) return;

    const parentData = parentDoc.data() || {};
    const token = (parentData.fcmToken || '').trim();
    if (!token) return;

    const hr = Number(alert.heartRate || 0).toFixed(0);
    const spo2 = Number(alert.spo2 || 0).toFixed(1);
    const fall = alert.fallDetected ? 'YES' : 'NO';
    const mapsUrl = String(alert.mapsUrl || '');
    const reason = String(alert.alertReason || 'Safety Alert');

    const message = {
      token,
      notification: {
        title: `Kids Safety Alert: ${reason}`,
        body: `HR ${hr} bpm | SpO2 ${spo2}% | Fall ${fall}`,
      },
      data: {
        childDeviceId: String(alert.childDeviceId || ''),
        alertLevel: String(alert.alertLevel || 'danger'),
        alertReason: reason,
        heartRate: String(alert.heartRate || ''),
        spo2: String(alert.spo2 || ''),
        fallDetected: String(alert.fallDetected || false),
        latitude: String(alert.latitude || ''),
        longitude: String(alert.longitude || ''),
        mapsUrl,
        triggerType: String(alert.triggerType || ''),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'kids_safety_alerts',
          clickAction: 'FLUTTER_NOTIFICATION_CLICK',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
          },
        },
      },
    };

    await admin.messaging().send(message);
  },
);

exports.onEmailAlertCreated = onDocumentCreated(
  'users/{userId}/email_alerts/{alertId}',
  async (event) => {
    const alert = event.data?.data();
    if (!alert) return;

    const recipientEmail = String(alert.recipientEmail || '').trim();
    const subject = String(alert.subject || '').trim();
    const body = String(alert.body || '').trim();

    if (!recipientEmail || !subject || !body) {
      await event.data?.ref.set(
        {
          status: 'failed',
          error: 'Missing recipientEmail/subject/body',
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      return;
    }

    const mailer = createMailer();
    if (!mailer) {
      await event.data?.ref.set(
        {
          status: 'failed',
          error: 'GMAIL_USER/GMAIL_APP_PASSWORD not configured',
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      return;
    }

    try {
      await mailer.sendMail({
        from: process.env.GMAIL_USER,
        to: recipientEmail,
        subject,
        text: body,
      });

      await event.data?.ref.set(
        {
          status: 'sent',
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
    } catch (err) {
      await event.data?.ref.set(
        {
          status: 'failed',
          error: String(err),
          processedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
    }
  },
);
