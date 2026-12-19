import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/utils/aqi_helper.dart';
import '../../models/aqi_node.dart';
import '../../state/aqi_controller.dart';
import '../../widgets/aqi_charts.dart';
import 'add_vehicle_sheet.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AqiController controller;

  const AdminDashboardScreen({super.key, required this.controller});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedNodeFilter = 'ALL';
  int _selectedDays = 7;
  String _selectedVehicleType = 'ALL';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.loadAdminData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overview = widget.controller.adminOverview;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Admin Station Control',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              'Multi-Node Cloud & Vehicle Emissions',
              style: TextStyle(fontSize: 11.5, color: Colors.white60),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => widget.controller.loadAdminData(
              filterNodeId: _selectedNodeFilter == 'ALL' ? null : _selectedNodeFilter,
              days: _selectedDays,
              vehicleType: _selectedVehicleType == 'ALL' ? null : _selectedVehicleType,
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: widget.controller.logoutAdmin,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          indicatorColor: const Color(0xFF60A5FA),
          tabs: const [
            Tab(icon: Icon(Icons.hub_outlined, size: 18), text: 'Nodes'),
            Tab(icon: Icon(Icons.pie_chart_outline, size: 18), text: 'Graphs'),
            Tab(icon: Icon(Icons.history_rounded, size: 18), text: 'Past Data'),
            Tab(icon: Icon(Icons.local_shipping_outlined, size: 18), text: 'Vehicles'),
          ],
        ),
      ),
      body: overview == null
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildNodesTab(),
                _buildAnalyticsTab(),
                _buildPastDataTab(),
                _buildVehiclesTab(),
              ],
            ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          if (_tabController.index == 0) {
            return FloatingActionButton.extended(
              onPressed: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AddNodeSheet(controller: widget.controller),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Node'),
            );
          }
          if (_tabController.index == 3) {
            return FloatingActionButton.extended(
              onPressed: () => showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => AddVehicleSheet(controller: widget.controller),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Log Vehicle'),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildNodesTab() {
    final o = widget.controller.adminOverview!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.75,
          children: [
            _kpiCard(
              'Active Nodes',
              '${o.activeNodes} / ${o.totalNodes}',
              Icons.router_rounded,
              const Color(0xFF34D399),
            ),
            _kpiCard(
              'Network Avg AQI',
              '${o.avgNetworkAqi}',
              Icons.air_rounded,
              AqiHelper.getCategoryColor(o.avgNetworkAqi),
            ),
            _kpiCard(
              'Stored Readings',
              '${o.totalReadings}',
              Icons.storage_rounded,
              const Color(0xFF60A5FA),
            ),
            _kpiCard(
              'Vehicle Violations',
              '${o.vehicleViolations} / ${o.totalVehicles}',
              Icons.warning_amber_rounded,
              const Color(0xFFF87171),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Nodes Activated in Areas & Industries',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        ...o.nodes.map(_buildNodeCard),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.68),
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeCard(AqiNode node) {
    final latest = node.latestReading;
    final aqi = latest?.aqi ?? 0;
    final color = AqiHelper.getCategoryColor(aqi);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      '$aqi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    Text(
                      'AQI',
                      style: TextStyle(fontSize: 10, color: color),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      node.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${node.id} · ${node.zoneType} · ${node.city}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: node.isActive,
                onChanged: (val) => widget.controller.toggleNode(node.id, val),
              ),
            ],
          ),
          if (latest != null) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _miniStat('PM2.5', '${latest.pm25.toStringAsFixed(1)} µg'),
                _miniStat('PM10', '${latest.pm10.toStringAsFixed(1)} µg'),
                _miniStat('Temp', '${latest.temperature.toStringAsFixed(1)}°C'),
                _miniStat('Hum', '${latest.humidity.toStringAsFixed(0)}%'),
                _miniStat('CO', '${latest.coPpm.toStringAsFixed(1)} ppm'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: Colors.white.withOpacity(0.5)),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    final o = widget.controller.adminOverview!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      children: [
        _chartSection(
          title: '24-Hour Network Sensor Trend (Line Graph)',
          subtitle: 'Average AQI & PM2.5 across all active ESP32 Wi-Fi stations',
          child: NetworkTrendLineChart(points: o.networkTrend),
        ),
        const SizedBox(height: 14),
        _chartSection(
          title: 'Area & Industry Node Comparison (Bar Chart)',
          subtitle: 'Latest live AQI reading per monitoring node',
          child: NodeComparisonBarChart(nodes: o.nodes),
        ),
        const SizedBox(height: 14),
        _chartSection(
          title: 'AQI Severity Breakdown (Pie Chart)',
          subtitle: 'Distribution of all cloud-logged readings by EPA severity band',
          child: DistributionPieChart(
            slices: o.categoryDistribution,
            useAqiColors: true,
          ),
        ),
        const SizedBox(height: 14),
        _chartSection(
          title: 'Vehicle Emissions by Vehicle Type (Pie Chart)',
          subtitle: 'Share of monitored emissions by transport category',
          child: DistributionPieChart(
            slices: o.vehicleByType,
            useAqiColors: false,
          ),
        ),
      ],
    );
  }

  Widget _chartSection({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.58)),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildPastDataTab() {
    final readings = widget.controller.pastReadings;
    final nodes = widget.controller.nodes;
    final csvUrl =
        '${widget.controller.repository.baseUrl}/api/readings/export.csv?node_id=$_selectedNodeFilter';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _selectedNodeFilter,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Node',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    const DropdownMenuItem(value: 'ALL', child: Text('All Nodes')),
                    ...nodes.map(
                      (n) => DropdownMenuItem(
                        value: n.id,
                        child: Text(n.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _selectedNodeFilter = v);
                    widget.controller.loadAdminData(
                      filterNodeId: v == 'ALL' ? null : v,
                      days: _selectedDays,
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<int>(
                value: _selectedDays,
                dropdownColor: const Color(0xFF1E293B),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('24h')),
                  DropdownMenuItem(value: 3, child: Text('3d')),
                  DropdownMenuItem(value: 7, child: Text('7d')),
                ],
                onChanged: (d) {
                  if (d == null) return;
                  setState(() => _selectedDays = d);
                  widget.controller.loadAdminData(
                    filterNodeId:
                        _selectedNodeFilter == 'ALL' ? null : _selectedNodeFilter,
                    days: d,
                  );
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Showing ${readings.length} cloud records · CSV: $csvUrl',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: Colors.white.withOpacity(0.55)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: readings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final r = readings[idx];
              final color = AqiHelper.getCategoryColor(r.aqi);
              return Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        '${r.aqi}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.nodeName ?? r.nodeId,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PM2.5: ${r.pm25.toStringAsFixed(1)} · PM10: ${r.pm10.toStringAsFixed(1)} · ${r.temperature.toStringAsFixed(1)}°C · ${r.humidity.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.white.withOpacity(0.68),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      DateFormat('MMM d\nHH:mm').format(r.recordedAt.toLocal()),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.55),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildVehiclesTab() {
    final allVehicles = widget.controller.vehicleEmissions;
    final filtered = _selectedVehicleType == 'ALL'
        ? allVehicles
        : allVehicles
            .where((v) => v.vehicleType == _selectedVehicleType)
            .toList();

    const types = ['ALL', 'Truck', 'Bus', 'Rickshaw', 'Car', 'Motorcycle', 'Van'];

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            itemCount: types.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final t = types[idx];
              final selected = t == _selectedVehicleType;
              return ChoiceChip(
                label: Text(t),
                selected: selected,
                onSelected: (_) => setState(() => _selectedVehicleType = t),
              );
            },
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, idx) {
              final v = filtered[idx];
              final statusColor = v.status == 'Violation'
                  ? const Color(0xFFF87171)
                  : v.status == 'Warning'
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFF34D399);

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            v.vehicleNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                v.vehicleType,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                v.nodeName ?? v.nodeId,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.white.withOpacity(0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: statusColor.withOpacity(0.6)),
                          ),
                          child: Text(
                            v.status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _miniStat('CO Emission', '${v.coPpm.toStringAsFixed(1)} ppm'),
                        _miniStat('PM2.5 Spike', '${v.pm25Spike.toStringAsFixed(0)} µg/m³'),
                        _miniStat('Smoke Opacity', '${v.smokeOpacity.toStringAsFixed(0)}%'),
                        _miniStat(
                          'Logged',
                          DateFormat('HH:mm').format(v.recordedAt.toLocal()),
                        ),
                      ],
                    ),
                    if (v.notes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        v.notes,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.65),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
