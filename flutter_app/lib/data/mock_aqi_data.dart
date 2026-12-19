import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';
import '../models/sensor_reading.dart';
import '../models/vehicle_emission.dart';

/// Built-in Lahore multi-node demo dataset used as automatic fallback when the
/// local SQLite backend is offline, so the app always renders cleanly.
class MockAqiData {
  static List<AqiNode> nodes() {
    final now = DateTime.now();
    return [
      AqiNode(
        id: 'NODE-LHR-01',
        name: 'Gulberg III',
        city: 'Lahore',
        zoneType: 'Commercial',
        latitude: 31.5105,
        longitude: 74.3487,
        isActive: true,
        latestReading: SensorReading(
          id: 1,
          nodeId: 'NODE-LHR-01',
          nodeName: 'Gulberg III',
          zoneType: 'Commercial',
          aqi: 242,
          category: 'Very Unhealthy',
          pm25: 192.4,
          pm10: 278.0,
          temperature: 18.0,
          humidity: 76.0,
          coPpm: 3.9,
          no2Ppb: 48.0,
          vocIndex: 240,
          recordedAt: now,
        ),
      ),
      AqiNode(
        id: 'NODE-LHR-02',
        name: 'Kot Lakhpat Industrial',
        city: 'Lahore',
        zoneType: 'Industrial',
        latitude: 31.4648,
        longitude: 74.3316,
        isActive: true,
        latestReading: SensorReading(
          id: 2,
          nodeId: 'NODE-LHR-02',
          nodeName: 'Kot Lakhpat Industrial',
          zoneType: 'Industrial',
          aqi: 348,
          category: 'Hazardous',
          pm25: 296.0,
          pm10: 388.0,
          temperature: 19.2,
          humidity: 71.0,
          coPpm: 6.4,
          no2Ppb: 72.0,
          vocIndex: 325,
          recordedAt: now,
        ),
      ),
      AqiNode(
        id: 'NODE-LHR-03',
        name: 'Sundar Industrial Estate',
        city: 'Lahore',
        zoneType: 'Industrial',
        latitude: 31.2921,
        longitude: 74.1811,
        isActive: true,
        latestReading: SensorReading(
          id: 3,
          nodeId: 'NODE-LHR-03',
          nodeName: 'Sundar Industrial Estate',
          zoneType: 'Industrial',
          aqi: 312,
          category: 'Hazardous',
          pm25: 258.5,
          pm10: 345.0,
          temperature: 18.6,
          humidity: 73.0,
          coPpm: 5.8,
          no2Ppb: 65.0,
          vocIndex: 295,
          recordedAt: now,
        ),
      ),
      AqiNode(
        id: 'NODE-LHR-04',
        name: 'Thokar Niaz Baig',
        city: 'Lahore',
        zoneType: 'Highway',
        latitude: 31.4716,
        longitude: 74.2429,
        isActive: true,
        latestReading: SensorReading(
          id: 4,
          nodeId: 'NODE-LHR-04',
          nodeName: 'Thokar Niaz Baig',
          zoneType: 'Highway',
          aqi: 278,
          category: 'Very Unhealthy',
          pm25: 228.0,
          pm10: 314.0,
          temperature: 18.4,
          humidity: 74.0,
          coPpm: 5.1,
          no2Ppb: 59.0,
          vocIndex: 268,
          recordedAt: now,
        ),
      ),
      AqiNode(
        id: 'NODE-LHR-05',
        name: 'DHA Phase 5',
        city: 'Lahore',
        zoneType: 'Residential',
        latitude: 31.4669,
        longitude: 74.4071,
        isActive: true,
        latestReading: SensorReading(
          id: 5,
          nodeId: 'NODE-LHR-05',
          nodeName: 'DHA Phase 5',
          zoneType: 'Residential',
          aqi: 183,
          category: 'Unhealthy',
          pm25: 118.0,
          pm10: 168.0,
          temperature: 17.5,
          humidity: 72.0,
          coPpm: 2.6,
          no2Ppb: 34.0,
          vocIndex: 185,
          recordedAt: now,
        ),
      ),
    ];
  }

  static NodeDashboardData dashboardFor(String nodeId) {
    final allNodes = nodes();
    final node = allNodes.firstWhere(
      (n) => n.id == nodeId,
      orElse: () => allNodes.first,
    );
    final latest = node.latestReading!;
    final now = DateTime.now();

    final hourly = List.generate(12, (i) {
      final hrsAgo = 11 - i;
      final delta = (hrsAgo % 4 - 2) * 9;
      return SensorReading(
        id: 100 + i,
        nodeId: node.id,
        nodeName: node.name,
        aqi: (latest.aqi + delta).clamp(45, 450),
        category: latest.category,
        pm25: (latest.pm25 + delta * 0.7).clamp(15, 400),
        pm10: (latest.pm10 + delta * 0.9).clamp(25, 500),
        temperature: (latest.temperature + (i - 6) * 0.3),
        humidity: (latest.humidity - (i - 6) * 0.5).clamp(40, 95),
        coPpm: latest.coPpm,
        no2Ppb: latest.no2Ppb,
        vocIndex: latest.vocIndex,
        recordedAt: now.subtract(Duration(hours: hrsAgo)),
      );
    });

    final daily = List.generate(7, (i) {
      final date = now.subtract(Duration(days: i));
      final dateStr =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      final shift = (i % 3 - 1) * 18;
      return DailySummary(
        date: dateStr,
        avgAqi: (latest.aqi + shift).clamp(55, 430),
        minAqi: (latest.aqi + shift - 35).clamp(40, 380),
        maxAqi: (latest.aqi + shift + 32).clamp(80, 480),
        avgPm25: (latest.pm25 + shift * 0.6).clamp(18, 380),
        avgPm10: (latest.pm10 + shift * 0.8).clamp(30, 460),
        minTemp: 8.0 + (i % 3),
        maxTemp: 19.0 + (i % 2),
        avgHumidity: 74.0,
      );
    });

    return NodeDashboardData(
      node: node,
      latest: latest,
      minTemp: 8.0,
      maxTemp: 19.0,
      minAqi: latest.aqi - 42,
      maxAqi: latest.aqi + 36,
      hourly: hourly,
      daily: daily,
      suggestions: HealthSuggestions(
        headline: latest.aqi > 200 ? 'Very Unhealthy Smog' : 'Unhealthy Air Alert',
        bannerText:
            'PM2.5 is ${latest.pm25.toStringAsFixed(0)} µg/m³ and humidity is ${latest.humidity.toStringAsFixed(0)}%. Wear an N95 mask outdoors and keep windows closed.',
        humidityNote:
            'The humidity is ${latest.humidity.toStringAsFixed(0)}%. It feels muggy — indoor filtration and airflow will help.',
        lifeIndex: const [
          LifeIndexItem(
            key: 'mask',
            title: 'Mask Advice',
            advice: 'Wear an N95/KN95 mask outdoors',
          ),
          LifeIndexItem(
            key: 'exercise',
            title: 'Outdoor Exercise',
            advice: 'Avoid outdoor runs; exercise indoors',
          ),
          LifeIndexItem(
            key: 'ventilation',
            title: 'Windows & Ventilation',
            advice: 'Keep windows sealed during peak smog',
          ),
          LifeIndexItem(
            key: 'purifier',
            title: 'Air Purifier',
            advice: 'Run HEPA air purifier on high mode',
          ),
          LifeIndexItem(
            key: 'health',
            title: 'Sensitive Groups',
            advice: 'Keep inhalers ready; protect children',
          ),
          LifeIndexItem(
            key: 'commute',
            title: 'Commute & Travel',
            advice: 'Use AC recirculation mode in vehicles',
          ),
        ],
      ),
    );
  }

  static List<VehicleEmission> vehicles() {
    final now = DateTime.now();
    return [
      VehicleEmission(
        id: 1,
        nodeId: 'NODE-LHR-04',
        nodeName: 'Thokar Niaz Baig',
        vehicleNumber: 'LEA-4821',
        vehicleType: 'Truck',
        coPpm: 11.4,
        pm25Spike: 248.0,
        smokeOpacity: 74.0,
        status: 'Violation',
        notes: 'Heavy diesel exhaust detected at toll plaza',
        recordedAt: now.subtract(const Duration(minutes: 35)),
      ),
      VehicleEmission(
        id: 2,
        nodeId: 'NODE-LHR-02',
        nodeName: 'Kot Lakhpat Industrial',
        vehicleNumber: 'LEB-9910',
        vehicleType: 'Truck',
        coPpm: 10.2,
        pm25Spike: 224.5,
        smokeOpacity: 68.5,
        status: 'Violation',
        notes: 'Industrial freight vehicle exceeding CO limit',
        recordedAt: now.subtract(const Duration(hours: 2)),
      ),
      VehicleEmission(
        id: 3,
        nodeId: 'NODE-LHR-04',
        nodeName: 'Thokar Niaz Baig',
        vehicleNumber: 'LHR-2045',
        vehicleType: 'Bus',
        coPpm: 9.6,
        pm25Spike: 195.0,
        smokeOpacity: 62.0,
        status: 'Violation',
        notes: 'Visible black smoke on entry lane',
        recordedAt: now.subtract(const Duration(hours: 4)),
      ),
      VehicleEmission(
        id: 4,
        nodeId: 'NODE-LHR-01',
        nodeName: 'Gulberg III',
        vehicleNumber: 'RIL-7731',
        vehicleType: 'Rickshaw',
        coPpm: 7.4,
        pm25Spike: 146.2,
        smokeOpacity: 48.0,
        status: 'Warning',
        notes: '2-stroke engine elevated particulate spike',
        recordedAt: now.subtract(const Duration(hours: 6)),
      ),
      VehicleEmission(
        id: 5,
        nodeId: 'NODE-LHR-05',
        nodeName: 'DHA Phase 5',
        vehicleNumber: 'LEC-1094',
        vehicleType: 'Car',
        coPpm: 1.9,
        pm25Spike: 34.5,
        smokeOpacity: 11.0,
        status: 'Normal',
        notes: 'Clean petrol emission profile',
        recordedAt: now.subtract(const Duration(hours: 8)),
      ),
    ];
  }

  static AdminOverviewData adminOverview() {
    final allNodes = nodes();
    final now = DateTime.now();
    return AdminOverviewData(
      totalNodes: allNodes.length,
      activeNodes: allNodes.where((n) => n.isActive).length,
      totalReadings: 365,
      totalVehicles: 12,
      vehicleViolations: 4,
      avgNetworkAqi: 273,
      nodes: allNodes,
      categoryDistribution: const [
        CategorySlice(label: 'Hazardous', count: 96),
        CategorySlice(label: 'Very Unhealthy', count: 142),
        CategorySlice(label: 'Unhealthy', count: 84),
        CategorySlice(label: 'Moderate', count: 43),
      ],
      vehicleByType: const [
        CategorySlice(label: 'Truck', count: 3),
        CategorySlice(label: 'Bus', count: 2),
        CategorySlice(label: 'Rickshaw', count: 2),
        CategorySlice(label: 'Car', count: 2),
        CategorySlice(label: 'Motorcycle', count: 2),
        CategorySlice(label: 'Van', count: 1),
      ],
      networkTrend: List.generate(12, (i) {
        final ts = now.subtract(Duration(hours: 11 - i)).toIso8601String();
        return NetworkTrendPoint(
          hourBucket: ts,
          avgAqi: 225 + (i % 5) * 16,
          avgPm25: 175.0 + (i % 5) * 14,
          avgPm10: 255.0 + (i % 5) * 19,
        );
      }),
    );
  }
}
