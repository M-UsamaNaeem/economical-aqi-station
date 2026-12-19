class VehicleEmission {
  final int id;
  final String nodeId;
  final String? nodeName;
  final String vehicleNumber;
  final String vehicleType;
  final double coPpm;
  final double pm25Spike;
  final double smokeOpacity;
  final String status;
  final String notes;
  final DateTime recordedAt;

  const VehicleEmission({
    required this.id,
    required this.nodeId,
    this.nodeName,
    required this.vehicleNumber,
    required this.vehicleType,
    required this.coPpm,
    required this.pm25Spike,
    required this.smokeOpacity,
    required this.status,
    required this.notes,
    required this.recordedAt,
  });

  factory VehicleEmission.fromJson(Map<String, dynamic> json) {
    return VehicleEmission(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nodeId: (json['node_id'] ?? '').toString(),
      nodeName: json['node_name']?.toString(),
      vehicleNumber: (json['vehicle_number'] ?? '').toString(),
      vehicleType: (json['vehicle_type'] ?? 'Car').toString(),
      coPpm: (json['co_ppm'] as num?)?.toDouble() ?? 0.0,
      pm25Spike: (json['pm25_spike'] as num?)?.toDouble() ?? 0.0,
      smokeOpacity: (json['smoke_opacity'] as num?)?.toDouble() ?? 0.0,
      status: (json['status'] ?? 'Normal').toString(),
      notes: (json['notes'] ?? '').toString(),
      recordedAt: DateTime.tryParse((json['recorded_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
