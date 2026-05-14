import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import 'home_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  MonitoringRole? _selectedRole;
  final _idController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_selectedRole == null) return;
    if (!_formKey.currentState!.validate()) return;

    final state = Provider.of<AppState>(context, listen: false);
    final id = _idController.text.trim();

    state.setMonitoringRole(_selectedRole!);

    if (_selectedRole == MonitoringRole.patient) {
      state.setLinkedCaregiverDeviceId(id);
      state.enableKidsMode();
    } else if (_selectedRole == MonitoringRole.caregiver) {
      state.setLinkedPatientDeviceId(id);
      state.enableKidsMode();
    }

    state.markOnboardingComplete();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = Provider.of<AppState>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Role Selection')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Select Your Role',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Choose how you will use SmartBrace. This links the Patient's device with the Caregiver's phone.",
                ),
                const SizedBox(height: 32),
                DropdownButtonFormField<MonitoringRole>(
                  value: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Select your role',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.people_outline),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: MonitoringRole.none,
                      child: Text('None (Standalone)'),
                    ),
                    DropdownMenuItem(
                      value: MonitoringRole.caregiver,
                      child: Text('Caregiver (Monitor)'),
                    ),
                    DropdownMenuItem(
                      value: MonitoringRole.patient,
                      child: Text('Patient (Wearer)'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedRole = value;
                      _idController.clear();
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Please select a role' : null,
                ),
                if (_selectedRole == MonitoringRole.patient ||
                    _selectedRole == MonitoringRole.caregiver) ...[
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _idController,
                    decoration: InputDecoration(
                      labelText: _selectedRole == MonitoringRole.patient
                          ? 'Enter Caregiver Device ID'
                          : 'Enter Patient Device ID',
                      hintText: 'e.g. ABC-123-XYZ',
                      border: const OutlineInputBorder(),
                      prefixIcon: Icon(
                        _selectedRole == MonitoringRole.patient
                            ? Icons.admin_panel_settings
                            : Icons.family_restroom,
                      ),
                      helperText: _selectedRole == MonitoringRole.caregiver
                          ? 'Enter the ID shown on the Patient\'s app'
                          : 'Enter the ID shown on the Caregiver\'s app',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter an ID';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Your Device ID:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SelectableText(
                          state.deviceId,
                          style: theme.textTheme.titleMedium?.copyWith(
                            letterSpacing: 1.2,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 40),
                FilledButton.icon(
                  onPressed: _selectedRole == null ? null : _submit,
                  icon: const Icon(Icons.link),
                  label: const Text('Link and Continue'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
