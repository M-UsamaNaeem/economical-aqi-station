import 'aqi_node.dart';
import 'sensor_reading.dart';

class DailySummary {
  final String date;
  final int avgAqi;
  final int minAqi;
  final int maxAqi;
  final double avgPm25;
  final double avgPm10;
  final double minTemp;
  final double maxTemp;
  final double avgHumidity;

  const DailySummary({
    required this.date,
    required this.avgAqi,
    required this.minAqi,
    required this.maxAqi,
    required this.avgPm25,
    required this.avgPm10,
    required this.minTemp,
    required this.maxTemp,
    required this.avgHumidity,
  });

  factory DailySummary.fromJson(Map<String, dynamic> json) {
    return DailySummary(
      date: (json['date'] ?? '').toString(),
      avgAqi: (json['avg_aqi'] as num?)?.round() ?? 0,
      minAqi: (json['min_aqi'] as num?)?.toInt() ?? 0,
      maxAqi: (json['max_aqi'] as num?)?.toInt() ?? 0,
      avgPm25: (json['avg_pm25'] as num?)?.toDouble() ?? 0.0,
      avgPm10: (json['avg_pm10'] as num?)?.toDouble() ?? 0.0,
      minTemp: (json['min_temp'] as num?)?.toDouble() ?? 0.0,
      maxTemp: (json['max_temp'] as num?)?.toDouble() ?? 0.0,
      avgHumidity: (json['avg_humidity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class LifeIndexItem {
  final String key;
  final String title;
  final String advice;

  const LifeIndexItem({
    required this.key,
    required this.title,
    required this.advice,
  });

  factory LifeIndexItem.fromJson(Map<String, dynamic> json) {
    return LifeIndexItem(
      key: (json['key'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      advice: (json['advice'] ?? '').toString(),
    );
  }
}

class HealthSuggestions {
  final String headline;
  final String bannerText;
  final String humidityNote;
  final List<LifeIndexItem> lifeIndex;

  const HealthSuggestions({
    required this.headline,
    required this.bannerText,
    required this.humidityNote,
    required this.lifeIndex,
  });

  factory HealthSuggestions.fromJson(Map<String, dynamic> json) {
    final items = (json['lifeIndex'] as List<dynamic>? ?? [])
        .map((e) => LifeIndexItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return HealthSuggestions(
      headline: (json['headline'] ?? 'Air Quality Advisory').toString(),
      bannerText: (json['bannerText'] ?? '').toString(),
      humidityNote: (json['humidityNote'] ?? '').toString(),
      lifeIndex: items,
    );
  }
}

class NodeDashboardData {
  final AqiNode node;
  final SensorReading latest;
  final double minTemp;
  final double maxTemp;
  final int minAqi;
  final int maxAqi;
  final List<SensorReading> hourly;
  final List<DailySummary> daily;
  final HealthSuggestions suggestions;

  const NodeDashboardData({
    required this.node,
    required this.latest,
    required this.minTemp,
    required this.maxTemp,
    required this.minAqi,
    required this.maxAqi,
    required this.hourly,
    required this.daily,
    required this.suggestions,
  });

  factory NodeDashboardData.fromJson(Map<String, dynamic> json) {
    final range = json['today_range'] as Map<String, dynamic>? ?? {};
    return NodeDashboardData(
      node: AqiNode.fromJson(json['node'] as Map<String, dynamic>),
      latest: SensorReading.fromJson(json['latest'] as Map<String, dynamic>),
      minTemp: (range['min_temp'] as num?)?.toDouble() ?? 10.0,
      maxTemp: (range['max_temp'] as num?)?.toDouble() ?? 20.0,
      minAqi: (range['min_aqi'] as num?)?.toInt() ?? 0,
      maxAqi: (range['max_aqi'] as num?)?.toInt() ?? 0,
      hourly: (json['hourly'] as List<dynamic>? ?? [])
          .map((e) => SensorReading.fromJson(e as Map<String, dynamic>))
          .toList(),
      daily: (json['daily'] as List<dynamic>? ?? [])
          .map((e) => DailySummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      suggestions: HealthSuggestions.fromJson(
        json['suggestions'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class CategorySlice {
  final String label;
  final int count;

  const CategorySlice({required this.label, required this.count});
}

class NetworkTrendPoint {
  final String hourBucket;
  final int avgAqi;
  final double avgPm25;
  final double avgPm10;

  const NetworkTrendPoint({
    required this.hourBucket,
    required this.avgAqi,
    required this.avgPm25,
    required this.avgPm10,
  });

  factory NetworkTrendPoint.fromJson(Map<String, dynamic> json) {
    return NetworkTrendPoint(
      hourBucket: (json['hour_bucket'] ?? '').toString(),
      avgAqi: (json['avg_aqi'] as num?)?.round() ?? 0,
      avgPm25: (json['avg_pm25'] as num?)?.toDouble() ?? 0.0,
      avgPm10: (json['avg_pm10'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AdminOverviewData {
  final int totalNodes;
  final int activeNodes;
  final int totalReadings;
  final int totalVehicles;
  final int vehicleViolations;
  final int avgNetworkAqi;
  final List<AqiNode> nodes;
  final List<CategorySlice> categoryDistribution;
  final List<CategorySlice> vehicleByType;
  final List<NetworkTrendPoint> networkTrend;

  const AdminOverviewData({
    required this.totalNodes,
    required this.activeNodes,
    required this.totalReadings,
    required this.totalVehicles,
    required this.vehicleViolations,
    required this.avgNetworkAqi,
    required this.nodes,
    required this.categoryDistribution,
    required this.vehicleByType,
    required this.networkTrend,
  });

  factory AdminOverviewData.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>? ?? {};
    return AdminOverviewData(
      totalNodes: (summary['total_nodes'] as num?)?.toInt() ?? 0,
      activeNodes: (summary['active_nodes'] as num?)?.toInt() ?? 0,
      totalReadings: (summary['total_readings'] as num?)?.toInt() ?? 0,
      totalVehicles: (summary['total_vehicles'] as num?)?.toInt() ?? 0,
      vehicleViolations: (summary['vehicle_violations'] as num?)?.toInt() ?? 0,
      avgNetworkAqi: (summary['avg_network_aqi'] as num?)?.toInt() ?? 0,
      nodes: (json['nodes'] as List<dynamic>? ?? [])
          .map((e) => AqiNode.fromJson(e as Map<String, dynamic>))
          .toList(),
      categoryDistribution:
          (json['category_distribution'] as List<dynamic>? ?? [])
              .map(
                (e) => CategorySlice(
                  label: (e['category'] ?? '').toString(),
                  count: (e['count'] as num?)?.toInt() ?? 0,
                ),
              )
              .toList(),
      vehicleByType: (json['vehicle_by_type'] as List<dynamic>? ?? [])
          .map(
            (e) => CategorySlice(
              label: (e['vehicle_type'] ?? '').toString(),
              count: (e['count'] as num?)?.toInt() ?? 0,
            ),
          )
          .toList(),
      networkTrend: (json['network_trend'] as List<dynamic>? ?? [])
          .map((e) => NetworkTrendPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
