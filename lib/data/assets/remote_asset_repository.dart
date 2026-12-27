import 'dart:async';
import 'dart:convert';

import 'package:asset_tree_copilot/data/assets/asset_json_parser.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:http/http.dart' as http;

/// Lê a API REST do desafio: `/companies`, `/companies/{id}/locations` e
/// `/companies/{id}/assets`.
final class RemoteAssetRepository implements AssetRepository {
  const RemoteAssetRepository({
    required this._client,
    required this._baseUrl,
    this._timeout = const Duration(seconds: 15),
  });

  final http.Client _client;
  final Uri _baseUrl;
  final Duration _timeout;

  @override
  Future<List<Company>> companies() async =>
      AssetJsonParser.companies(await _get(['companies']));

  @override
  Future<AssetTree> tree(String companyId) async {
    final responses = await Future.wait([
      _get(['companies', companyId, 'locations']),
      _get(['companies', companyId, 'assets']),
    ]);
    return AssetTree.build([
      ...AssetJsonParser.locations(responses[0]),
      ...AssetJsonParser.assets(responses[1]),
    ]);
  }

  Future<Object?> _get(List<String> path) async {
    final url = _baseUrl.replace(
      pathSegments: [
        ..._baseUrl.pathSegments.where((segment) => segment.isNotEmpty),
        ...path,
      ],
    );
    try {
      final response = await _client.get(url).timeout(_timeout);
      if (response.statusCode != 200) {
        throw AssetDataException(
          AssetDataFailure.server,
          'HTTP ${response.statusCode} em $url',
        );
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      throw AssetDataException(AssetDataFailure.timeout, '$url');
    } on http.ClientException catch (error) {
      throw AssetDataException(AssetDataFailure.network, '$error');
    } on FormatException catch (error) {
      throw AssetDataException(AssetDataFailure.invalidData, '$error');
    }
  }
}
