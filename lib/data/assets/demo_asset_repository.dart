import 'dart:convert';

import 'package:asset_tree_copilot/data/assets/asset_json_parser.dart';
import 'package:asset_tree_copilot/data/assets/synthetic_plant.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:flutter/services.dart';

/// Dados fictícios embarcados no app. Funciona sem rede.
final class DemoAssetRepository implements AssetRepository {
  const DemoAssetRepository(this._bundle);

  static const String _root = 'assets/demo';

  /// Planta gerada em memória para exercitar árvores grandes.
  static const Company syntheticCompany = Company(
    id: 'synthetic',
    name: 'Planta sintética (10 mil itens)',
  );
  static const int syntheticSize = 10000;

  final AssetBundle _bundle;

  @override
  Future<List<Company>> companies() async => [
    ...AssetJsonParser.companies(await _load('companies.json')),
    syntheticCompany,
  ];

  @override
  Future<AssetTree> tree(String companyId) async {
    if (companyId == syntheticCompany.id) {
      return AssetTree.build(generateSyntheticPlant(syntheticSize));
    }
    final known = AssetJsonParser.companies(await _load('companies.json'));
    if (!known.any((company) => company.id == companyId)) {
      throw AssetDataException(
        AssetDataFailure.invalidData,
        'empresa desconhecida: $companyId',
      );
    }
    return AssetTree.build([
      ...AssetJsonParser.locations(await _load('$companyId/locations.json')),
      ...AssetJsonParser.assets(await _load('$companyId/assets.json')),
    ]);
  }

  Future<Object?> _load(String file) async =>
      jsonDecode(await _bundle.loadString('$_root/$file'));
}
