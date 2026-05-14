enum HeartDiseaseOption {
  none,
  coronaryArteryDisease,
  heartFailure,
  arrhythmia,
}

extension HeartDiseaseOptionX on HeartDiseaseOption {
  String get label {
    switch (this) {
      case HeartDiseaseOption.none:
        return 'None';
      case HeartDiseaseOption.coronaryArteryDisease:
        return 'Coronary Artery Disease';
      case HeartDiseaseOption.heartFailure:
        return 'Heart Failure';
      case HeartDiseaseOption.arrhythmia:
        return 'Arrhythmia';
    }
  }

  bool get hasDisease => this != HeartDiseaseOption.none;
}

enum Spo2LevelOption { normal, low, critical }

extension Spo2LevelOptionX on Spo2LevelOption {
  String get label {
    switch (this) {
      case Spo2LevelOption.normal:
        return 'Normal 95-100%';
      case Spo2LevelOption.low:
        return 'Low 90-94%';
      case Spo2LevelOption.critical:
        return 'Critical <90%';
    }
  }

  double get representativeSpo2 {
    switch (this) {
      case Spo2LevelOption.normal:
        return 98.0;
      case Spo2LevelOption.low:
        return 92.0;
      case Spo2LevelOption.critical:
        return 88.0;
    }
  }
}

enum MedicalResultStatus { normal, warning, critical }

extension MedicalResultStatusX on MedicalResultStatus {
  String get label {
    switch (this) {
      case MedicalResultStatus.normal:
        return 'Normal';
      case MedicalResultStatus.warning:
        return 'Warning';
      case MedicalResultStatus.critical:
        return 'Critical';
    }
  }
}

class HealthAssessmentData {
  final int age;
  final HeartDiseaseOption heartDisease;
  final Spo2LevelOption spo2Level;

  const HealthAssessmentData({
    required this.age,
    required this.heartDisease,
    required this.spo2Level,
  });
}

MedicalResultStatus evaluateMedicalResult(HealthAssessmentData data) {
  if (data.spo2Level == Spo2LevelOption.critical ||
      data.heartDisease.hasDisease) {
    return MedicalResultStatus.critical;
  }

  if (data.spo2Level == Spo2LevelOption.low) {
    return MedicalResultStatus.warning;
  }

  return MedicalResultStatus.normal;
}
