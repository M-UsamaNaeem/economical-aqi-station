import 'sensor_reading.dart';

class AqiNode {
  final String id;
  final String name;
  final String city;
  final String zoneType;
  final double latitude;
  final double longitude;
  final bool isActive;
  final SensorReading? latestReading;

  const AqiNode({
    required this.id,
    required this.name,
    required this.city,
    required this.zoneType,
    required this.latitude,
    required this.longitude,
    required this.isActive,
    this.latestReading,
  });

  factory AqiNode.fromJson(Map<String, dynamic> json) {
    return AqiNode(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      city: (json['city'] ?? 'Lahore').toString(),
      zoneType: (json['zone_type'] ?? 'Residential').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 31.5204,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 74.3587,
      isActive: json['is_active'] == true || json['is_active'] == 1,
      latestReading: json['latest_reading'] is Map<String, dynamic>
          ? SensorReading.fromJson(
              json['latest_reading'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}
