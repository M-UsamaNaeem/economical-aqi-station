import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/utils/aqi_helper.dart';
import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';
import '../models/sensor_reading.dart';

/// Direct Open-Meteo Free Air Quality & Weather client (no API key required).
/// Used automatically so any tester installing the APK immediately sees real
/// live Lahore AQI & 7-day history even before a custom Render cloud URL is set.
class OpenMeteoService {
  Future<NodeDashboardData> fetchLiveDashboard(AqiNode node) async {
    final aqiUri = Uri.parse(
      'https://air-quality-api.open-meteo.com/v1/air-quality'
      '?latitude=${node.latitude}&longitude=${node.longitude}'
      '&current=us_aqi,pm10,pm2_5,carbon_monoxide,nitrogen_dioxide'
      '&hourly=us_aqi,pm10,pm2_5'
      '&past_days=6&forecast_days=1&timezone=auto',
    );
    final weatherUri = Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${node.latitude}&longitude=${node.longitude}'
      '&current=temperature_2m,relative_humidity_2m'
      '&daily=temperature_2m_max,temperature_2m_min'
      '&past_days=6&forecast_days=1&timezone=auto',
    );

    final responses = await Future.wait([
      http.get(aqiUri).timeout(const Duration(seconds: 8)),
      http.get(weatherUri).timeout(const Duration(seconds: 8)),
    ]);

    if (responses[0].statusCode != 200 || responses[1].statusCode != 200) {
      throw Exception('Open-Meteo unavailable');
    }

    final aqiJson = jsonDecode(responses[0].body) as Map<String, dynamic>;
    final weatherJson = jsonDecode(responses[1].body) as Map<String, dynamic>;

    final curAqi = (aqiJson['current'] as Map<String, dynamic>?) ?? {};
    final curWeather = (weatherJson['current'] as Map<String, dynamic>?) ?? {};

    final aqiVal = (curAqi['us_aqi'] as num?)?.round() ?? 120;
    final pm25 = (curAqi['pm2_5'] as num?)?.toDouble() ?? 45.0;
    final pm10 = (curAqi['pm10'] as num?)?.toDouble() ?? 70.0;
    final coPpm = ((curAqi['carbon_monoxide'] as num?)?.toDouble() ?? 300.0) / 1145.0;
    final no2Ppb = ((curAqi['nitrogen_dioxide'] as num?)?.toDouble() ?? 30.0) / 1.88;
    final temp = (curWeather['temperature_2m'] as num?)?.toDouble() ?? 22.0;
    final hum = (curWeather['relative_humidity_2m'] as num?)?.toDouble() ?? 55.0;

    final latest = SensorReading(
      id: DateTime.now().millisecondsSinceEpoch,
      nodeId: node.id,
      nodeName: node.name,
      zoneType: node.zoneType,
      aqi: aqiVal,
      category: AqiHelper.getCategory(aqiVal),
      pm25: double.parse(pm25.toStringAsFixed(1)),
      pm10: double.parse(pm10.toStringAsFixed(1)),
      temperature: double.parse(temp.toStringAsFixed(1)),
      humidity: double.parse(hum.toStringAsFixed(1)),
      coPpm: double.parse(coPpm.toStringAsFixed(2)),
      no2Ppb: double.parse(no2Ppb.toStringAsFixed(1)),
      vocIndex: (80 + pm25 * 0.9).roundToDouble(),
      source: 'open-meteo',
      recordedAt: DateTime.now(),
    );

    // Parse hourly readings (last 24 hours up to now)
    final hourlyMap = (aqiJson['hourly'] as Map<String, dynamic>?) ?? {};
    final times = (hourlyMap['time'] as List<dynamic>? ?? []).cast<String>();
    final hAqi = (hourlyMap['us_aqi'] as List<dynamic>? ?? []);
    final hPm25 = (hourlyMap['pm2_5'] as List<dynamic>? ?? []);
    final hPm10 = (hourlyMap['pm10'] as List<dynamic>? ?? []);

    final now = DateTime.now();
    final validHourly = <SensorReading>[];
    final byDate = <String, List<SensorReading>>{};

    for (var i = 0; i < times.length; i++) {
      final dt = DateTime.tryParse(times[i]);
      if (dt == null || dt.isAfter(now)) continue;
      final a = (i < hAqi.length ? (hAqi[i] as num?)?.round() : null) ?? aqiVal;
      final p25 = (i < hPm25.length ? (hPm25[i] as num?)?.toDouble() : null) ?? pm25;
      final p10 = (i < hPm10.length ? (hPm10[i] as num?)?.toDouble() : null) ?? pm10;

      final rec = SensorReading(
        id: i,
        nodeId: node.id,
        nodeName: node.name,
        aqi: a,
        category: AqiHelper.getCategory(a),
        pm25: double.parse(p25.toStringAsFixed(1)),
        pm10: double.parse(p10.toStringAsFixed(1)),
        temperature: temp,
        humidity: hum,
        coPpm: latest.coPpm,
        no2Ppb: latest.no2Ppb,
        vocIndex: latest.vocIndex,
        source: 'open-meteo',
        recordedAt: dt,
      );
      validHourly.add(rec);
      final dayKey = times[i].substring(0, 10);
      byDate.putIfAbsent(dayKey, () => []).add(rec);
    }

    final last24 = validHourly.length > 24
        ? validHourly.sublist(validHourly.length - 24)
        : validHourly;

    // Parse daily min/max temps
    final dailyW = (weatherJson['daily'] as Map<String, dynamic>?) ?? {};
    final dTimes = (dailyW['time'] as List<dynamic>? ?? []).cast<String>();
    final dMax = (dailyW['temperature_2m_max'] as List<dynamic>? ?? []);
    final dMin = (dailyW['temperature_2m_min'] as List<dynamic>? ?? []);
    final tempByDate = <String, List<double>>{};
    for (var i = 0; i < dTimes.length; i++) {
      final mn = (i < dMin.length ? (dMin[i] as num?)?.toDouble() : null) ?? temp - 4;
      final mx = (i < dMax.length ? (dMax[i] as num?)?.toDouble() : null) ?? temp + 4;
      tempByDate[dTimes[i]] = [mn, mx];
    }

    final sortedDates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    final daily = sortedDates.take(7).map((date) {
      final recs = byDate[date]!;
      final aqis = recs.map((e) => e.aqi).toList();
      final avgAqi = (aqis.reduce((a, b) => a + b) / aqis.length).round();
      final minAqi = aqis.reduce((a, b) => a < b ? a : b);
      final maxAqi = aqis.reduce((a, b) => a > b ? a : b);
      final avgPm25 = recs.map((e) => e.pm25).reduce((a, b) => a + b) / recs.length;
      final avgPm10 = recs.map((e) => e.pm10).reduce((a, b) => a + b) / recs.length;
      final tRange = tempByDate[date] ?? [temp - 4, temp + 4];
      return DailySummary(
        date: date,
        avgAqi: avgAqi,
        minAqi: minAqi,
        maxAqi: maxAqi,
        avgPm25: double.parse(avgPm25.toStringAsFixed(1)),
        avgPm10: double.parse(avgPm10.toStringAsFixed(1)),
        minTemp: double.parse(tRange[0].toStringAsFixed(1)),
        maxTemp: double.parse(tRange[1].toStringAsFixed(1)),
        avgHumidity: hum,
      );
    }).toList();

    final today = daily.isNotEmpty ? daily.first : null;
    final updatedNode = AqiNode(
      id: node.id,
      name: node.name,
      city: node.city,
      zoneType: node.zoneType,
      latitude: node.latitude,
      longitude: node.longitude,
      isActive: node.isActive,
      latestReading: latest,
    );

    return NodeDashboardData(
      node: updatedNode,
      latest: latest,
      minTemp: today?.minTemp ?? (temp - 4),
      maxTemp: today?.maxTemp ?? (temp + 4),
      minAqi: today?.minAqi ?? aqiVal,
      maxAqi: today?.maxAqi ?? aqiVal,
      hourly: last24.isNotEmpty ? last24 : [latest],
      daily: daily,
      suggestions: _buildSuggestions(latest),
    );
  }

  HealthSuggestions _buildSuggestions(SensorReading r) {
    final aqi = r.aqi;
    final headline = aqi <= 50
        ? 'Clean Air Quality'
        : aqi <= 100
            ? 'Moderate Air Quality'
            : aqi <= 150
                ? 'Sensitive Groups Alert'
                : aqi <= 200
                    ? 'Unhealthy Air Alert'
                    : aqi <= 300
                        ? 'Very Unhealthy Smog'
                        : 'Hazardous Air Emergency';

    final banner = aqi <= 100
        ? 'Live Open-Meteo reading: PM2.5 is ${r.pm25.toStringAsFixed(1)} µg/m³. Air is acceptable for outdoor plans.'
        : 'Live Open-Meteo reading: PM2.5 is ${r.pm25.toStringAsFixed(1)} µg/m³. Wear an N95 mask outdoors and limit prolonged outdoor exertion.';

    final humNote =
        'Humidity is ${r.humidity.toStringAsFixed(0)}%. ${AqiHelper.getHumidityNote(r.humidity)}.';

    return HealthSuggestions(
      headline: headline,
      bannerText: banner,
      humidityNote: humNote,
      lifeIndex: [
        LifeIndexItem(
          key: 'mask',
          title: 'Mask Advice',
          advice: aqi > 150
              ? 'Wear an N95/KN95 mask outdoors'
              : aqi > 100
                  ? 'Recommended for sensitive groups'
                  : 'No mask required right now',
        ),
        LifeIndexItem(
          key: 'exercise',
          title: 'Outdoor Exercise',
          advice: aqi > 150
              ? 'Move workouts indoors today'
              : aqi > 100
                  ? 'Reduce intense outdoor cardio'
                  : 'Good conditions for outdoor exercise',
        ),
        LifeIndexItem(
          key: 'ventilation',
          title: 'Windows & Ventilation',
          advice: aqi > 150
              ? 'Keep doors & windows closed'
              : 'Open windows for fresh air',
        ),
        LifeIndexItem(
          key: 'purifier',
          title: 'Air Purifier',
          advice: aqi > 150
              ? 'Run HEPA purifier on high mode'
              : aqi > 100
                  ? 'Run purifier on auto mode'
                  : 'Purifier not needed right now',
        ),
        LifeIndexItem(
          key: 'health',
          title: 'Sensitive Groups',
          advice: aqi > 150
              ? 'Keep inhalers ready; stay indoors'
              : 'Low respiratory risk today',
        ),
        LifeIndexItem(
          key: 'commute',
          title: 'Commute & Travel',
          advice: aqi > 150
              ? 'Use AC recirculation mode in vehicles'
              : 'Comfortable weather for travel',
        ),
      ],
    );
  }
}
