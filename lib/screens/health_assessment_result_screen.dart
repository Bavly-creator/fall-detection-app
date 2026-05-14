import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/health_assessment.dart';
import '../services/app_state.dart';
import 'role_selection_screen.dart';

class HealthAssessmentResultScreen extends StatefulWidget {
  final HealthAssessmentData assessmentData;
  final MedicalResultStatus result;

  const HealthAssessmentResultScreen({
    super.key,
    required this.assessmentData,
    required this.result,
  });

  @override
  State<HealthAssessmentResultScreen> createState() =>
      _HealthAssessmentResultScreenState();
}

class _HealthAssessmentResultScreenState
    extends State<HealthAssessmentResultScreen> {
  bool _sendingCriticalAlert = false;
  bool _criticalAlertAttempted = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sendCriticalAlertIfNeeded();
    });
  }

  Future<void> _sendCriticalAlertIfNeeded() async {
    if (widget.result != MedicalResultStatus.critical ||
        _criticalAlertAttempted) {
      return;
    }

    _criticalAlertAttempted = true;
    setState(() => _sendingCriticalAlert = true);

    final state = Provider.of<AppState>(context, listen: false);
    final sent = await state.sendCriticalHealthAssessmentAlert(
      age: widget.assessmentData.age,
      heartDisease: widget.assessmentData.heartDisease.label,
      spo2Level: widget.assessmentData.spo2Level.label,
    );

    if (!mounted) return;
    setState(() => _sendingCriticalAlert = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Critical alert sent to caregiver (SMS + email).'
              : 'Critical result detected, but caregiver alert was not sent.',
        ),
      ),
    );
  }

  Color _resultColor(ThemeData theme) {
    switch (widget.result) {
      case MedicalResultStatus.critical:
        return theme.colorScheme.error;
      case MedicalResultStatus.warning:
        return Colors.orange;
      case MedicalResultStatus.normal:
        return Colors.green;
    }
  }

  IconData _resultIcon() {
    switch (widget.result) {
      case MedicalResultStatus.critical:
        return Icons.warning_amber_rounded;
      case MedicalResultStatus.warning:
        return Icons.error_outline_rounded;
      case MedicalResultStatus.normal:
        return Icons.verified_rounded;
    }
  }

  void _continueToRoleSelection() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RoleSelectionScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _resultColor(theme);

    return Scaffold(
      appBar: AppBar(title: const Text('Medical Result')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(_resultIcon(), size: 56, color: color),
                      const SizedBox(height: 10),
                      Text(
                        widget.result.label,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Result calculated from submitted health data.',
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      if (_sendingCriticalAlert) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(),
                        const SizedBox(height: 8),
                        const Text('Sending caregiver alert...'),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Submitted Data',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text('Age: ${widget.assessmentData.age}'),
                      Text(
                        'Heart Disease: ${widget.assessmentData.heartDisease.label}',
                      ),
                      Text(
                        'SpO2 Level: ${widget.assessmentData.spo2Level.label}',
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _continueToRoleSelection,
                icon: const Icon(Icons.people_outline),
                label: const Text('Continue to Role Selection'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
