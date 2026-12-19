class SensorReading {
  final int id;
  final String nodeId;
  final String? nodeName;
  final String? zoneType;
  final int aqi;
  final String category;
  final double pm25;
  final double pm10;
  final double temperature;
  final double humidity;
  final double coPpm;
  final double no2Ppb;
  final double vocIndex;
  final String source;
  final DateTime recordedAt;

  const SensorReading({
    required this.id,
    required this.nodeId,
    this.nodeName,
    this.zoneType,
    required this.aqi,
    required this.category,
    required this.pm25,
    required this.pm10,
    required this.temperature,
    required this.humidity,
    required this.coPpm,
    required this.no2Ppb,
    required this.vocIndex,
    this.source = 'seed',
    required this.recordedAt,
  });

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nodeId: (json['node_id'] ?? '').toString(),
      nodeName: json['node_name']?.toString(),
      zoneType: json['zone_type']?.toString(),
      aqi: (json['aqi'] as num?)?.toInt() ?? 0,
      category: (json['category'] ?? 'Moderate').toString(),
      pm25: (json['pm25'] as num?)?.toDouble() ?? 0.0,
      pm10: (json['pm10'] as num?)?.toDouble() ?? 0.0,
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.0,
      humidity: (json['humidity'] as num?)?.toDouble() ?? 0.0,
      coPpm: (json['co_ppm'] as num?)?.toDouble() ?? 0.0,
      no2Ppb: (json['no2_ppb'] as num?)?.toDouble() ?? 0.0,
      vocIndex: (json['voc_index'] as num?)?.toDouble() ?? 0.0,
      source: (json['source'] ?? 'seed').toString(),
      recordedAt: DateTime.tryParse((json['recorded_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
