import 'package:flutter/material.dart';

class AqiHelper {
  static String getCategory(int aqi) {
    if (aqi <= 50) return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Sensitive';
    if (aqi <= 200) return 'Unhealthy';
    if (aqi <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }

  static String getConditionLabel(int aqi) {
    if (aqi <= 50) return 'Clear';
    if (aqi <= 100) return 'Fair';
    if (aqi <= 150) return 'Misty';
    if (aqi <= 200) return 'Hazy';
    if (aqi <= 300) return 'Heavy Smog';
    return 'Severe Smog';
  }

  static Color getCategoryColor(int aqi) {
    if (aqi <= 50) return const Color(0xFF34D399);
    if (aqi <= 100) return const Color(0xFFFBBF24);
    if (aqi <= 150) return const Color(0xFFFB923C);
    if (aqi <= 200) return const Color(0xFFF87171);
    if (aqi <= 300) return const Color(0xFFC084FC);
    return const Color(0xFFE11D48);
  }

  static Color getCategoryColorByName(String category) {
    final c = category.toLowerCase();
    if (c.contains('good')) return const Color(0xFF34D399);
    if (c.contains('moderate')) return const Color(0xFFFBBF24);
    if (c.contains('sensitive')) return const Color(0xFFFB923C);
    if (c.contains('very unhealthy')) return const Color(0xFFC084FC);
    if (c.contains('unhealthy')) return const Color(0xFFF87171);
    return const Color(0xFFE11D48);
  }

  /// Dynamic atmospheric sky gradient matching the Lahore weather demo aesthetic.
  static List<Color> getSkyGradient(int aqi) {
    if (aqi <= 50) {
      return const [Color(0xFF4A7DB3), Color(0xFF6B99C8), Color(0xFF8FB4D9)];
    }
    if (aqi <= 100) {
      return const [Color(0xFF5E7E9B), Color(0xFF7D95AB), Color(0xFF9BAAB8)];
    }
    if (aqi <= 150) {
      return const [Color(0xFF727C88), Color(0xFF88929D), Color(0xFF9EA6B0)];
    }
    if (aqi <= 200) {
      // Iconic Lahore hazy grey-slate look from user UI demos
      return const [Color(0xFF77808B), Color(0xFF8D96A0), Color(0xFF9EA6AF)];
    }
    if (aqi <= 300) {
      return const [Color(0xFF68707D), Color(0xFF7F8794), Color(0xFF949BA6)];
    }
    return const [Color(0xFF5A5D6E), Color(0xFF717586), Color(0xFF898C9B)];
  }

  static IconData getConditionIcon(int aqi) {
    if (aqi <= 50) return Icons.wb_sunny_rounded;
    if (aqi <= 100) return Icons.wb_cloudy_rounded;
    if (aqi <= 150) return Icons.cloud_rounded;
    if (aqi <= 200) return Icons.foggy;
    return Icons.masks_rounded;
  }

  static IconData getLifeIndexIcon(String key) {
    switch (key) {
      case 'mask':
        return Icons.masks_rounded;
      case 'exercise':
        return Icons.sports_basketball_rounded;
      case 'ventilation':
        return Icons.window_rounded;
      case 'purifier':
        return Icons.air_rounded;
      case 'health':
        return Icons.medication_rounded;
      case 'commute':
        return Icons.directions_car_rounded;
      default:
        return Icons.tips_and_updates_rounded;
    }
  }

  static String getPm25Note(double pm25) {
    if (pm25 <= 12) return 'Within WHO safe guideline';
    if (pm25 <= 35.4) return 'Acceptable fine particles';
    if (pm25 <= 55.4) return 'Elevated fine particulate matter';
    if (pm25 <= 150.4) return 'Unhealthy fine smog particles';
    return 'Severe fine particles — mask required';
  }

  static String getPm10Note(double pm10) {
    if (pm10 <= 54) return 'Clean air, minimal coarse dust';
    if (pm10 <= 154) return 'Moderate road & construction dust';
    if (pm10 <= 254) return 'High dust concentration outdoors';
    return 'Heavy industrial & road dust alert';
  }

  static String getHumidityNote(double humidity) {
    if (humidity >= 70) return 'Very muggy, feeling uncomfortable';
    if (humidity >= 55) return 'Slightly humid outdoor air';
    if (humidity >= 35) return 'Comfortable humidity level';
    return 'Dry air, stay hydrated';
  }

  static String getShortAlert(int aqi) {
    if (aqi <= 50) return 'Clean air, safe for all outdoor plans';
    if (aqi <= 100) return 'Moderate air, sensitive groups take care';
    if (aqi <= 150) return 'Limit prolonged outdoor exertion';
    if (aqi <= 200) return 'Health alert, wear mask outdoors';
    return 'Health alert, avoid all outdoor exposure';
  }
}
