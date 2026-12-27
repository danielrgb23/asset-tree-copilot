import 'package:asset_tree_copilot/domain/assets/asset_filter.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';

/// Parâmetro de texto de uma ferramenta. Com [allowedValues], só aceita um
/// dos valores listados.
final class ToolParameter {
  const ToolParameter(
    this.name,
    this.description, {
    this.allowedValues,
    this.isRequired = false,
  });

  final String name;
  final String description;
  final List<String>? allowedValues;
  final bool isRequired;
}

final class ToolSpec {
  const ToolSpec(this.name, this.description, this.parameters);

  final String name;
  final String description;
  final List<ToolParameter> parameters;
}

/// Resultado de uma chamada. Erro de uso volta como dado, e não como exceção,
/// para que o modelo possa corrigir os argumentos.
final class ToolResult {
  const ToolResult.success({
    required this.total,
    required this.nodeIds,
    required this.json,
  }) : error = null;

  ToolResult.failure(String this.error)
    : total = 0,
      nodeIds = const [],
      json = {'error': error};

  /// Quantos ativos satisfazem a consulta, mesmo os cortados pelo limite.
  final int total;

  /// Ativos devolvidos, no máximo [AssetTools.maxItems].
  final List<String> nodeIds;

  /// Corpo entregue ao modelo.
  final Map<String, Object?> json;
  final String? error;
}

/// Ferramentas de consulta sobre uma árvore. Nenhuma delas altera dados.
final class AssetTools {
  const AssetTools(this._tree);

  static const String searchAssets = 'search_assets';
  static const String filterAssets = 'filter_assets';
  static const String assetPath = 'asset_path';

  /// Limite de itens por resposta, para não despejar a planta no modelo.
  static const int maxItems = 20;

  static const Map<String, SensorStatus> _statuses = {
    'critical': SensorStatus.alert,
    'operating': SensorStatus.operating,
  };
  static const Map<String, SensorType> _sensorTypes = {
    'energy': SensorType.energy,
    'vibration': SensorType.vibration,
  };
  static const Map<String, AssetKind> _kinds = {
    'location': AssetKind.location,
    'asset': AssetKind.asset,
    'component': AssetKind.component,
  };

  static final List<ToolSpec> specs = [
    ToolSpec(
      searchAssets,
      'Busca locais, ativos e componentes pelo nome.',
      [
        const ToolParameter(
          'query',
          'Palavras do nome, no singular, sem artigos. Ex.: "motor".',
          isRequired: true,
        ),
        ToolParameter(
          'kind',
          'Restringe o tipo de item.',
          allowedValues: _kinds.keys.toList(),
        ),
      ],
    ),
    ToolSpec(
      filterAssets,
      'Lista sensores por situação e/ou grandeza medida. Use para perguntas '
      'sobre o que está crítico ou operando. Informe ao menos status ou '
      'sensor_type.',
      [
        ToolParameter(
          'status',
          'Situação do sensor; critical significa em alerta.',
          allowedValues: _statuses.keys.toList(),
        ),
        ToolParameter(
          'sensor_type',
          'Grandeza medida pelo sensor.',
          allowedValues: _sensorTypes.keys.toList(),
        ),
        const ToolParameter(
          'query',
          'Palavras do nome do sensor ou de qualquer item acima dele. Ex.: '
              '"motor" traz sensores instalados em motores.',
        ),
        const ToolParameter(
          'within_id',
          'Id de um local ou ativo; só considera o que está dentro dele.',
        ),
      ],
    ),
    const ToolSpec(
      assetPath,
      'Devolve o caminho completo de um item, da raiz até ele.',
      [ToolParameter('id', 'Id do item.', isRequired: true)],
    ),
  ];

  final AssetTree _tree;

  ToolResult call(String name, Map<String, Object?> arguments) {
    final spec = specs.where((spec) => spec.name == name).firstOrNull;
    if (spec == null) return ToolResult.failure('Ferramenta "$name" não existe.');

    final values = <String, String>{};
    for (final parameter in spec.parameters) {
      final value = arguments[parameter.name];
      if (value == null || value == '') {
        if (parameter.isRequired) {
          return ToolResult.failure('Informe "${parameter.name}".');
        }
        continue;
      }
      if (value is! String) {
        return ToolResult.failure('"${parameter.name}" deve ser texto.');
      }
      final allowed = parameter.allowedValues;
      if (allowed != null && !allowed.contains(value)) {
        return ToolResult.failure(
          '"${parameter.name}" deve ser um de: ${allowed.join(', ')}.',
        );
      }
      values[parameter.name] = value;
    }

    return switch (name) {
      searchAssets => _search(values),
      filterAssets => _filter(values),
      _ => _path(values['id']!),
    };
  }

  ToolResult _search(Map<String, String> values) {
    final filter = AssetFilter(
      text: values['query']!,
      kind: _kinds[values['kind']],
    );
    if (filter.words.isEmpty) {
      return ToolResult.failure('"query" precisa ter letras ou números.');
    }
    return _list(_tree.filter(filter));
  }

  ToolResult _filter(Map<String, String> values) {
    final filter = AssetFilter(
      text: values['query'] ?? '',
      sensorType: _sensorTypes[values['sensor_type']],
      status: _statuses[values['status']],
    );
    if (!filter.targetsSensors) {
      return ToolResult.failure('Informe "status" ou "sensor_type".');
    }
    final withinId = values['within_id'];
    if (withinId != null && !_tree.contains(withinId)) {
      return ToolResult.failure('Não existe item com id "$withinId".');
    }
    return _list(_tree.filter(filter, withinId: withinId));
  }

  ToolResult _path(String id) {
    if (!_tree.contains(id)) {
      return ToolResult.failure('Não existe item com id "$id".');
    }
    return ToolResult.success(
      total: 1,
      nodeIds: [id],
      json: {'item': _describe(id)},
    );
  }

  ToolResult _list(TreeSelection selection) {
    final ids = [
      for (final position in selection.matches.take(maxItems))
        _tree.nodeAt(position).id,
    ];
    return ToolResult.success(
      total: selection.matches.length,
      nodeIds: ids,
      json: {
        'total': selection.matches.length,
        'truncated': selection.matches.length > ids.length,
        'items': ids.map(_describe).toList(),
      },
    );
  }

  Map<String, Object?> _describe(String id) {
    final position = _tree.positionOf(id)!;
    final node = _tree.nodeAt(position);
    return {
      'id': node.id,
      'name': node.name,
      'kind': node.kind.name,
      'sensor_type': ?node.sensorType?.name,
      'status': ?_statusName(node.status),
      'critical_sensors': _tree.criticalCountAt(position),
      'path': [for (final step in _tree.pathTo(id)) step.name].join(' > '),
    };
  }

  static String? _statusName(SensorStatus? status) => switch (status) {
    null => null,
    SensorStatus.alert => 'critical',
    SensorStatus.operating => 'operating',
    SensorStatus.other => 'unknown',
  };
}
