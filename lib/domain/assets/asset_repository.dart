import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';

/// Fonte de empresas e árvores. Falhas saem como [AssetDataException]; lista
/// vazia significa que a fonte respondeu e não há dados.
abstract interface class AssetRepository {
  Future<List<Company>> companies();

  Future<AssetTree> tree(String companyId);
}

enum AssetDataFailure { network, timeout, server, invalidData }

final class AssetDataException implements Exception {
  const AssetDataException(this.failure, [this.detail = '']);

  final AssetDataFailure failure;

  /// Detalhe técnico para log e teste; a tela usa um texto próprio por
  /// [failure].
  final String detail;

  @override
  String toString() => 'AssetDataException(${failure.name}): $detail';
}
