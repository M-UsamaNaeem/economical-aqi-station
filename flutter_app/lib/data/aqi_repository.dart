import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';
import '../models/sensor_reading.dart';
import '../models/vehicle_emission.dart';

/// Clean repository abstraction so the app can start with the Node.js + SQLite
/// REST API today and switch to Firebase (Firestore) later with zero UI changes.
abstract class AqiRepository {
  String get backendLabel;
  String get baseUrl;
  set baseUrl(String url);

  Future<List<AqiNode>> fetchNodes();
  Future<NodeDashboardData> fetchNodeDashboard(String nodeId);
  Future<AdminOverviewData> fetchAdminOverview();
  Future<List<SensorReading>> fetchPastReadings({String? nodeId, int days = 7});
  Future<List<VehicleEmission>> fetchVehicleEmissions({
    String? nodeId,
    String? vehicleType,
  });

  Future<String> adminLogin(String username, String password);

  Future<void> addNode({
    required String id,
    required String name,
    required String city,
    required String zoneType,
  });

  Future<void> toggleNodeStatus(String nodeId, bool isActive);

  Future<void> addVehicleEmission({
    required String nodeId,
    required String vehicleNumber,
    required String vehicleType,
    required double coPpm,
    required double pm25Spike,
    required double smokeOpacity,
    String notes = '',
  });
}
