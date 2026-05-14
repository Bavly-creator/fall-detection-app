import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';

import '../models/safety_update.dart';
import '../services/app_state.dart';
import '../services/firestore_service.dart';

class ParentMonitoringScreen extends StatefulWidget {
  const ParentMonitoringScreen({super.key});

  @override
  State<ParentMonitoringScreen> createState() => _ParentMonitoringScreenState();
}

class _ParentMonitoringScreenState extends State<ParentMonitoringScreen> {
  GoogleMapController? _mapController;
  bool _isLoading = true;

  List<SafetyUpdate> _safetyUpdates = [];
  StreamSubscription? _safetyStreamSub;

  void _listenToPatientUpdates() {
    final appState = context.read<AppState>();
    final patientId = appState.linkedPatientDeviceId;
    if (patientId.isEmpty) return;

    _safetyStreamSub = FirestoreService.streamPatientSafetyUpdates(patientId)
        .listen((updates) {
          if (!mounted) return;
          setState(() {
            _safetyUpdates = updates;
          });
        });
  }

  @override
  void initState() {
    super.initState();
    _listenToPatientUpdates();

    // Simulate initial loading
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _safetyStreamSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  LatLng? _getInitialCameraPosition() {
    final appState = context.read<AppState>();

    if (appState.lastKidsLat != null && appState.lastKidsLon != null) {
      return LatLng(appState.lastKidsLat!, appState.lastKidsLon!);
    }

    // Fallback: get location from latest safety update
    if (_safetyUpdates.isNotEmpty) {
      final latest = _safetyUpdates.first;
      if (latest.latitude != null && latest.longitude != null) {
        return LatLng(latest.latitude!, latest.longitude!);
      }
    }

    return null;
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  Widget _buildMap() {
    final initialPosition = _getInitialCameraPosition();
    if (initialPosition == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.location_searching, size: 48, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Waiting for patient location...',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return GoogleMap(
      onMapCreated: _onMapCreated,
      initialCameraPosition: CameraPosition(target: initialPosition, zoom: 14),
      markers: _buildMarkers(),
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      mapToolbarEnabled: false,
      zoomControlsEnabled: false,
    );
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};
    final appState = context.read<AppState>();

    // Add patient's location if available
    if (appState.lastKidsLat != null && appState.lastKidsLon != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('patient_live'),
          position: LatLng(appState.lastKidsLat!, appState.lastKidsLon!),
          infoWindow: const InfoWindow(title: 'Patient (Live)'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
      );
    }

    return markers;
  }

  Widget _buildUpdatesList() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_safetyUpdates.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No patient updates yet',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _safetyUpdates.length,
      itemBuilder: (context, index) {
        final update = _safetyUpdates[index];
        return _buildUpdateTile(update);
      },
    );
  }

  Widget _buildUpdateTile(SafetyUpdate update) {
    final timeStr = DateFormat('HH:mm').format(update.timestamp);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: _getUpdateIcon(update.status),
        title: Text(
          update.message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(timeStr),
        trailing: update.location != null
            ? IconButton(
                icon: const Icon(Icons.location_on, color: Colors.red),
                onPressed: () {
                  if (_mapController != null && update.location != null) {
                    _mapController!.animateCamera(
                      CameraUpdate.newLatLng(
                        LatLng(update.location!.lat, update.location!.lon),
                      ),
                    );
                  }
                },
              )
            : null,
      ),
    );
  }

  Widget _getUpdateIcon(String? type) {
    final lower = type?.toLowerCase() ?? '';
    if (lower.contains('fall') || lower.contains('danger')) {
      return const CircleAvatar(
        backgroundColor: Colors.red,
        child: Icon(Icons.warning, color: Colors.white),
      );
    }
    if (lower.contains('abnormal') || lower.contains('critical')) {
      return const CircleAvatar(
        backgroundColor: Colors.orange,
        child: Icon(Icons.info, color: Colors.white),
      );
    }
    if (lower.contains('location')) {
      return const CircleAvatar(
        backgroundColor: Colors.green,
        child: Icon(Icons.location_on, color: Colors.white),
      );
    }
    return const CircleAvatar(
      backgroundColor: Colors.grey,
      child: Icon(Icons.notifications, color: Colors.white),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final patientId = appState.linkedPatientDeviceId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caregiver Monitor'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              Future.delayed(const Duration(seconds: 1), () {
                if (mounted) setState(() => _isLoading = false);
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map Section
            SizedBox(
              height: 300,
              child: patientId.isNotEmpty
                  ? _buildMap()
                  : Container(
                      color: Colors.grey[100],
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.person_off,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No patient device linked',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Link a patient device to view their location',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),

            // Patient Info Row
            if (patientId.isNotEmpty)
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withAlpha(20),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.deepPurple.withAlpha(50)),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.deepPurple,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Patient Device',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'ID: $patientId',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (appState.lastKidsGpsUpdate != null)
                            Text(
                              'Last update: ${DateFormat('HH:mm:ss').format(appState.lastKidsGpsUpdate!)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Updates Section
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent Patient Updates',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _buildUpdatesList(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
