# SmartBrace Fall Detection App

> **Intelligent Wearable Fall Detection System** with Real-Time Alerts, Health Monitoring, and Guardian Safety Features

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Arduino](https://img.shields.io/badge/Arduino-00878F?style=for-the-badge&logo=arduino&logoColor=white)](https://www.arduino.cc)
[![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)
[![TensorFlow](https://img.shields.io/badge/TensorFlow-FF6F00?style=for-the-badge&logo=tensorflow&logoColor=white)](https://www.tensorflow.org)

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [System Architecture](#system-architecture)
- [Hardware Setup](#hardware-setup)
- [Firmware Installation](#firmware-installation)
- [Flutter App Setup](#flutter-app-setup)
- [Configuration](#configuration)
- [Kids Safety Monitoring](#kids-safety-monitoring)
- [Usage](#usage)
- [Technology Stack](#technology-stack)
- [File Structure](#file-structure)
- [Contributing](#contributing)
- [License](#license)

---

## 🎯 Overview

**SmartBrace** is a comprehensive fall detection and health monitoring system designed for elderly care, athletes, and anyone requiring continuous safety monitoring. The system combines a wearable ESP32-C3 device with advanced sensors and a Flutter mobile app to provide:

- **Real-time fall detection** using 3-stage ML-powered algorithm
- **Continuous vital signs monitoring** (heart rate, SpO2, acceleration)
- **Automatic emergency alerts** to caregivers via Firebase Cloud Messaging
- **Live location tracking** with Google Maps integration
- **Kids safety monitoring** with periodic location updates and AI-powered assistance

---

## ✨ Features

### Wearable Device (ESP32-C3)
- ✅ Real-time fall detection using 3-stage acceleration analysis (freefall → impact → orientation)
- ✅ Heart rate and blood oxygen (SpO2) monitoring via MAX30102 sensor
- ✅ 9-DOF motion tracking (accelerometer + gyroscope)
- ✅ Low-power operation with LiPo battery (~48 hours runtime)
- ✅ BLE communication with the mobile app
- ✅ On-device OLED display showing vital signs and status
- ✅ Vibration motor feedback for alerts and confirmations
- ✅ Push button for false alarm cancellation
- ✅ 15-second cancel window for manual dismissal

### Flutter Mobile App
- ✅ Real-time vital signs display (HR, SpO2, tilt, acceleration)
- ✅ BLE device scanning and connection management
- ✅ Firebase authentication and cloud sync
- ✅ Live caregiver dashboard with device status
- ✅ Emergency alert notifications (FCM)
- ✅ WiFi configuration push-over-air to device
- ✅ Kids safety mode with periodic location updates (foreground + background)
- ✅ Interactive Google Maps integration for location tracking
- ✅ AI-powered chat assistant (Gemini AI integration)
- ✅ Offline data logging and sync
- ✅ Comprehensive health analytics and charts

### AI & Machine Learning
- ✅ On-device TFLite fall detection inference (low latency, offline)
- ✅ Gemini AI integration for health insights and support chat
- ✅ Activity recognition with custom ML models
- ✅ Real-time data analysis and anomaly detection

### Backend & Cloud
- ✅ Firebase Cloud Firestore for real-time data sync
- ✅ Firebase Authentication (email/password)
- ✅ Firebase Cloud Messaging (FCM) for push notifications
- ✅ Cloud Functions for alert processing and escalation
- ✅ Email notifications for critical alerts

---

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────┐
│                  Flutter Mobile App                     │
│  (Caregiver Dashboard + Kids Safety Monitoring)         │
└────────┬────────────────────────────────┬────────────────┘
         │ BLE                           │ Firebase
         │ (Heart Rate, SpO2, Falls)     │ (Real-time Sync,
         │                               │  Notifications)
┌────────▼────────────────────────────────▼────────────────┐
│              Firebase Backend Infrastructure             │
│  ┌────────────────┐  ┌──────────────┐  ┌──────────────┐  │
│  │ Cloud Firestore│  │ Cloud        │  │ Authentication
│  │ (Data Store)   │  │ Functions    │  │ (Multi-user)  │
│  └────────────────┘  └──────────────┘  └──────────────┘  │
└─────────────────────────────────────────────────────────┘
         ▲
         │ Email Alerts
         │
┌────────┴─────────────────────────────────────────────────┐
│        ESP32-C3 Wearable Device & Sensors                │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │
│  │ MPU6050      │  │ MAX30102     │  │ OLED Display │   │
│  │ (Accel/Gyro)│  │ (HR/SpO2)    │  │ (Status)     │   │
│  └──────────────┘  └──────────────┘  └──────────────┘   │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │
│  │ Battery ADC  │  │ Vibration    │  │ Push Button  │   │
│  │ Monitoring   │  │ Motor        │  │ (Dismiss)    │   │
│  └──────────────┘  └──────────────┘  └──────────────┘   │
│                                                          │
│  On-Device ML: TFLite Fall Detection Model              │
│  - 3-stage detection pipeline                           │
│  - Real-time inference (<100ms)                         │
│  - Low memory footprint                                 │
└──────────────────────────────────────────────────────────┘
```

---

## 🔧 Hardware Setup

### Required Components

| Component | Specification | Quantity |
|-----------|--------------|----------|
| **Microcontroller** | ESP32-C3 Super Mini | 1 |
| **IMU Sensor** | MPU6050 (6-axis) | 1 |
| **Health Sensor** | MAX30102 (HR + SpO2) | 1 |
| **Display** | 0.96" I2C OLED (SSD1306) | 1 |
| **Power** | LiPo 3.7V 500mAh | 1 |
| **Charger** | TP4056 USB-C Module | 1 |
| **Output** | 3V Vibration Motor | 1 |
| **Button** | 6mm Tactile Push Button | 1 |
| **Connectors** | Breadboard + Jumper Wires | As needed |

### Pin Configuration (ESP32-C3)

```
┌─────────────────────────────────────┐
│          ESP32-C3 Super Mini        │
├─────────────────────────────────────┤
│ GPIO8  (I2C SDA)  ──→ MPU6050 SDA   │
│ GPIO9  (I2C SCL)  ──→ MPU6050 SCL   │
│ GPIO8  (I2C SDA)  ──→ MAX30102 SDA  │
│ GPIO9  (I2C SCL)  ──→ MAX30102 SCL  │
│ GPIO8  (I2C SDA)  ──→ OLED SDA      │
│ GPIO9  (I2C SCL)  ──→ OLED SCL      │
├─────────────────────────────────────┤
│ GPIO3  ──→ Vibration Motor IN       │
│ GPIO2  ──→ Push Button (w/ pull-up) │
│ GPIO0  ──→ Battery Divider (100k)   │
│ 3V3    ──→ Sensor/OLED VCC          │
│ GND    ──→ Common Ground            │
└─────────────────────────────────────┘
```

### Wiring Notes
- **I2C Bus**: MPU6050, MAX30102, and OLED share GPIO8 (SDA) and GPIO9 (SCL)
- **Voltage**: Keep all sensors at 3.3V (not 5V)
- **Battery**: Use voltage divider (100k/100k) to monitor battery via GPIO0 ADC
- **TP4056 Charging**: Output connects to system power rail; USB-C for charging
- **Push Button**: Connect between GPIO2 and GND; uses `INPUT_PULLUP` mode

---

## ⚡ Firmware Installation

### Prerequisites
1. **Arduino IDE** installed with ESP32 board support
2. **Arduino Libraries**:
   ```
   - Adafruit MPU6050
   - SparkFun MAX3010x Pulse and Proximity Sensor Library
   - U8g2
   - ESP32 BLE Arduino
   ```

### Steps
1. Open `arduino/fall_detection_esp32.ino` in Arduino IDE
2. Select Board: **ESP32C3 Dev Module**
3. Select Port: (your ESP32's COM port)
4. Upload the sketch to the device

### BLE Protocol Specification

**Service UUID**: `12345678-1234-1234-1234-123456789abc`

| Characteristic | UUID | Format | Example |
|---|---|---|---|
| **Sensor Data** (Read/Notify) | `...abe` | `HR:72,SPO2:98.3,TILT:3.2,ACC:1.02,BATT:87,FALL:0,WIFI:1` | HR=72 bpm, SpO2=98.3% |
| **Fall Alert** (Read/Notify) | `...abd` | Binary: `[fallFlag, hrHigh, hrLow, tiltAngle, accelMag*10]` | Structured fall alert |
| **WiFi Config** (Write) | `...abf` | `SSID=<name>;PASS=<password>;URL=<endpoint>` | App → Device config |

### Fall Detection Algorithm
1. **Stage 1 (Freefall)**: Sudden acceleration drop below threshold
2. **Stage 2 (Impact)**: High acceleration spike detected
3. **Stage 3 (Orientation)**: Device orientation changes >45° from vertical
4. **Cancel Window**: 15 seconds to dismiss via push button before full alert

---

## 📱 Flutter App Setup

### Prerequisites
- Flutter 3.11.1+ with Dart SDK
- Android SDK (API level 21+) or iOS 14+
- Firebase account with configured project

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/Bavly-creator/fall-detection-app.git
   cd fall-detection-app
   ```

2. **Get dependencies**:
   ```bash
   flutter pub get
   ```

3. **Configure build variables**:
   ```bash
   cp dart_define.local.example.json dart_define.local.json
   ```

4. **Run on Android**:
   ```bash
   flutter run -d android --dart-define-from-file=dart_define.local.json
   ```

5. **Run on iOS**:
   ```bash
   flutter run -d ios --dart-define-from-file=dart_define.local.json
   ```

### Project Structure

```
lib/
├── main.dart                 # App entry point
├── firebase_options.dart     # Firebase configuration
├── models/                   # Data models (Sensor, User, etc.)
├── screens/                  # UI screens (Dashboard, Settings, etc.)
├── services/                 # Business logic (BLE, Firebase, Geolocation)
├── utils/                    # Helper functions and constants
└── widgets/                  # Reusable UI components

android/                      # Android native code
ios/                         # iOS native code
web/                         # Web support
windows/                     # Windows desktop support
linux/                       # Linux desktop support
macos/                       # macOS desktop support

ml/                          # ML model training scripts
arduino/                     # ESP32-C3 firmware
assets/                      # Images, icons, and ML models
```

---

## ⚙️ Configuration

### Firebase Setup

1. Create a Firebase project at [firebase.google.com](https://firebase.google.com)
2. Enable these services:
   - Authentication (Email/Password)
   - Cloud Firestore
   - Cloud Messaging (FCM)
   - Storage

3. Download `google-services.json` for Android:
   ```
   Place in: android/app/google-services.json
   ```

4. Download `GoogleService-Info.plist` for iOS:
   ```
   Place in: ios/Runner/
   ```

### Environment Variables

Create `dart_define.local.json`:

```json
{
  "GEMINI_API_KEY": "your_gemini_api_key_here",
  "FIREBASE_STORAGE_BUCKET": "your-project.appspot.com"
}
```

⚠️ **Never commit this file** — it contains sensitive keys.

### WiFi Configuration (In-App)

1. Open app → **Profile & Settings** → **WiFi Settings**
2. Enter SSID and password
3. Enter server URL for data uploads
4. Tap **Save** — settings are pushed to device over BLE

---

## 👶 Kids Safety Monitoring

The app includes a dedicated **Kids Safety Mode** for parental monitoring:

- **Continuous GPS Tracking**: Foreground + background location updates
- **5-Minute Updates**: Periodic location reports to Firebase
- **Immediate Alerts**: Emergency events trigger instant notifications
- **BLE Wearable Fusion**: Device vital signs + phone location combined
- **FCM Notification Pipeline**: Cloud Functions process and escalate alerts
- **Live Map Dashboard**: Real-time parent view of child location and status

**Full setup guide**: See [KIDS_SAFETY_SETUP.md](KIDS_SAFETY_SETUP.md)

---

## 🚀 Usage

### Getting Started

1. **Power on the wearable** — OLED displays initial status
2. **Open Flutter app** on your smartphone
3. **Scan for devices** — BLE scan shows "SmartBrace" or similar
4. **Connect to device** — Tap to establish BLE connection
5. **View live vitals** — Dashboard shows HR, SpO2, acceleration
6. **Configure WiFi** (optional) — Send device WiFi credentials

### Emergency Response

**If a fall is detected**:
1. Wearable vibrates and shows alert on OLED
2. 15-second cancel window — press button to dismiss false alarm
3. After 15 seconds, alert sent to Firebase
4. App receives FCM notification
5. Caregiver can view alert details and device location

### Gemini AI Assistant (Optional)

- Enable in **Settings** → **AI Chat**
- Chat with AI for health tips, emergency guidance, medication reminders
- Requires valid Gemini API key in `dart_define.local.json`

---

## 🛠️ Technology Stack

| Layer | Technologies |
|-------|--------------|
| **Frontend** | Flutter, Dart, Provider (State Management) |
| **Mobile Services** | BLE (flutter_blue_plus), Geolocation, Background Services |
| **Backend** | Firebase (Firestore, Auth, FCM), Cloud Functions |
| **ML/AI** | TensorFlow Lite, Google Generative AI (Gemini) |
| **Hardware** | ESP32-C3, Arduino, FreeRTOS |
| **Sensors** | MPU6050 (IMU), MAX30102 (HR/SpO2), ADC (Battery) |
| **Data** | CSV export, Real-time Firestore sync |

---

## 📂 File Structure

Key files and their purposes:

```
fall_detection_app/
├── README.md                 # This file
├── KIDS_SAFETY_SETUP.md      # Kids monitoring setup guide
├── USER_MANUAL.md            # End-user documentation
├── pubspec.yaml              # Dart/Flutter dependencies
├── analysis_options.yaml     # Linting rules
├── dart_define.local.json    # Environment variables (DO NOT COMMIT)
│
├── lib/
│   ├── main.dart             # App initialization
│   ├── firebase_options.dart # Firebase config
│   ├── services/
│   │   ├── ble_service.dart      # BLE communication
│   │   ├── firebase_service.dart # Firebase integration
│   │   ├── geolocation_service.dart # GPS tracking
│   │   └── ai_service.dart       # Gemini AI integration
│   ├── screens/              # UI pages
│   ├── models/               # Data classes
│   └── utils/                # Helpers and constants
│
├── arduino/
│   └── fall_detection_esp32.ino  # Microcontroller firmware
│
├── ml/
│   ├── train_fall_model.py   # Fall detection model training
│   ├── train_activity_model.py   # Activity recognition training
│   └── data/                 # Training datasets
│
├── assets/
│   ├── models/               # TFLite models
│   └── icons/                # App icons
│
├── android/                  # Android build files
├── ios/                      # iOS build files
├── web/                      # Web support
├── windows/                  # Windows desktop support
├── linux/                    # Linux desktop support
└── macos/                    # macOS desktop support
```

---

## 🤝 Contributing

Contributions are welcome! To contribute:

1. **Fork** the repository
2. **Create** a feature branch: `git checkout -b feature/your-feature`
3. **Commit** changes: `git commit -m "Add your feature"`
4. **Push** to branch: `git push origin feature/your-feature`
5. **Open** a Pull Request

Please ensure:
- Code follows Dart/Flutter style guidelines
- All tests pass (`flutter test`)
- Sensitive data (API keys, secrets) are not committed
- Documentation is updated

---

## 📄 License

This project is licensed under the **MIT License** — see [LICENSE](LICENSE) file for details.

---

## 📞 Support & Contact

For issues, questions, or suggestions:
- 🐛 **Bug Reports**: Open an issue on GitHub
- 💬 **Discussions**: Use GitHub Discussions for questions
- 📧 **Email**: [Contact maintainer]

---

## 🙏 Acknowledgments

- **Firebase** for cloud infrastructure
- **Google Generative AI** (Gemini) for AI features
- **Flutter Community** for excellent packages
- **Arduino** for microcontroller support
- **TensorFlow** for ML capabilities

---

**Made with ❤️ for Safety & Care**
