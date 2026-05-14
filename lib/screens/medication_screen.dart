import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import 'dart:async';
import 'package:provider/provider.dart';
import '../models/medication.dart';
import '../services/notification_service.dart';
import '../services/app_state.dart';
import '../widgets/app_bottom_nav.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  List<Medication> _medications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final String? medsJson = prefs.getString('medications');
    if (medsJson != null && medsJson.isNotEmpty) {
      final List<dynamic> decodedList = json.decode(medsJson);
      _medications = decodedList.map((m) => Medication.fromMap(m)).toList();
    }
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _saveMedications() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(
      _medications.map((m) => m.toMap()).toList(),
    );
    await prefs.setString('medications', encoded);
  }

  void _addMedication(String name, String dose, int hour, int minute) async {
    final newMed = Medication(
      id: const Uuid().v4(),
      name: name,
      dose: dose,
      hour: hour,
      minute: minute,
    );
    setState(() {
      _medications.add(newMed);
    });
    await _saveMedications();
    await NotificationService.scheduleMedicationReminder(
      id: newMed.id,
      name: newMed.name,
      dose: newMed.dose,
      hour: newMed.hour,
      minute: newMed.minute,
    );
  }

  void _deleteMedication(Medication med) async {
    setState(() {
      _medications.removeWhere((m) => m.id == med.id);
    });
    await _saveMedications();
    await NotificationService.cancelMedicationReminder(med.id);
  }

  void _showAddDialog() {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController doseController = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Add Medication'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Medication Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: doseController,
                    decoration: const InputDecoration(
                      labelText: 'Dose (e.g., 1 pill, 50mg)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reminder Time'),
                    trailing: Text(selectedTime.format(context)),
                    onTap: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (t != null) {
                        setStateDialog(() => selectedTime = t);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.isNotEmpty &&
                        doseController.text.isNotEmpty) {
                      _addMedication(
                        nameController.text.trim(),
                        doseController.text.trim(),
                        selectedTime.hour,
                        selectedTime.minute,
                      );
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddDialog,
            tooltip: 'Add Medication',
          ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, appState, _) {
          return _medications.isEmpty
              ? const Center(
                  child: Text(
                    'No medications scheduled.\nTap + to add one.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: _medications.length,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 16,
                  ),
                  itemBuilder: (context, index) {
                    final med = _medications[index];
                    final t = TimeOfDay(hour: med.hour, minute: med.minute);

                    final taken = appState.medTakenCounts[med.id] ?? 0;
                    final missed = appState.medMissedCounts[med.id] ?? 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Colors.blueAccent,
                          child: Icon(Icons.medication, color: Colors.white),
                        ),
                        title: Text(
                          med.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${med.dose} • ${t.format(context)}'),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 14,
                                  color: Colors.green.withAlpha(150),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$taken taken',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.green,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.cancel,
                                  size: 14,
                                  color: Colors.orange.withAlpha(150),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$missed missed',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          onPressed: () => _deleteMedication(med),
                        ),
                        onTap: () {
                          // Show confirmation dialog for taking meds as instructed in Feature 4
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Medication Taken?'),
                              content: Text(
                                'Did you take your ${med.name} (${med.dose})?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Not yet'),
                                ),
                                ElevatedButton(
                                  onPressed: () async {
                                    await appState.confirmMedicationTaken(
                                      med.id,
                                    );
                                    if (context.mounted) Navigator.pop(ctx);
                                  },
                                  child: const Text('I took it'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
        },
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: 5,
      ), // '5' will be Medications
    );
  }
}
