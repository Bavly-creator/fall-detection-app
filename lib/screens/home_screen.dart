import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../services/permission_manager.dart';
import '../widgets/alert_card.dart';
import '../widgets/heart_rate_widget.dart';
import '../widgets/device_status_widget.dart';
import '../widgets/app_bottom_nav.dart';
import 'device_scan_screen.dart';
import 'kids_tracking_screen.dart';
import 'medical_analytics_screen.dart';
import 'parent_monitoring_screen.dart';
import '../services/sms_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _staggerController;
  late final List<Animation<double>> _fadeAnims;
  late final List<Animation<Offset>> _slideAnims;

  static const int _itemCount = 12;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _fadeAnims = List.generate(_itemCount, (i) {
      final start = i * 0.12;
      final end = (start + 0.35).clamp(0.0, 1.0);
      return CurvedAnimation(
        parent: _staggerController,
        curve: Interval(start, end, curve: Curves.easeOut),
      );
    });

    _slideAnims = List.generate(_itemCount, (i) {
      final start = i * 0.12;
      final end = (start + 0.35).clamp(0.0, 1.0);
      return Tween<Offset>(
        begin: const Offset(0, 0.12),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _staggerController,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        ),
      );
    });

    _staggerController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(() async {
        // Avoid forcing permission dialogs on every app open.
        // Request permissions contextually when a feature is used.
        // If BLE permissions are already granted, auto-connect silently.
        try {
          final hasBlePermissions = await PermissionManager.hasBlePermissions();
          if (!mounted || !hasBlePermissions) return;
          await context.read<AppState>().tryAutoConnectToLastDevice();
        } catch (e) {
          debugPrint('Home startup init failed: $e');
        }
      }());
    });
  }

  void _showStrokeDialog(BuildContext context, AppState appState) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.red.shade50,
          title: const Text(
            '⚠️ Possible stroke symptoms detected',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'If you feel chest pain, facial drooping, or arm weakness, take an aspirin (325mg) immediately and call emergency services.',
            style: TextStyle(fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () {
                appState.dismissStrokeAlert();
                Navigator.of(ctx).pop();
              },
              child: const Text(
                "I'm okay",
                style: TextStyle(color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () {
                SmsService.callEmergency(phoneNumber: appState.caregiverPhone);
                appState.dismissStrokeAlert();
                Navigator.of(ctx).pop();
              },
              child: const Text(
                'Call 911',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                SmsService.sendEmergency(
                  phoneNumber: appState.caregiverPhone,
                  message:
                      'URGENT: Patient is showing possible stroke symptoms (High HR, Low SpO2, unstable state).',
                  requireGps: true,
                );
                appState.dismissStrokeAlert();
                Navigator.of(ctx).pop();
              },
              child: const Text(
                'Notify Caregiver',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _staggerController.dispose();
    super.dispose();
  }

  Widget _animatedItem(int index, Widget child) {
    if (index < 0 ||
        index >= _fadeAnims.length ||
        index >= _slideAnims.length) {
      return child;
    }
    return FadeTransition(
      opacity: _fadeAnims[index],
      child: SlideTransition(position: _slideAnims[index], child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppState>();
    final isDarkMode = context.select<AppState, bool>((s) => s.isDarkMode);
    final alertActive = context.select<AppState, bool>((s) => s.alertActive);
    final isBleConnected = context.select<AppState, bool>(
      (s) => s.isBleConnected,
    );
    final isBleReconnecting = context.select<AppState, bool>(
      (s) => s.isBleReconnecting,
    );
    final confirmedFalls = context.select<AppState, int>(
      (s) => s.fallHistory.where((e) => e.status == 'CONFIRMED').length,
    );
    final falseAlarms = context.select<AppState, int>(
      (s) => s.fallHistory.where((e) => e.status == 'FALSE ALARM').length,
    );
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final heroGradient = LinearGradient(
      colors: [theme.colorScheme.tertiary, theme.colorScheme.primary],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    // Watch for Stroke Alert Trigger
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.showStrokeAlert) {
        _showStrokeDialog(context, appState);
        // Reset state after showing to avoid popping over and over
        appState.showStrokeAlert = false;
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'SmartBrace',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        actions: [
          IconButton(
            tooltip: isDarkMode ? 'Light mode' : 'Dark mode',
            icon: Icon(
              isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () {
              appState.toggleTheme();
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            _animatedItem(
              0,
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: heroGradient,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withAlpha(30)),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 22,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(35),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.health_and_safety_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SmartBrace',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Realtime fall + vital monitoring',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Alert card
            AnimatedSize(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              child: alertActive
                  ? const Padding(
                      padding: EdgeInsets.only(bottom: 20),
                      child: AlertCard(),
                    )
                  : const SizedBox.shrink(),
            ),

            // Smart Safety Check Card (NEW)
            Consumer<AppState>(
              builder: (context, state, _) {
                if (!state.isSmartSafetyActive) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Card(
                    color: Colors.orange.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.orange.shade300),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                color: Colors.orange.shade800,
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Smart Safety Check: Are you okay?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => state.confirmSmartSafetyOkay(),
                            child: const Text("I'm Okay"),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Medication Overdue Card (NEW)
            Consumer<AppState>(
              builder: (context, state, _) {
                if (!state.isMedicationOverdue) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    children: state.overdueMedicationIds.asMap().entries.map((
                      entry,
                    ) {
                      final i = entry.key;
                      final id = entry.value;
                      final name = state.overdueMedicationNames[i];
                      return Card(
                        elevation: 2,
                        color: theme.colorScheme.primaryContainer.withAlpha(
                          isDark ? 100 : 255,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: theme.colorScheme.primary.withAlpha(80),
                            width: 1.5,
                          ),
                        ),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withAlpha(40),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.medication_rounded,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            'Time to take $name',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          subtitle: Text(
                            'Tap confirm after taking it',
                            style: TextStyle(
                              color: theme.colorScheme.onPrimaryContainer
                                  .withAlpha(180),
                              fontSize: 13,
                            ),
                          ),
                          trailing: Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onPrimaryContainer
                                  .withAlpha(30),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: TextButton(
                              onPressed: () => state.confirmMedicationTaken(id),
                              child: Text(
                                'Confirmed',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),

            // Connect Device Button (when no device connected)
            if (!isBleConnected && !isBleReconnecting)
              _animatedItem(
                1,
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DeviceScanScreen(),
                        ),
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? theme.colorScheme.surfaceContainerHigh
                              : theme.colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.colorScheme.outline.withAlpha(120),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withAlpha(25),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.bluetooth_searching_rounded,
                                color: theme.colorScheme.tertiary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Connect Your Device',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Tap to scan for your ESP32 wearable',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Device status
            _animatedItem(
              2,
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: DeviceStatusWidget(),
              ),
            ),

            // Heart rate
            _animatedItem(
              3,
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: HeartRateWidget(),
              ),
            ),

            // AI Brain Status (NEW)
            _animatedItem(
              4,
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Consumer<AppState>(
                  builder: (context, appState, _) {
                    final prob = appState.aiFallProbability;
                    final label = appState.aiLabel;
                    Color color;
                    if (prob > 0.8) {
                      color = Colors.red;
                    } else if (prob > 0.5) {
                      color = Colors.orange;
                    } else {
                      color = Colors.blue;
                    }

                    return Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: color.withAlpha(30),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.psychology_rounded,
                                color: color,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'SmartBrace AI Brain',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${(prob * 100).toStringAsFixed(0)}%',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: color,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: prob,
                                      backgroundColor: color.withAlpha(30),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        color,
                                      ),
                                      minHeight: 6,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            // Role-based Monitoring Card
            _animatedItem(
              5,
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Consumer<AppState>(
                  builder: (context, appState, _) {
                    final isCaregiver =
                        appState.monitoringRole == MonitoringRole.caregiver;
                    final title = isCaregiver
                        ? 'Caregiver Monitoring'
                        : 'Patient Tracking';
                    final subtitle = isCaregiver
                        ? 'View patient live location and health'
                        : 'Broadcasting live GPS to caregiver';
                    final icon = isCaregiver
                        ? Icons.family_restroom
                        : Icons.location_history;
                    final color = isCaregiver ? Colors.indigo : Colors.purple;

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => isCaregiver
                                ? const ParentMonitoringScreen()
                                : const KidsTrackingScreen(),
                          ),
                        ),
                        child: Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              gradient: LinearGradient(
                                colors: [
                                  color.withOpacity(0.1),
                                  color.withOpacity(0.05),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(icon, color: color, size: 28),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        subtitle,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 18,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Medical Analytics Card
            _animatedItem(
              7,
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MedicalAnalyticsScreen(),
                      ),
                    ),
                    child: Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: [
                              Colors.teal.withValues(alpha: 0.1),
                              Colors.cyan.withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.teal.withAlpha(40),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.analytics_rounded,
                                color: Colors.teal,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Medical Analytics',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Risk analysis & health trends',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Stats row
            _animatedItem(
              8,
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        icon: Icons.warning_rounded,
                        value: confirmedFalls,
                        label: 'Total Falls',
                        color: Colors.red,
                        theme: theme,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _statCard(
                        icon: Icons.info_outline_rounded,
                        value: falseAlarms,
                        label: 'False Alarms',
                        color: Colors.orange,
                        theme: theme,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Blood Glucose Logger Card (NEW Feature 2)
            _animatedItem(
              9,
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.pink.withAlpha(40),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.bloodtype,
                            color: Colors.pink,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Blood Glucose',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              if (appState.glucoseLevel != null)
                                Text(
                                  'Last entry: ${appState.glucoseLevel} mg/dL',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              hintText: 'mg/dL',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                            ),
                            onSubmitted: (val) {
                              final d = double.tryParse(val);
                              if (d != null) {
                                appState.setGlucoseLevel(d);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Medication Summary Card
            _animatedItem(
              10,
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Consumer<AppState>(
                  builder: (context, state, _) {
                    return Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            icon: Icons.check_circle_outline_rounded,
                            value: state.takenCount,
                            label: 'Pills Taken',
                            color: Colors.green,
                            theme: theme,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _statCard(
                            icon: Icons.cancel_outlined,
                            value: state.missedCount,
                            label: 'Pills Missed',
                            color: Colors.orange,
                            theme: theme,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),

            // Simulate button
            _animatedItem(
              11,
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.errorContainer,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => appState.simulateFall(),
                  icon: const Icon(Icons.warning_rounded, size: 22),
                  label: const Text(
                    'SIMULATE FALL EVENT',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  Widget _statCard({
    required IconData icon,
    required int value,
    required String label,
    required Color color,
    required ThemeData theme,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Text(
                value.toString(),
                key: ValueKey(value),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
