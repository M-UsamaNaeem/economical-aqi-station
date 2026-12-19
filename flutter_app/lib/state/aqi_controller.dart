import 'dart:async';
import 'package:flutter/foundation.dart';

import '../data/aqi_repository.dart';
import '../data/mock_aqi_data.dart';
import '../data/open_meteo_service.dart';
import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';
import '../models/sensor_reading.dart';
import '../models/vehicle_emission.dart';

class AqiController extends ChangeNotifier {
  final AqiRepository repository;
  final OpenMeteoService _openMeteo = OpenMeteoService();

  AqiController({required this.repository}) {
    _startAutoRefresh();
  }

  List<AqiNode> nodes = [];
  String selectedNodeId = 'NODE-LHR-01';
  NodeDashboardData? dashboard;
  AdminOverviewData? adminOverview;
  List<SensorReading> pastReadings = [];
  List<VehicleEmission> vehicleEmissions = [];

  bool isLoading = false;
  bool isOfflineFallback = false;
  bool isAdminLoggedIn = false;
  String? adminUsername;
  String? lastError;
  DateTime? lastSyncedAt;

  Timer? _pollTimer;

  void _startAutoRefresh() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      refreshAll(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> initialize() async {
    await refreshAll();
  }

  Future<void> updateServerUrl(String newUrl) async {
    repository.baseUrl = newUrl;
    await refreshAll();
  }

  Future<void> selectNode(String nodeId) async {
    selectedNodeId = nodeId;
    notifyListeners();
    await loadUserDashboard();
  }

  Future<void> refreshAll({bool silent = false}) async {
    if (!silent) {
      isLoading = true;
      notifyListeners();
    }

    try {
      nodes = await repository.fetchNodes();
      if (nodes.isNotEmpty && !nodes.any((n) => n.id == selectedNodeId)) {
        selectedNodeId = nodes.first.id;
      }
      dashboard = await repository.fetchNodeDashboard(selectedNodeId);
      isOfflineFallback = false;
      lastError = null;
      lastSyncedAt = DateTime.now();

      if (isAdminLoggedIn) {
        await loadAdminData(silent: true);
      }
    } catch (e) {
      lastError = e.toString();
      isOfflineFallback = true;
      if (nodes.isEmpty) {
        nodes = MockAqiData.nodes();
      }
      final activeNode = nodes.firstWhere(
        (n) => n.id == selectedNodeId,
        orElse: () => nodes.first,
      );
      try {
        // Fetch REAL live Lahore AQI directly from Open-Meteo even when Cloud API isn't connected yet!
        dashboard = await _openMeteo.fetchLiveDashboard(activeNode);
        nodes = nodes
            .map((n) => n.id == dashboard!.node.id ? dashboard!.node : n)
            .toList();
        lastSyncedAt = DateTime.now();
      } catch (_) {
        dashboard = MockAqiData.dashboardFor(selectedNodeId);
      }
      if (adminOverview == null) {
        adminOverview = MockAqiData.adminOverview();
        pastReadings = dashboard!.hourly.reversed.toList();
        vehicleEmissions = MockAqiData.vehicles();
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUserDashboard() async {
    try {
      dashboard = await repository.fetchNodeDashboard(selectedNodeId);
      isOfflineFallback = false;
      lastSyncedAt = DateTime.now();
    } catch (_) {
      isOfflineFallback = true;
      final activeNode = (nodes.isNotEmpty ? nodes : MockAqiData.nodes())
          .firstWhere(
        (n) => n.id == selectedNodeId,
        orElse: () => MockAqiData.nodes().first,
      );
      try {
        dashboard = await _openMeteo.fetchLiveDashboard(activeNode);
        lastSyncedAt = DateTime.now();
      } catch (_) {
        dashboard = MockAqiData.dashboardFor(selectedNodeId);
      }
    }
    notifyListeners();
  }

  Future<void> loadAdminData({
    String? filterNodeId,
    int days = 7,
    String? vehicleType,
    bool silent = false,
  }) async {
    if (!silent) {
      isLoading = true;
      notifyListeners();
    }
    try {
      adminOverview = await repository.fetchAdminOverview();
      pastReadings = await repository.fetchPastReadings(
        nodeId: filterNodeId,
        days: days,
      );
      vehicleEmissions = await repository.fetchVehicleEmissions(
        nodeId: filterNodeId,
        vehicleType: vehicleType,
      );
      nodes = adminOverview!.nodes;
      isOfflineFallback = false;
      lastSyncedAt = DateTime.now();
    } catch (_) {
      isOfflineFallback = true;
      adminOverview = MockAqiData.adminOverview();
      pastReadings = MockAqiData.dashboardFor(
        filterNodeId ?? selectedNodeId,
      ).hourly.reversed.toList();
      vehicleEmissions = MockAqiData.vehicles();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loginAdmin(String username, String password) async {
    try {
      await repository.adminLogin(username, password);
      isAdminLoggedIn = true;
      adminUsername = username;
      await loadAdminData();
      notifyListeners();
      return true;
    } catch (_) {
      // Allow built-in demo login when backend is offline
      if (username.trim() == 'admin' && password == 'admin123') {
        isAdminLoggedIn = true;
        adminUsername = 'admin';
        await loadAdminData();
        notifyListeners();
        return true;
      }
      return false;
    }
  }

  void logoutAdmin() {
    isAdminLoggedIn = false;
    adminUsername = null;
    notifyListeners();
  }

  Future<void> registerNode({
    required String id,
    required String name,
    required String city,
    required String zoneType,
  }) async {
    if (!isOfflineFallback) {
      await repository.addNode(
        id: id,
        name: name,
        city: city,
        zoneType: zoneType,
      );
      await loadAdminData();
    } else {
      final newNode = AqiNode(
        id: id,
        name: name,
        city: city,
        zoneType: zoneType,
        latitude: 31.52,
        longitude: 74.35,
        isActive: true,
        latestReading: SensorReading(
          id: DateTime.now().millisecondsSinceEpoch,
          nodeId: id,
          nodeName: name,
          zoneType: zoneType,
          aqi: 165,
          category: 'Unhealthy',
          pm25: 82.0,
          pm10: 138.0,
          temperature: 18.5,
          humidity: 70.0,
          coPpm: 3.1,
          no2Ppb: 36.0,
          vocIndex: 175,
          recordedAt: DateTime.now(),
        ),
      );
      nodes = [...nodes, newNode];
      if (adminOverview != null) {
        final o = adminOverview!;
        adminOverview = AdminOverviewData(
          totalNodes: nodes.length,
          activeNodes: nodes.where((n) => n.isActive).length,
          totalReadings: o.totalReadings + 1,
          totalVehicles: o.totalVehicles,
          vehicleViolations: o.vehicleViolations,
          avgNetworkAqi: o.avgNetworkAqi,
          nodes: nodes,
          categoryDistribution: o.categoryDistribution,
          vehicleByType: o.vehicleByType,
          networkTrend: o.networkTrend,
        );
      }
      notifyListeners();
    }
  }

  Future<void> toggleNode(String nodeId, bool isActive) async {
    if (!isOfflineFallback) {
      await repository.toggleNodeStatus(nodeId, isActive);
      await loadAdminData(silent: true);
    } else {
      nodes = nodes
          .map(
            (n) => n.id == nodeId
                ? AqiNode(
                    id: n.id,
                    name: n.name,
                    city: n.city,
                    zoneType: n.zoneType,
                    latitude: n.latitude,
                    longitude: n.longitude,
                    isActive: isActive,
                    latestReading: n.latestReading,
                  )
                : n,
          )
          .toList();
      if (adminOverview != null) {
        final o = adminOverview!;
        adminOverview = AdminOverviewData(
          totalNodes: nodes.length,
          activeNodes: nodes.where((n) => n.isActive).length,
          totalReadings: o.totalReadings,
          totalVehicles: o.totalVehicles,
          vehicleViolations: o.vehicleViolations,
          avgNetworkAqi: o.avgNetworkAqi,
          nodes: nodes,
          categoryDistribution: o.categoryDistribution,
          vehicleByType: o.vehicleByType,
          networkTrend: o.networkTrend,
        );
      }
      notifyListeners();
    }
  }

  Future<void> recordVehicleEmission({
    required String nodeId,
    required String vehicleNumber,
    required String vehicleType,
    required double coPpm,
    required double pm25Spike,
    required double smokeOpacity,
    String notes = '',
  }) async {
    if (!isOfflineFallback) {
      await repository.addVehicleEmission(
        nodeId: nodeId,
        vehicleNumber: vehicleNumber,
        vehicleType: vehicleType,
        coPpm: coPpm,
        pm25Spike: pm25Spike,
        smokeOpacity: smokeOpacity,
        notes: notes,
      );
      await loadAdminData(silent: true);
    } else {
      final status = (coPpm >= 9 || pm25Spike >= 180 || smokeOpacity >= 60)
          ? 'Violation'
          : (coPpm >= 4.5 || pm25Spike >= 95 || smokeOpacity >= 35)
              ? 'Warning'
              : 'Normal';
      vehicleEmissions = [
        VehicleEmission(
          id: DateTime.now().millisecondsSinceEpoch,
          nodeId: nodeId,
          nodeName: nodes
              .firstWhere((n) => n.id == nodeId, orElse: () => nodes.first)
              .name,
          vehicleNumber: vehicleNumber.toUpperCase(),
          vehicleType: vehicleType,
          coPpm: coPpm,
          pm25Spike: pm25Spike,
          smokeOpacity: smokeOpacity,
          status: status,
          notes: notes,
          recordedAt: DateTime.now(),
        ),
        ...vehicleEmissions,
      ];
      notifyListeners();
    }
  }
}
