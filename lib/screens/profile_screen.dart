import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import '../services/ble_service.dart';
import '../services/permission_manager.dart';
import '../services/background_service.dart';
import '../services/firestore_service.dart';
import '../widgets/app_bottom_nav.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _autoReconnect = BleService.autoReconnectEnabled;
  bool _backgroundRunning = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _checkBackgroundService();
  }

  Future<void> _checkBackgroundService() async {
    final running = await BackgroundMonitorService.isRunning();
    if (mounted) setState(() => _backgroundRunning = running);
  }

  Future<void> _changePatientPhoto(AppState state) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final base64 = base64Encode(bytes);
    await state.setPatientPhotoBase64(base64);
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Premium Profile Header
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colorScheme.primary, colorScheme.primaryContainer],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    GestureDetector(
                      onTap: () => _changePatientPhoto(state),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white24,
                            backgroundImage: state.patientPhotoBase64 != null
                                ? MemoryImage(
                                    base64Decode(state.patientPhotoBase64!),
                                  )
                                : null,
                            child: state.patientPhotoBase64 == null
                                ? const Icon(
                                    Icons.person,
                                    size: 60,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          Container(
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.edit,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.patientName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      switch (state.monitoringRole) {
                        MonitoringRole.none => 'Role: None',
                        MonitoringRole.patient => 'Role: Patient',
                        MonitoringRole.caregiver => 'Role: Caregiver',
                      },
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Settings Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader('Personal Information'),
                  _buildSettingCard([
                    _buildEditableTile(
                      icon: Icons.person_outline,
                      label: 'Patient Name',
                      value: state.patientName,
                      onEdit: (val) => state.patientName = val,
                    ),
                    _buildEditableTile(
                      icon: Icons.email_outlined,
                      label: 'Patient Email',
                      value: state.patientEmail.isNotEmpty
                          ? state.patientEmail
                          : 'Not set',
                      onEdit: (val) => state.patientEmail = val,
                    ),
                    _buildEditableTile(
                      icon: Icons.phone_outlined,
                      label: 'Patient Phone',
                      value: state.patientPhone.isNotEmpty
                          ? state.patientPhone
                          : 'Not set',
                      onEdit: (val) => state.patientPhone = val,
                    ),
                  ]),

                  const SizedBox(height: 24),
                  _sectionHeader('Caregiver Details'),
                  _buildSettingCard([
                    _buildEditableTile(
                      icon: Icons.healing_outlined,
                      label: 'Caregiver Name',
                      value: state.caregiverName,
                      onEdit: (val) => state.caregiverName = val,
                    ),
                    _buildEditableTile(
                      icon: Icons.phone_callback_outlined,
                      label: 'Caregiver Phone',
                      value: state.caregiverPhone,
                      onEdit: (val) => state.caregiverPhone = val,
                    ),
                  ]),

                  const SizedBox(height: 24),
                  _sectionHeader('Monitoring & Role'),
                  _buildSettingCard([
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'This Device ID:',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const Spacer(),
                              SelectableText(
                                state.deviceId,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  color: colorScheme.secondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.copy, size: 18),
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: state.deviceId),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Device ID copied'),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const Divider(),
                          DropdownButtonFormField<MonitoringRole>(
                            value: state.monitoringRole,
                            decoration: const InputDecoration(
                              labelText: 'System Role',
                              border: InputBorder.none,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: MonitoringRole.none,
                                child: Text('None (Standalone)'),
                              ),
                              DropdownMenuItem(
                                value: MonitoringRole.patient,
                                child: Text('Patient Device'),
                              ),
                              DropdownMenuItem(
                                value: MonitoringRole.caregiver,
                                child: Text('Caregiver Device'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) state.setMonitoringRole(value);
                            },
                          ),
                          if (state.monitoringRole == MonitoringRole.patient)
                            _buildEditableTile(
                              icon: Icons.link,
                              label: 'Linked Caregiver ID',
                              value: state.linkedCaregiverDeviceId,
                              onEdit: (val) =>
                                  state.setLinkedCaregiverDeviceId(val),
                              hideDivider: true,
                            ),
                          if (state.monitoringRole == MonitoringRole.caregiver)
                            _buildEditableTile(
                              icon: Icons.link,
                              label: 'Linked Patient ID',
                              value: state.linkedPatientDeviceId,
                              onEdit: (val) =>
                                  state.setLinkedPatientDeviceId(val),
                              hideDivider: true,
                            ),
                        ],
                      ),
                    ),
                  ]),

                  const SizedBox(height: 24),
                  _sectionHeader('Connectivity & Alerts'),
                  _buildSettingCard([
                    _buildSwitchTile(
                      icon: Icons.sms_outlined,
                      title: 'SMS Fall Alerts',
                      subtitle: 'Alert caregiver via SMS on falls',
                      value: state.smsAlertEnabled,
                      onChanged: (_) => state.toggleSmsAlert(),
                    ),
                    _buildSwitchTile(
                      icon: Icons.sync_outlined,
                      title: 'Auto-Reconnect BLE',
                      subtitle: 'Re-pair automatically with bracelet',
                      value: _autoReconnect,
                      onChanged: (val) {
                        BleService.setAutoReconnect(val);
                        setState(() => _autoReconnect = val);
                      },
                    ),
                    _buildSwitchTile(
                      icon: Icons.run_circle_outlined,
                      title: 'Background Monitoring',
                      subtitle: 'Keep service active when minimized',
                      value: _backgroundRunning,
                      onChanged: (val) async {
                        if (val) {
                          await BackgroundMonitorService.start();
                        } else {
                          await BackgroundMonitorService.stop();
                        }
                        setState(() => _backgroundRunning = val);
                      },
                    ),
                  ]),

                  const SizedBox(height: 24),
                  _sectionHeader('Cloud & System'),
                  _buildSettingCard([
                    ListTile(
                      leading: Icon(
                        state.firebaseReady
                            ? Icons.cloud_done
                            : Icons.cloud_off,
                        color: state.firebaseReady ? Colors.green : Colors.grey,
                      ),
                      title: const Text('Cloud Sync Status'),
                      subtitle: Text(
                        state.firebaseReady ? 'Online & Encrypted' : 'Offline',
                      ),
                      trailing: TextButton(
                        onPressed: state.firebaseReady
                            ? () async {
                                await FirestoreService.saveProfile(
                                  patientName: state.patientName,
                                  caregiverName: state.caregiverName,
                                  caregiverPhone: state.caregiverPhone,
                                  smsAlertEnabled: state.smsAlertEnabled,
                                  autoSmsOnConfirm: state.autoSmsOnConfirm,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Synced to cloud'),
                                  ),
                                );
                              }
                            : null,
                        child: const Text('Sync Now'),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.security_outlined),
                      title: const Text('App Permissions'),
                      subtitle: const Text('Manage location, BLE, & SMS'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => PermissionManager.openSettings(),
                    ),
                  ]),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 4),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildSettingCard(List<Widget> children) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildEditableTile({
    required IconData icon,
    required String label,
    required String value,
    required ValueChanged<String> onEdit,
    bool hideDivider = false,
  }) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, size: 22),
          title: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Colors.grey),
          ),
          subtitle: Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          trailing: const Icon(Icons.edit, size: 18),
          onTap: () => _showEditDialog(context, label, value, onEdit),
        ),
        if (!hideDivider)
          Divider(height: 1, indent: 56, color: Colors.grey.withOpacity(0.1)),
      ],
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      value: value,
      onChanged: onChanged,
    );
  }

  void _showEditDialog(
    BuildContext context,
    String label,
    String currentValue,
    ValueChanged<String> onChanged,
  ) {
    final controller = TextEditingController(text: currentValue);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit $label'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: 'Enter $label'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isNotEmpty) onChanged(trimmed);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
