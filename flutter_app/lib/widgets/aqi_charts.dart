import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/utils/aqi_helper.dart';
import '../models/aqi_node.dart';
import '../models/dashboard_models.dart';

class NetworkTrendLineChart extends StatelessWidget {
  final List<NetworkTrendPoint> points;

  const NetworkTrendLineChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('No trend data available yet')),
      );
    }

    final aqiSpots = <FlSpot>[];
    final pm25Spots = <FlSpot>[];
    double maxY = 100;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      aqiSpots.add(FlSpot(i.toDouble(), p.avgAqi.toDouble()));
      pm25Spots.add(FlSpot(i.toDouble(), p.avgPm25));
      if (p.avgAqi > maxY) maxY = p.avgAqi.toDouble();
      if (p.avgPm25 > maxY) maxY = p.avgPm25;
    }
    maxY = (maxY * 1.18).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _legendDot(const Color(0xFF60A5FA), 'Avg AQI'),
            const SizedBox(width: 16),
            _legendDot(const Color(0xFFF59E0B), 'PM2.5 (µg/m³)'),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 210,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: Colors.white.withOpacity(0.08),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 38,
                    getTitlesWidget: (val, _) => Text(
                      val.toInt().toString(),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: (points.length / 4).clamp(1, 6).toDouble(),
                    getTitlesWidget: (val, _) {
                      final idx = val.toInt();
                      if (idx < 0 || idx >= points.length) {
                        return const SizedBox.shrink();
                      }
                      final dt = DateTime.tryParse(points[idx].hourBucket);
                      final label = dt != null
                          ? '${dt.toLocal().hour.toString().padLeft(2, '0')}:00'
                          : '#$idx';
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          label,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 10,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: aqiSpots,
                  isCurved: true,
                  color: const Color(0xFF60A5FA),
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    color: const Color(0xFF60A5FA).withOpacity(0.14),
                  ),
                ),
                LineChartBarData(
                  spots: pm25Spots,
                  isCurved: true,
                  color: const Color(0xFFF59E0B),
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12),
        ),
      ],
    );
  }
}

class NodeComparisonBarChart extends StatelessWidget {
  final List<AqiNode> nodes;

  const NodeComparisonBarChart({super.key, required this.nodes});

  @override
  Widget build(BuildContext context) {
    if (nodes.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('No nodes available')),
      );
    }

    double maxY = 100;
    for (final n in nodes) {
      final aqi = (n.latestReading?.aqi ?? 0).toDouble();
      if (aqi > maxY) maxY = aqi;
    }
    maxY = (maxY * 1.2).ceilToDouble();

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Colors.white.withOpacity(0.08),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (val, _) => Text(
                  val.toInt().toString(),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.55),
                    fontSize: 10,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (val, _) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= nodes.length) {
                    return const SizedBox.shrink();
                  }
                  final shortName = nodes[idx].name.split(' ').first;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      shortName.length > 8
                          ? '${shortName.substring(0, 7)}.'
                          : shortName,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 10,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(nodes.length, (i) {
            final aqi = nodes[i].latestReading?.aqi ?? 0;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: aqi.toDouble(),
                  width: 20,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  color: AqiHelper.getCategoryColor(aqi),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class DistributionPieChart extends StatelessWidget {
  final List<CategorySlice> slices;
  final bool useAqiColors;

  const DistributionPieChart({
    super.key,
    required this.slices,
    this.useAqiColors = true,
  });

  static const List<Color> _palette = [
    Color(0xFF60A5FA),
    Color(0xFFF59E0B),
    Color(0xFF34D399),
    Color(0xFFF87171),
    Color(0xFFC084FC),
    Color(0xFF2DD4BF),
  ];

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.count);
    if (slices.isEmpty || total == 0) {
      return const SizedBox(
        height: 170,
        child: Center(child: Text('No distribution data yet')),
      );
    }

    return Row(
      children: [
        SizedBox(
          width: 155,
          height: 155,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              sections: List.generate(slices.length, (i) {
                final s = slices[i];
                final pct = ((s.count / total) * 100).round();
                final color = useAqiColors
                    ? AqiHelper.getCategoryColorByName(s.label)
                    : _palette[i % _palette.length];
                return PieChartSectionData(
                  value: s.count.toDouble(),
                  title: '$pct%',
                  color: color,
                  radius: 44,
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(slices.length, (i) {
              final s = slices[i];
              final color = useAqiColors
                  ? AqiHelper.getCategoryColorByName(s.label)
                  : _palette[i % _palette.length];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                    Text(
                      '${s.count}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
