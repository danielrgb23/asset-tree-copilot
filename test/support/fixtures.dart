import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';

AssetNode location(String id, String name, {String? parent}) => AssetNode(
  id: id,
  name: name,
  kind: AssetKind.location,
  parentId: parent,
);

AssetNode asset(String id, String name, {String? parent, String? location}) =>
    AssetNode(
      id: id,
      name: name,
      kind: AssetKind.asset,
      parentId: parent,
      locationId: location,
    );

AssetNode sensor(
  String id,
  String name, {
  String? parent,
  SensorType type = SensorType.vibration,
  SensorStatus status = SensorStatus.operating,
}) => AssetNode(
  id: id,
  name: name,
  kind: AssetKind.component,
  parentId: parent,
  sensorType: type,
  status: status,
);

/// Produção > Motor A (vibração crítica, energia ok), Motor B (vibração ok);
/// Utilidades > Bomba Reserva (energia crítica).
AssetTree smallPlant() => AssetTree.build([
  location('prod', 'Produção'),
  location('util', 'Utilidades'),
  asset('motor-a', 'Motor A', location: 'prod'),
  asset('motor-b', 'Motor B', location: 'prod'),
  asset('bomba', 'Bomba Reserva', location: 'util'),
  sensor(
    'a-vib',
    'Mancal',
    parent: 'motor-a',
    status: SensorStatus.alert,
  ),
  sensor('a-ene', 'Corrente', parent: 'motor-a', type: SensorType.energy),
  sensor('b-vib', 'Eixo', parent: 'motor-b'),
  sensor(
    'p-ene',
    'Consumo',
    parent: 'bomba',
    type: SensorType.energy,
    status: SensorStatus.alert,
  ),
]);

List<String> idsOf(AssetTree tree, Iterable<int> positions) => [
  for (final position in positions) tree.nodeAt(position).id,
];

List<String> allIds(AssetTree tree) =>
    idsOf(tree, Iterable.generate(tree.length));
