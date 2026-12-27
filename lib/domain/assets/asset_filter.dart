import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/text_search.dart';

/// Critérios combinados com E. O mesmo filtro atende a tela e o copiloto.
final class AssetFilter {
  const AssetFilter({this.text = '', this.sensorType, this.status, this.kind});

  static const AssetFilter none = AssetFilter();

  final String text;
  final SensorType? sensorType;
  final SensorStatus? status;
  final AssetKind? kind;

  List<String> get words => splitWords(text);

  bool get isEmpty =>
      words.isEmpty && sensorType == null && status == null && kind == null;

  /// Verdadeiro quando há critério que só um sensor pode satisfazer. Nesse
  /// caso o texto pode casar apenas com os ancestrais: "motor" + crítico deve
  /// achar o sensor em alerta que está dentro de um motor.
  bool get targetsSensors => sensorType != null || status != null;

  AssetFilter withText(String text) => AssetFilter(
    text: text,
    sensorType: sensorType,
    status: status,
    kind: kind,
  );

  AssetFilter withSensorType(SensorType? sensorType) => AssetFilter(
    text: text,
    sensorType: sensorType,
    status: status,
    kind: kind,
  );

  AssetFilter withStatus(SensorStatus? status) => AssetFilter(
    text: text,
    sensorType: sensorType,
    status: status,
    kind: kind,
  );
}
