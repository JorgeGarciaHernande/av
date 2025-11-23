// lib/global_service.dart
class GlobalService {
  static final GlobalService _instance = GlobalService._internal();

  factory GlobalService() {
    return _instance;
  }

  GlobalService._internal();

  // Variable para guardar el ID del paciente después del login
  int? currentPatientId;
}