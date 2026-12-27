import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';

/// Lê o formato da API: listas planas de empresas, locais e ativos. Os dados
/// de demonstração usam o mesmo formato.
abstract final class AssetJsonParser {
  static List<Company> companies(Object? json) => [
    for (final record in _records(json))
      Company(id: _required(record, 'id'), name: _required(record, 'name')),
  ];

  static List<AssetNode> locations(Object? json) => [
    for (final record in _records(json))
      AssetNode(
        id: _required(record, 'id'),
        name: _required(record, 'name'),
        kind: AssetKind.location,
        parentId: _optional(record, 'parentId'),
      ),
  ];

  /// A mesma lista traz ativos e componentes; componente é o que tem sensor.
  static List<AssetNode> assets(Object? json) => [
    for (final record in _records(json)) _asset(record),
  ];

  static AssetNode _asset(Map<String, dynamic> record) {
    final sensorType = _optional(record, 'sensorType');
    return AssetNode(
      id: _required(record, 'id'),
      name: _required(record, 'name'),
      kind: sensorType == null ? AssetKind.asset : AssetKind.component,
      parentId: _optional(record, 'parentId'),
      locationId: _optional(record, 'locationId'),
      sensorType: switch (sensorType) {
        null => null,
        'energy' => SensorType.energy,
        'vibration' => SensorType.vibration,
        _ => SensorType.other,
      },
      status: switch (_optional(record, 'status')) {
        null => null,
        'operating' => SensorStatus.operating,
        'alert' => SensorStatus.alert,
        _ => SensorStatus.other,
      },
    );
  }

  static List<Map<String, dynamic>> _records(Object? json) {
    if (json is! List) throw _invalid('esperava uma lista');
    return [
      for (final item in json)
        if (item is Map<String, dynamic>)
          item
        else
          throw _invalid('item que não é objeto: $item'),
    ];
  }

  static String _required(Map<String, dynamic> record, String key) =>
      _optional(record, key) ?? (throw _invalid('"$key" ausente em $record'));

  static String? _optional(Map<String, dynamic> record, String key) {
    final value = record[key];
    if (value == null || value == '') return null;
    if (value is String) return value;
    throw _invalid('"$key" não é texto em $record');
  }

  static AssetDataException _invalid(String detail) =>
      AssetDataException(AssetDataFailure.invalidData, detail);
}
