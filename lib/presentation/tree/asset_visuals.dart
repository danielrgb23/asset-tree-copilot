import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:material_ui/material_ui.dart';

IconData iconFor(AssetNode node) => switch (node) {
  AssetNode(kind: AssetKind.location) => Icons.location_on_outlined,
  AssetNode(kind: AssetKind.asset) => Icons.precision_manufacturing_outlined,
  AssetNode(sensorType: SensorType.energy) => Icons.bolt,
  AssetNode(sensorType: SensorType.vibration) => Icons.vibration,
  AssetNode() => Icons.sensors,
};

String kindLabel(AssetNode node) => switch (node) {
  AssetNode(kind: AssetKind.location) => 'local',
  AssetNode(kind: AssetKind.asset) => 'ativo',
  AssetNode(sensorType: SensorType.energy) => 'sensor de energia',
  AssetNode(sensorType: SensorType.vibration) => 'sensor de vibração',
  AssetNode() => 'componente',
};
