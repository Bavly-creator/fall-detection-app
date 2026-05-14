import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/health_assessment.dart';
import '../services/medical_analysis_service.dart';
import '../services/medical_insights_provider.dart';
import 'health_assessment_result_screen.dart';

class AdditionalHealthDataScreen extends StatefulWidget {
  const AdditionalHealthDataScreen({super.key});

  @override
  State<AdditionalHealthDataScreen> createState() =>
      _AdditionalHealthDataScreenState();
}

class _AdditionalHealthDataScreenState
    extends State<AdditionalHealthDataScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();

  HeartDiseaseOption? _heartDisease;
  Spo2LevelOption? _spo2Level;

  @override
  void dispose() {
    _ageController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final age = int.tryParse(_ageController.text.trim());
    if (age == null || age <= 0 || age > 120) return;

    final data = HealthAssessmentData(
      age: age,
      heartDisease: _heartDisease!,
      spo2Level: _spo2Level!,
    );

    final result = evaluateMedicalResult(data);

    // Feed manual health input into the medical analysis pipeline.
    MedicalInsightsProvider.addDataPoint(
      MedicalDataPoint(
        timestamp: DateTime.now(),
        spO2: data.spo2Level.representativeSpo2,
      ),
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            HealthAssessmentResultScreen(assessmentData: data, result: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Additional Health Data')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Please enter additional medical details for risk evaluation.',
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _ageController,
                  decoration: const InputDecoration(
                    labelText: 'Patient Age',
                    prefixIcon: Icon(Icons.cake_outlined),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter the patient age';
                    }
                    final age = int.tryParse(value.trim());
                    if (age == null || age <= 0 || age > 120) {
                      return 'Please enter a valid age';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<HeartDiseaseOption>(
                  initialValue: _heartDisease,
                  decoration: const InputDecoration(
                    labelText: 'Heart Disease',
                    prefixIcon: Icon(Icons.favorite_outline),
                  ),
                  items: HeartDiseaseOption.values
                      .map(
                        (option) => DropdownMenuItem(
                          value: option,
                          child: Text(option.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _heartDisease = value),
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a heart disease option';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Spo2LevelOption>(
                  initialValue: _spo2Level,
                  decoration: const InputDecoration(
                    labelText: 'SpO2 Level',
                    prefixIcon: Icon(Icons.bloodtype_outlined),
                  ),
                  items: Spo2LevelOption.values
                      .map(
                        (option) => DropdownMenuItem(
                          value: option,
                          child: Text(option.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _spo2Level = value),
                  validator: (value) {
                    if (value == null) {
                      return 'Please select an SpO2 level';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.analytics_outlined),
                    label: const Text('Submit'),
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
