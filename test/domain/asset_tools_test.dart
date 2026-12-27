import 'package:asset_tree_copilot/data/assets/synthetic_plant.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/asset_tools.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  final tools = AssetTools(smallPlant());

  test('search_assets busca por nome e tipo', () {
    final all = tools.call('search_assets', {'query': 'motor'});
    final locations = tools.call('search_assets', {
      'query': 'motor',
      'kind': 'location',
    });

    expect(all.nodeIds, ['motor-a', 'motor-b']);
    expect(locations.total, 0);
  });

  test('filter_assets combina situação, sensor, texto e subárvore', () {
    expect(
      tools.call('filter_assets', {
        'status': 'critical',
        'query': 'motor',
      }).nodeIds,
      ['a-vib'],
    );
    expect(
      tools.call('filter_assets', {
        'sensor_type': 'energy',
        'within_id': 'prod',
      }).nodeIds,
      ['a-ene'],
    );
  });

  test('asset_path descreve o item com o caminho completo', () {
    final result = tools.call('asset_path', {'id': 'a-vib'});

    expect(result.json['item'], {
      'id': 'a-vib',
      'name': 'Mancal',
      'kind': 'component',
      'sensor_type': 'vibration',
      'status': 'critical',
      'critical_sensors': 1,
      'path': 'Produção > Motor A > Mancal',
    });
  });

  test('uso inválido volta como erro explicado, sem exceção', () {
    final calls = <(String, Map<String, Object?>)>[
      ('delete_asset', {'id': 'motor-a'}),
      ('search_assets', {}),
      ('search_assets', {'query': 42}),
      ('search_assets', {'query': '?!'}),
      ('search_assets', {'query': 'motor', 'kind': 'robô'}),
      ('filter_assets', {'query': 'motor'}),
      ('filter_assets', {'status': 'quebrado'}),
      ('filter_assets', {'status': 'critical', 'within_id': 'nada'}),
      ('asset_path', {'id': 'nada'}),
    ];

    for (final (name, arguments) in calls) {
      final result = tools.call(name, arguments);
      expect(result.error, isNotNull, reason: '$name $arguments');
      expect(result.nodeIds, isEmpty);
      expect(result.json.keys, ['error']);
    }
  });

  test('lista longa é cortada, mas informa o total', () {
    final large = AssetTools(AssetTree.build(generateSyntheticPlant(10000)));

    final result = large.call('search_assets', {'query': 'motor'});

    expect(result.nodeIds, hasLength(AssetTools.maxItems));
    expect(result.total, greaterThan(3000));
    expect(result.json['truncated'], isTrue);
  });
}
