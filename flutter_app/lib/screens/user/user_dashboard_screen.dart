import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/utils/aqi_helper.dart';
import '../../models/dashboard_models.dart';
import '../../state/aqi_controller.dart';
import '../../widgets/aqi_charts.dart';
import '../../widgets/atmospheric_background.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/node_selector_sheet.dart';

class UserDashboardScreen extends StatelessWidget {
  final AqiController controller;
  final VoidCallback onOpenAdmin;

  const UserDashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final data = controller.dashboard;
    if (data == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF77808B),
        body: Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    final latest = data.latest;
    final aqiColor = AqiHelper.getCategoryColor(latest.aqi);

    return AtmosphericBackground(
      aqi: latest.aqi,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: RefreshIndicator(
            color: Colors.white,
            backgroundColor: const Color(0xFF1E293B),
            onRefresh: () => controller.refreshAll(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                _buildTopBar(context, data),
                _buildSourceBanner(context, latest.source),
                const SizedBox(height: 18),
                _buildHeroSection(data, aqiColor),
                const SizedBox(height: 26),
                _buildAdvisoryCard(data),
                const SizedBox(height: 14),
                _buildHourlyStripCard(data),
                const SizedBox(height: 14),
                _buildSevenDayHistoryCard(context, data),
                const SizedBox(height: 14),
                _buildMetricGrid(data),
                const SizedBox(height: 14),
                _buildLifeIndexCard(data),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, NodeDashboardData data) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => _openNodePicker(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.node.city,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 14,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${data.node.name} · ${data.node.zoneType}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Matches the frosted 2-icon capsule from your UI demo screenshots
        GlassCard(
          borderRadius: 28,
          opacity: 0.14,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Switch Monitoring Node',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.format_list_bulleted_rounded,
                  color: Colors.white,
                ),
                onPressed: () => _openNodePicker(context),
              ),
              IconButton(
                tooltip: 'Connection & Server Settings',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.settings_outlined,
                  color: Colors.white,
                ),
                onPressed: () => _openSettingsDialog(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSourceBanner(BuildContext context, String source) {
    final bool isHardware = source == 'esp32';
    final bool isLivePublic = source == 'open-meteo';

    final Color dotColor = isHardware
        ? const Color(0xFF34D399)
        : isLivePublic
            ? const Color(0xFF38BDF8)
            : Colors.amberAccent;

    final String label = isHardware
        ? 'ESP32 Hardware Live · Cloud Synced'
        : isLivePublic
            ? (controller.isOfflineFallback
                ? 'Live Lahore AQI (Open-Meteo) · Tap to link Cloud/ESP32'
                : 'Cloud Live AQI (Open-Meteo) · Ready for ESP32')
            : 'Offline Demo Mode · Tap to set Cloud URL';

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GlassCard(
        borderRadius: 14,
        opacity: 0.2,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        onTap: () => _openSettingsDialog(context),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 11.5, color: Colors.white),
              ),
            ),
            Text(
              'Server',
              style: TextStyle(
                fontSize: 11.5,
                color: dotColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection(NodeDashboardData data, Color aqiColor) {
    final latest = data.latest;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${latest.aqi}',
              style: const TextStyle(
                fontSize: 84,
                fontWeight: FontWeight.w300,
                color: Colors.white,
                height: 1.0,
                letterSpacing: -2,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14, left: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AQI',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: aqiColor.withOpacity(0.24),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: aqiColor.withOpacity(0.7)),
                    ),
                    child: Text(
                      '${latest.temperature.toStringAsFixed(0)}°C',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${AqiHelper.getConditionLabel(latest.aqi)}   ${data.minTemp.toStringAsFixed(0)}° / ${data.maxTemp.toStringAsFixed(0)}°',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w400,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'PM2.5 ${latest.pm25.toStringAsFixed(1)} µg/m³  ·  PM10 ${latest.pm10.toStringAsFixed(1)} µg/m³',
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withOpacity(0.78),
          ),
        ),
      ],
    );
  }

  Widget _buildAdvisoryCard(NodeDashboardData data) {
    final s = data.suggestions;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_outlined, size: 19, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.headline,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.bannerText,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: Colors.white.withOpacity(0.88),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.humidityNote,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: Colors.white.withOpacity(0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourlyStripCard(NodeDashboardData data) {
    final items = data.hourly;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.access_time_rounded,
                  size: 16, color: Colors.white.withOpacity(0.78)),
              const SizedBox(width: 6),
              Text(
                'Past 24 Hours (AQI & PM2.5)',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.82),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 18),
              itemBuilder: (context, idx) {
                final r = items[idx];
                final isLatest = idx == items.length - 1;
                final timeLabel = isLatest
                    ? 'Now'
                    : DateFormat('h a').format(r.recordedAt.toLocal());
                final color = AqiHelper.getCategoryColor(r.aqi);
                return SizedBox(
                  width: 58,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        timeLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isLatest ? FontWeight.bold : FontWeight.normal,
                          color: Colors.white.withOpacity(isLatest ? 1 : 0.8),
                        ),
                      ),
                      Icon(
                        AqiHelper.getConditionIcon(r.aqi),
                        color: color,
                        size: 24,
                      ),
                      Text(
                        '${r.aqi}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${r.pm25.toStringAsFixed(0)}µg',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.white.withOpacity(0.68),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSevenDayHistoryCard(BuildContext context, NodeDashboardData data) {
    final days = data.daily;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 15, color: Colors.white.withOpacity(0.78)),
              const SizedBox(width: 6),
              Text(
                'Past 7 Days (AQI & PM)',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.82),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(days.length, (i) {
            final d = days[i];
            final dt = DateTime.tryParse(d.date);
            final dayLabel = i == 0
                ? 'Today'
                : (dt != null ? DateFormat('MMM d').format(dt) : d.date);
            final color = AqiHelper.getCategoryColor(d.avgAqi);
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: i == days.length - 1
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 70,
                    child: Text(
                      dayLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(AqiHelper.getConditionIcon(d.avgAqi),
                      size: 20, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AqiHelper.getCategory(d.avgAqi),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white.withOpacity(0.84),
                      ),
                    ),
                  ),
                  Text(
                    'PM ${d.avgPm25.toStringAsFixed(0)} · AQI ${d.minAqi}/${d.maxAqi}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.14),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              onPressed: () => _openPastTrendSheet(context, data),
              child: const Text('More'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricGrid(NodeDashboardData data) {
    final latest = data.latest;
    final aqiColor = AqiHelper.getCategoryColor(latest.aqi);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.08,
      children: [
        _metricTile(
          icon: Icons.air_rounded,
          title: 'Air Quality',
          value: '${latest.aqi}',
          unit: AqiHelper.getCategory(latest.aqi),
          accent: aqiColor,
          subtitle: AqiHelper.getShortAlert(latest.aqi),
        ),
        _metricTile(
          icon: Icons.grain_rounded,
          title: 'PM2.5',
          value: latest.pm25.toStringAsFixed(1),
          unit: 'µg/m³',
          subtitle: AqiHelper.getPm25Note(latest.pm25),
        ),
        _metricTile(
          icon: Icons.blur_on_rounded,
          title: 'PM10',
          value: latest.pm10.toStringAsFixed(1),
          unit: 'µg/m³',
          subtitle: AqiHelper.getPm10Note(latest.pm10),
        ),
        _metricTile(
          icon: Icons.thermostat_rounded,
          title: 'Temperature',
          value: '${latest.temperature.toStringAsFixed(1)}°',
          unit: 'C',
          subtitle:
              'Daily range ${data.minTemp.toStringAsFixed(0)}° / ${data.maxTemp.toStringAsFixed(0)}°',
        ),
        _metricTile(
          icon: Icons.water_drop_outlined,
          title: 'Humidity',
          value: '${latest.humidity.toStringAsFixed(0)}%',
          unit: '',
          subtitle: AqiHelper.getHumidityNote(latest.humidity),
        ),
        _metricTile(
          icon: Icons.co2_rounded,
          title: 'CO / Gas',
          value: latest.coPpm.toStringAsFixed(1),
          unit: 'ppm',
          subtitle: 'NO2 ${latest.no2Ppb.toStringAsFixed(0)} ppb · VOC ${latest.vocIndex.toStringAsFixed(0)}',
        ),
      ],
    );
  }

  Widget _metricTile({
    required IconData icon,
    required String title,
    required String value,
    required String unit,
    required String subtitle,
    Color? accent,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.white.withOpacity(0.76)),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    unit,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: accent ?? Colors.white70,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const Spacer(),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              color: Colors.white.withOpacity(0.75),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLifeIndexCard(NodeDashboardData data) {
    final items = data.suggestions.lifeIndex;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.umbrella_rounded,
                  size: 16, color: Colors.white.withOpacity(0.78)),
              const SizedBox(width: 6),
              Text(
                'Health Suggestions & Life Index',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.84),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 18,
              childAspectRatio: 1.5,
            ),
            itemBuilder: (context, idx) {
              final item = items[idx];
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    AqiHelper.getLifeIndexIcon(item.key),
                    size: 28,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.advice,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _openNodePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => NodeSelectorSheet(
        nodes: controller.nodes,
        selectedNodeId: controller.selectedNodeId,
        onSelected: (id) => controller.selectNode(id),
      ),
    );
  }

  void _openPastTrendSheet(BuildContext context, NodeDashboardData data) {
    final points = data.hourly
        .map(
          (r) => NetworkTrendPoint(
            hourBucket: r.recordedAt.toIso8601String(),
            avgAqi: r.aqi,
            avgPm25: r.pm25,
            avgPm10: r.pm10,
          ),
        )
        .toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151E2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${data.node.name} — Past AQI & PM Trend',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              '24-hour particulate and air quality history',
              style: TextStyle(fontSize: 12.5, color: Colors.white.withOpacity(0.6)),
            ),
            const SizedBox(height: 16),
            NetworkTrendLineChart(points: points),
          ],
        ),
      ),
    );
  }

  void _openSettingsDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151E2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Settings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: Colors.white.withOpacity(0.06),
              leading: const Icon(
                Icons.cloud_done_outlined,
                color: Color(0xFF38BDF8),
              ),
              title: const Text('Cloud Server Connection'),
              subtitle: Text(
                controller.repository.baseUrl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.65)),
              ),
              trailing: const Icon(Icons.edit_outlined, size: 18),
              onTap: () {
                Navigator.pop(sheetCtx);
                _openServerUrlDialog(context);
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: Colors.white.withOpacity(0.06),
              leading: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Color(0xFF60A5FA),
              ),
              title: const Text('Admin Station Control'),
              subtitle: Text(
                controller.isAdminLoggedIn
                    ? 'Signed in as ${controller.adminUsername ?? 'admin'}'
                    : 'Nodes, sensor charts, past data & vehicle logs',
                style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.65)),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(sheetCtx);
                onOpenAdmin();
              },
            ),
            const SizedBox(height: 14),
            Text(
              'EcoAQI Monitoring Station · ${controller.repository.backendLabel}',
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.white.withOpacity(0.48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openServerUrlDialog(BuildContext context) {
    final urlCtrl = TextEditingController(text: controller.repository.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF151E2E),
        title: const Text('Cloud Server URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active Backend: ${controller.repository.backendLabel}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF60A5FA)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Backend API Base URL',
                hintText: 'https://economical-aqi-station.vercel.app',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Default cloud server is pre-configured. You can switch to a local IP (e.g. http://192.168.1.x:4000) for offline lab testing.',
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.white.withOpacity(0.65),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              controller.updateServerUrl(urlCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save & Sync'),
          ),
        ],
      ),
    );
  }
}
