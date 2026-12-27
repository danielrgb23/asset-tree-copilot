import 'dart:math';

import 'package:asset_tree_copilot/domain/assets/asset_filter.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assets/text_search.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  List<String> matches(AssetTree tree, AssetFilter filter, {String? within}) =>
      idsOf(tree, tree.filter(filter, withinId: within).matches);

  List<String> rows(AssetTree tree, AssetFilter filter) => idsOf(
    tree,
    tree.visibleRows(isExpanded: (_) => true, selection: tree.filter(filter)),
  );

  test('normaliza acento, caixa e pontuação', () {
    expect(splitWords('Vibração do Motor-H12 (Ação)'), [
      'vibracao',
      'do',
      'motor',
      'h12',
      'acao',
    ]);
  });

  test('texto ignora acento e caixa e mantém só os ancestrais', () {
    final tree = smallPlant();

    expect(rows(tree, const AssetFilter(text: 'MANCAL')), [
      'prod',
      'motor-a',
      'a-vib',
    ]);
    expect(matches(tree, const AssetFilter(text: 'producao')), ['prod']);
  });

  test('texto casa por prefixo de palavra', () {
    final tree = smallPlant();

    expect(matches(tree, const AssetFilter(text: 'mot')), [
      'motor-a',
      'motor-b',
    ]);
    expect(matches(tree, const AssetFilter(text: 'otor')), isEmpty);
  });

  test('palavras podem se dividir entre o nó e os ancestrais', () {
    final tree = smallPlant();

    expect(matches(tree, const AssetFilter(text: 'mancal motor')), ['a-vib']);
    expect(matches(tree, const AssetFilter(text: 'mancal bomba')), isEmpty);
  });

  test('filtra por tipo de sensor e por situação', () {
    final tree = smallPlant();

    expect(matches(tree, const AssetFilter(sensorType: SensorType.energy)), [
      'a-ene',
      'p-ene',
    ]);
    expect(matches(tree, const AssetFilter(status: SensorStatus.alert)), [
      'a-vib',
      'p-ene',
    ]);
    expect(rows(tree, const AssetFilter(status: SensorStatus.alert)), [
      'prod',
      'motor-a',
      'a-vib',
      'util',
      'bomba',
      'p-ene',
    ]);
  });

  test('texto com situação acha sensores dentro do ativo procurado', () {
    final tree = smallPlant();

    expect(
      matches(
        tree,
        const AssetFilter(text: 'motor', status: SensorStatus.alert),
      ),
      ['a-vib'],
    );
  });

  test('withinId limita a busca à subárvore', () {
    final tree = smallPlant();
    const critical = AssetFilter(status: SensorStatus.alert);

    expect(matches(tree, critical, within: 'util'), ['p-ene']);
    expect(matches(tree, critical, within: 'nada'), isEmpty);
  });

  test('sem resultado não há linhas', () {
    expect(rows(smallPlant(), const AssetFilter(text: 'guindaste')), isEmpty);
  });

  test('hasIncludedChildren ignora filhos escondidos pelo filtro', () {
    final tree = smallPlant();
    final selection = tree.filter(const AssetFilter(text: 'motor'));

    expect(selection.hasIncludedChildren(tree.positionOf('prod')!), isTrue);
    expect(selection.hasIncludedChildren(tree.positionOf('motor-a')!), isFalse);
  });

  test('coincide com uma implementação ingênua em árvores aleatórias', () {
    const names = ['Motor', 'Bomba', 'Linha', 'Motor reserva', 'Válvula'];
    final random = Random(42);
    for (var round = 0; round < 200; round++) {
      final size = 1 + random.nextInt(40);
      // Pais quaisquer, inclusive inexistentes, próprios e em ciclo.
      final tree = AssetTree.build([
        for (var i = 0; i < size; i++)
          AssetNode(
            id: '$i',
            name: names[random.nextInt(names.length)],
            kind: AssetKind.component,
            parentId: random.nextInt(4) == 0
                ? null
                : '${random.nextInt(size + 2)}',
            status: SensorStatus.values[random.nextInt(3)],
          ),
      ]);
      expect(allIds(tree).toSet(), hasLength(size));

      final withStatus = random.nextBool();
      final filter = AssetFilter(
        text: random.nextBool() ? 'motor' : 'motor reserva',
        status: withStatus ? SensorStatus.alert : null,
      );
      final expected = <String>{};
      for (final id in allIds(tree)) {
        final path = tree.pathTo(id);
        final pathWords = path.expand((node) => splitWords(node.name)).toSet();
        final ownWords = splitWords(path.last.name);
        if (filter.words.every(pathWords.contains) &&
            (withStatus
                ? path.last.isCritical
                : filter.words.any(ownWords.contains))) {
          expected.addAll(path.map((node) => node.id));
        }
      }
      expect(rows(tree, filter).toSet(), expected);
    }
  });
}
