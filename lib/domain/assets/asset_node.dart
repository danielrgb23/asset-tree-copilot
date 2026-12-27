/// Papel do item na hierarquia da planta.
enum AssetKind { location, asset, component }

/// Grandeza medida por um componente. [other] cobre valores que a fonte de
/// dados envie e o app ainda não conheça.
enum SensorType { energy, vibration, other }

/// Situação informada pelo sensor. [alert] é o estado crítico.
enum SensorStatus { operating, alert, other }

/// Empresa dona de uma árvore de ativos.
final class Company {
  const Company({required this.id, required this.name});

  final String id;
  final String name;
}

/// Um item da lista plana recebida da fonte de dados. Imutável: estado de tela
/// (expandido, selecionado) fica fora daqui.
final class AssetNode {
  const AssetNode({
    required this.id,
    required this.name,
    required this.kind,
    this.parentId,
    this.locationId,
    this.sensorType,
    this.status,
  });

  final String id;
  final String name;
  final AssetKind kind;

  /// Pai direto. Tem prioridade sobre [locationId].
  final String? parentId;

  /// Local onde o item está, usado quando não há [parentId] válido.
  final String? locationId;

  final SensorType? sensorType;
  final SensorStatus? status;

  bool get isCritical => status == SensorStatus.alert;

  @override
  String toString() => 'AssetNode($id, $name)';
}
