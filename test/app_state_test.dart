import 'package:flutter_test/flutter_test.dart';
import 'package:fall_detection_app/services/app_state.dart';

void main() {
  group('AppState MonitoringRole Tests', () {
    test('MonitoringRoleX wireValue returns correct string', () {
      expect(MonitoringRole.patient.wireValue, 'patient');
      expect(MonitoringRole.caregiver.wireValue, 'caregiver');
      expect(MonitoringRole.none.wireValue, 'none');
    });

    test('MonitoringRoleX.fromWire returns correct role', () {
      expect(MonitoringRoleX.fromWire('patient'), MonitoringRole.patient);
      expect(MonitoringRoleX.fromWire('PATIENT'), MonitoringRole.patient);
      expect(MonitoringRoleX.fromWire('caregiver'), MonitoringRole.caregiver);
      expect(MonitoringRoleX.fromWire('CAREGIVER'), MonitoringRole.caregiver);
      expect(MonitoringRoleX.fromWire('none'), MonitoringRole.none);
      expect(
        MonitoringRoleX.fromWire('unknown'),
        MonitoringRole.none,
      ); // default fallback
    });
  });

  group('AppState Initialization Logic', () {
    test('Initial state values', () {
      final appState = AppState();
      expect(appState.isDarkMode, true);
      expect(appState.deviceState, 'IDLE');
      expect(appState.isMonitoring, false);
      expect(appState.kidsModeEnabled, false);
    });
  });
}
