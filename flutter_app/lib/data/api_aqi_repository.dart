import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';
import '../models/sensor_reading.dart';
import '../models/vehicle_emission.dart';
import 'aqi_repository.dart';

/// Active repository communicating with the Node.js + SQLite REST API.
/// Default URL automatically uses 10.0.2.2 on Android emulators and localhost on Web/Desktop.
class ApiAqiRepository implements AqiRepository {
  String _baseUrl;
  String? _authToken;

  ApiAqiRepository({String? initialBaseUrl})
      : _baseUrl = initialBaseUrl ?? _defaultBaseUrl();

  static String _defaultBaseUrl() {
    // 127.0.0.1:4000 works on physical Android phones via `adb reverse tcp:4000 tcp:4000`
    // as well as Web/Desktop. Users can also set a LAN/Cloud URL in Settings.
    return 'http://127.0.0.1:4000';
  }

  @override
  String get backendLabel => 'SQLite REST API';

  @override
  String get baseUrl => _baseUrl;

  @override
  set baseUrl(String url) {
    _baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_authToken != null) 'Authorization': 'Bearer $_authToken',
      };

  @override
  Future<List<AqiNode>> fetchNodes() async {
    final resp = await http
        .get(Uri.parse('$_baseUrl/api/nodes'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    return (decoded['nodes'] as List<dynamic>? ?? [])
        .map((e) => AqiNode.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<NodeDashboardData> fetchNodeDashboard(String nodeId) async {
    final resp = await http
        .get(
          Uri.parse('$_baseUrl/api/nodes/${Uri.encodeComponent(nodeId)}/dashboard'),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
    return NodeDashboardData.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<AdminOverviewData> fetchAdminOverview() async {
    final resp = await http
        .get(Uri.parse('$_baseUrl/api/admin/overview'), headers: _headers)
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
    return AdminOverviewData.fromJson(
      jsonDecode(resp.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<List<SensorReading>> fetchPastReadings({
    String? nodeId,
    int days = 7,
  }) async {
    final query = <String, String>{
      'days': days.toString(),
      'limit': '120',
      if (nodeId != null && nodeId.isNotEmpty) 'node_id': nodeId,
    };
    final uri = Uri.parse('$_baseUrl/api/readings').replace(queryParameters: query);
    final resp = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    return (decoded['readings'] as List<dynamic>? ?? [])
        .map((e) => SensorReading.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<VehicleEmission>> fetchVehicleEmissions({
    String? nodeId,
    String? vehicleType,
  }) async {
    final query = <String, String>{
      if (nodeId != null && nodeId.isNotEmpty) 'node_id': nodeId,
      if (vehicleType != null && vehicleType.isNotEmpty) 'type': vehicleType,
    };
    final uri = Uri.parse('$_baseUrl/api/vehicles').replace(queryParameters: query);
    final resp = await http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    return (decoded['vehicles'] as List<dynamic>? ?? [])
        .map((e) => VehicleEmission.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<String> adminLogin(String username, String password) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/api/auth/login'),
          headers: _headers,
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    _authToken = (decoded['token'] ?? '').toString();
    return _authToken!;
  }

  @override
  Future<void> addNode({
    required String id,
    required String name,
    required String city,
    required String zoneType,
  }) async {
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/api/nodes'),
          headers: _headers,
          body: jsonEncode({
            'id': id,
            'name': name,
            'city': city,
            'zone_type': zoneType,
          }),
        )
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
  }

  @override
  Future<void> toggleNodeStatus(String nodeId, bool isActive) async {
    final resp = await http
        .patch(
          Uri.parse('$_baseUrl/api/nodes/${Uri.encodeComponent(nodeId)}'),
          headers: _headers,
          body: jsonEncode({'is_active': isActive}),
        )
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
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
    final resp = await http
        .post(
          Uri.parse('$_baseUrl/api/vehicles'),
          headers: _headers,
          body: jsonEncode({
            'node_id': nodeId,
            'vehicle_number': vehicleNumber,
            'vehicle_type': vehicleType,
            'co_ppm': coPpm,
            'pm25_spike': pm25Spike,
            'smoke_opacity': smokeOpacity,
            'notes': notes,
          }),
        )
        .timeout(const Duration(seconds: 6));
    _ensureSuccess(resp);
  }

  void _ensureSuccess(http.Response resp) {
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('API Error ${resp.statusCode}: ${resp.body}');
    }
  }
}
