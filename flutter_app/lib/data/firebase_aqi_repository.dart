import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';
import '../models/sensor_reading.dart';
import '../models/vehicle_emission.dart';
import 'aqi_repository.dart';

/// Drop-in Firebase Firestore adapter blueprint.
///
/// How to migrate from SQLite to Firebase later (takes ~5 minutes):
/// 1. Uncomment `firebase_core`, `cloud_firestore`, and `firebase_auth` in pubspec.yaml.
/// 2. Run `flutterfire configure` to generate `firebase_options.dart`.
/// 3. Create 3 Firestore collections mirroring the SQLite tables:
///    - `nodes/{nodeId}`
///    - `sensor_readings/{autoId}` (indexed on `node_id` + `recorded_at`)
///    - `vehicle_emissions/{autoId}` (indexed on `node_id` + `recorded_at`)
/// 4. Implement the methods below using `FirebaseFirestore.instance.collection(...)`.
/// 5. In `lib/main.dart`, swap `ApiAqiRepository()` -> `FirebaseAqiRepository()`.
///    Zero UI screens need to change!
class FirebaseAqiRepository implements AqiRepository {
  @override
  String get backendLabel => 'Firebase Firestore';

  @override
  String baseUrl = 'firebase://default';

  @override
  Future<List<AqiNode>> fetchNodes() async {
    throw UnimplementedError(
      'Enable Firebase in pubspec.yaml and connect Cloud Firestore here.',
    );
  }

  @override
  Future<NodeDashboardData> fetchNodeDashboard(String nodeId) async {
    throw UnimplementedError('Connect Cloud Firestore sensor_readings query here.');
  }

  @override
  Future<AdminOverviewData> fetchAdminOverview() async {
    throw UnimplementedError('Connect Cloud Firestore admin aggregations here.');
  }

  @override
  Future<List<SensorReading>> fetchPastReadings({String? nodeId, int days = 7}) async {
    throw UnimplementedError('Connect Cloud Firestore past readings query here.');
  }

  @override
  Future<List<VehicleEmission>> fetchVehicleEmissions({
    String? nodeId,
    String? vehicleType,
  }) async {
    throw UnimplementedError('Connect Cloud Firestore vehicle_emissions query here.');
  }

  @override
  Future<String> adminLogin(String username, String password) async {
    throw UnimplementedError('Connect FirebaseAuth.instance.signInWithEmailAndPassword here.');
  }

  @override
  Future<void> addNode({
    required String id,
    required String name,
    required String city,
    required String zoneType,
  }) async {
    throw UnimplementedError('Write document to nodes/{id} in Firestore.');
  }

  @override
  Future<void> toggleNodeStatus(String nodeId, bool isActive) async {
    throw UnimplementedError('Update is_active field on nodes/{nodeId} in Firestore.');
  }

  @override
  Future<void> addVehicleEmission({
    required String nodeId,
    required String vehicleNumber,
    required String vehicleType,
    required double coPpm,
    required double pm25Spike,
    required double smokeOpacity,
    String notes = '',
  }) async {
    throw UnimplementedError('Add document to vehicle_emissions collection in Firestore.');
  }
}
