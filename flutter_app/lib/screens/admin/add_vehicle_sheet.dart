import 'package:flutter/material.dart';
import '../../models/aqi_node.dart';
import '../../state/aqi_controller.dart';

class AddVehicleSheet extends StatefulWidget {
  final AqiController controller;

  const AddVehicleSheet({super.key, required this.controller});

  @override
  State<AddVehicleSheet> createState() => _AddVehicleSheetState();
}

class _AddVehicleSheetState extends State<AddVehicleSheet> {
  final _plateCtrl = TextEditingController();
  final _coCtrl = TextEditingController(text: '7.5');
  final _pm25Ctrl = TextEditingController(text: '145');
  final _opacityCtrl = TextEditingController(text: '48');
  final _notesCtrl = TextEditingController();

  String _vehicleType = 'Truck';
  late String _nodeId;
  bool _saving = false;

  static const _types = ['Truck', 'Bus', 'Rickshaw', 'Car', 'Motorcycle', 'Van'];

  @override
  void initState() {
    super.initState();
    _nodeId = widget.controller.nodes.isNotEmpty
        ? widget.controller.nodes.first.id
        : 'NODE-LHR-04';
  }

  @override
  void dispose() {
    _plateCtrl.dispose();
    _coCtrl.dispose();
    _pm25Ctrl.dispose();
    _opacityCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_plateCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.controller.recordVehicleEmission(
        nodeId: _nodeId,
        vehicleNumber: _plateCtrl.text.trim(),
        vehicleType: _vehicleType,
        coPpm: double.tryParse(_coCtrl.text) ?? 0,
        pm25Spike: double.tryParse(_pm25Ctrl.text) ?? 0,
        smokeOpacity: double.tryParse(_opacityCtrl.text) ?? 0,
        notes: _notesCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<AqiNode> nodes = widget.controller.nodes;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151E2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Log Vehicle Emission',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _plateCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Vehicle Number (e.g. LEA-4821)',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _vehicleType,
                      decoration: const InputDecoration(labelText: 'Vehicle Type'),
                      items: _types
                          .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _vehicleType = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: nodes.any((n) => n.id == _nodeId) ? _nodeId : null,
                      decoration: const InputDecoration(labelText: 'Station Node'),
                      items: nodes
                          .map(
                            (n) => DropdownMenuItem(
                              value: n.id,
                              child: Text(n.name, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _nodeId = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _coCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'CO (ppm)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _pm25Ctrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'PM2.5 Spike'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _opacityCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Smoke %'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Observation / Notes (optional)',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: Text(_saving ? 'Saving...' : 'Save Vehicle Emission'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddNodeSheet extends StatefulWidget {
  final AqiController controller;

  const AddNodeSheet({super.key, required this.controller});

  @override
  State<AddNodeSheet> createState() => _AddNodeSheetState();
}

class _AddNodeSheetState extends State<AddNodeSheet> {
  final _idCtrl = TextEditingController(text: 'NODE-LHR-06');
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Lahore');
  String _zoneType = 'Industrial';
  bool _saving = false;

  static const _zones = ['Industrial', 'Commercial', 'Residential', 'Highway'];

  @override
  void dispose() {
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.controller.registerNode(
        id: _idCtrl.text.trim().toUpperCase(),
        name: _nameCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        zoneType: _zoneType,
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151E2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Activate New ESP32 Node',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _idCtrl,
              decoration: const InputDecoration(labelText: 'Node ID (e.g. NODE-LHR-06)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Area or Industry Name (e.g. Quaid-e-Azam Industrial)',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(labelText: 'City'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _zoneType,
                    decoration: const InputDecoration(labelText: 'Zone Type'),
                    items: _zones
                        .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _zoneType = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.router_rounded),
              label: Text(_saving ? 'Activating...' : 'Register & Activate Node'),
            ),
          ],
        ),
      ),
    );
  }
}
