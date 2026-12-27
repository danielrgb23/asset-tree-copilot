import 'package:asset_tree_copilot/domain/assets/asset_node.dart';

/// Gera uma planta determinística com exatamente [size] itens: linhas com
/// 10 motores, cada motor com um sensor de energia e um de vibração.
List<AssetNode> generateSyntheticPlant(int size) {
  final nodes = <AssetNode>[];
  for (var line = 1; nodes.length < size; line++) {
    final lineId = 'line-$line';
    nodes.add(
      AssetNode(id: lineId, name: 'Linha $line', kind: AssetKind.location),
    );
    for (var motor = 1; motor <= 10; motor++) {
      final motorId = '$lineId-motor-$motor';
      nodes
        ..add(
          AssetNode(
            id: motorId,
            name: 'Motor $line.$motor',
            kind: AssetKind.asset,
            locationId: lineId,
          ),
        )
        ..add(
          AssetNode(
            id: '$motorId-energy',
            name: 'Sensor de energia $line.$motor',
            kind: AssetKind.component,
            parentId: motorId,
            sensorType: SensorType.energy,
            status: SensorStatus.operating,
          ),
        )
        ..add(
          AssetNode(
            id: '$motorId-vibration',
            name: 'Sensor de vibração $line.$motor',
            kind: AssetKind.component,
            parentId: motorId,
            sensorType: SensorType.vibration,
            // Um motor crítico a cada 25 linhas, para o filtro ter o que achar.
            status: line % 25 == 0 && motor == 7
                ? SensorStatus.alert
                : SensorStatus.operating,
          ),
        );
    }
  }
  return nodes.sublist(0, size);
}
