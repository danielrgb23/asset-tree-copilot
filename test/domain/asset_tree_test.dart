import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  group('montagem', () {
    test('coloca filhos sob o pai mesmo quando o pai vem depois', () {
      final tree = AssetTree.build([
        sensor('s', 'Sensor', parent: 'm'),
        asset('m', 'Motor', location: 'l'),
        location('l', 'Linha'),
      ]);

      expect(allIds(tree), ['l', 'm', 's']);
      expect([for (var i = 0; i < 3; i++) tree.depthAt(i)], [0, 1, 2]);
      expect(tree.issues, isEmpty);
    });

    test('mantém a ordem de entrada entre irmãos', () {
      final tree = AssetTree.build([
        location('l', 'Linha'),
        asset('b', 'B', location: 'l'),
        asset('a', 'A', location: 'l'),
      ]);

      expect(allIds(tree), ['l', 'b', 'a']);
    });

    test('lista vazia gera árvore vazia', () {
      final tree = AssetTree.build(const []);

      expect(tree.length, 0);
      expect(tree.visibleRows(isExpanded: (_) => true), isEmpty);
    });

    test('órfão vira raiz e é registrado', () {
      final tree = AssetTree.build([asset('m', 'Motor', parent: 'sumiu')]);

      expect(tree.depthAt(0), 0);
      expect(tree.issues.single.kind, TreeIssueKind.missingParent);
    });

    test('órfão com local válido fica no local e ainda é registrado', () {
      final tree = AssetTree.build([
        location('l', 'Linha'),
        asset('m', 'Motor', parent: 'sumiu', location: 'l'),
      ]);

      expect(tree.pathTo('m').map((node) => node.id), ['l', 'm']);
      expect(tree.issues.single.kind, TreeIssueKind.missingParent);
    });

    test('id repetido mantém a primeira ocorrência', () {
      final tree = AssetTree.build([
        asset('m', 'Primeiro'),
        asset('m', 'Segundo'),
      ]);

      expect(tree.length, 1);
      expect(tree.nodeById('m')!.name, 'Primeiro');
      expect(tree.issues.single.kind, TreeIssueKind.duplicateId);
    });

    test('nó que é pai de si mesmo vira raiz', () {
      final tree = AssetTree.build([location('l', 'Linha', parent: 'l')]);

      expect(allIds(tree), ['l']);
      expect(tree.issues.single.kind, TreeIssueKind.cycle);
    });

    test('ciclo com cauda não perde nem repete nós', () {
      final tree = AssetTree.build([
        asset('cauda', 'Cauda', parent: 'a'),
        location('a', 'A', parent: 'c'),
        location('b', 'B', parent: 'a'),
        location('c', 'C', parent: 'b'),
        location('ok', 'Fora do ciclo'),
      ]);

      expect(allIds(tree).toSet(), {'cauda', 'a', 'b', 'c', 'ok'});
      expect(tree.length, 5);
      expect(tree.issues.map((issue) => issue.kind), [TreeIssueKind.cycle]);
      expect(tree.pathTo('c').map((node) => node.id), ['a', 'b', 'c']);
    });

    test('dois ciclos independentes são cortados separadamente', () {
      final tree = AssetTree.build([
        location('a', 'A', parent: 'b'),
        location('b', 'B', parent: 'a'),
        location('c', 'C', parent: 'd'),
        location('d', 'D', parent: 'c'),
      ]);

      expect(tree.length, 4);
      expect(tree.issues, hasLength(2));
    });

    test('cadeia de 50 mil níveis não estoura a pilha', () {
      const size = 50000;
      final tree = AssetTree.build([
        for (var i = size - 1; i >= 0; i--)
          location('$i', 'Nível $i', parent: i == 0 ? null : '${i - 1}'),
      ]);

      expect(tree.length, size);
      expect(tree.depthAt(size - 1), size - 1);
      expect(tree.visibleRows(isExpanded: (_) => true), hasLength(size));
    });
  });

  test('soma sensores críticos até a raiz', () {
    final tree = smallPlant();

    int critical(String id) => tree.criticalCountAt(tree.positionOf(id)!);
    expect(critical('prod'), 1);
    expect(critical('motor-a'), 1);
    expect(critical('motor-b'), 0);
    expect(critical('a-vib'), 1);
  });

  test('pathTo vai da raiz ao nó e é vazio para id desconhecido', () {
    final tree = smallPlant();

    expect(tree.pathTo('a-vib').map((node) => node.name), [
      'Produção',
      'Motor A',
      'Mancal',
    ]);
    expect(tree.pathTo('nada'), isEmpty);
  });

  test('visibleRows pula subárvores recolhidas', () {
    final tree = smallPlant();

    final collapsed = tree.visibleRows(isExpanded: (_) => false);
    final open = tree.visibleRows(isExpanded: {'prod'}.contains);

    expect(idsOf(tree, collapsed), ['prod', 'util']);
    expect(idsOf(tree, open), ['prod', 'motor-a', 'motor-b', 'util']);
  });

  test('nós são os mesmos objetos recebidos, sem cópia nem mutação', () {
    const node = AssetNode(id: 'x', name: 'X', kind: AssetKind.asset);

    expect(AssetTree.build(const [node]).nodeAt(0), same(node));
  });
}
