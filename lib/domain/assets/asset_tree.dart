import 'dart:math' as math;
import 'dart:typed_data';

import 'package:asset_tree_copilot/domain/assets/asset_filter.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/text_search.dart';

enum TreeIssueKind { duplicateId, missingParent, cycle }

/// Inconsistência encontrada na lista plana. O item nunca some da árvore por
/// causa dela, exceto o repetido em [TreeIssueKind.duplicateId].
final class TreeIssue {
  const TreeIssue(this.kind, this.node);

  final TreeIssueKind kind;
  final AssetNode node;
}

/// Árvore imutável guardada em pré-ordem.
///
/// Cada nó ocupa uma posição e seus descendentes ocupam as posições seguintes,
/// até o fim da subárvore. Isso deixa montagem, filtro e cálculo das linhas
/// visíveis lineares e sem recursão, então profundidade não estoura a pilha.
final class AssetTree {
  AssetTree._(
    this._nodes,
    this._parents,
    this._depths,
    this._ends,
    this._criticalCounts,
    this._positions,
    this.issues,
  );

  /// Monta a árvore em tempo linear no número de itens.
  ///
  /// * id repetido: fica a primeira ocorrência;
  /// * pai inexistente: usa o local informado ou, sem ele, vira raiz;
  /// * ciclo: um dos nós do ciclo vira raiz e os demais ficam abaixo dele.
  ///
  /// Os três casos são registrados em [issues].
  factory AssetTree.build(Iterable<AssetNode> source) {
    final issues = <TreeIssue>[];
    final input = <AssetNode>[];
    final inputIndex = <String, int>{};
    for (final node in source) {
      if (inputIndex.containsKey(node.id)) {
        issues.add(TreeIssue(TreeIssueKind.duplicateId, node));
        continue;
      }
      inputIndex[node.id] = input.length;
      input.add(node);
    }

    final count = input.length;
    final parentOf = Int32List(count);
    final childrenOf = List.generate(count, (_) => <int>[]);
    for (var i = 0; i < count; i++) {
      final node = input[i];
      final preferred = node.parentId ?? node.locationId;
      final parent = inputIndex[preferred] ?? inputIndex[node.locationId] ?? -1;
      if (preferred != null && !inputIndex.containsKey(preferred)) {
        issues.add(TreeIssue(TreeIssueKind.missingParent, node));
      }
      parentOf[i] = parent;
      if (parent != -1) childrenOf[parent].add(i);
    }

    final order = <int>[];
    final positionOf = Int32List(count)..fillRange(0, count, -1);
    void appendSubtree(int root) {
      final stack = <int>[root];
      while (stack.isNotEmpty) {
        final i = stack.removeLast();
        // Só acontece na aresta que fechava um ciclo já cortado.
        if (positionOf[i] != -1) continue;
        positionOf[i] = order.length;
        order.add(i);
        stack.addAll(childrenOf[i].reversed);
      }
    }

    for (var i = 0; i < count; i++) {
      if (parentOf[i] == -1) appendSubtree(i);
    }

    // O que sobrou pertence a um ciclo ou pende de um. Subir pelos pais até
    // repetir um nó acha o ciclo; cortá-lo ali alcança todo o caminho andado,
    // por isso cada nó é percorrido uma vez só.
    final walkedBy = Int32List(count)..fillRange(0, count, -1);
    for (var i = 0; i < count; i++) {
      if (positionOf[i] != -1) continue;
      var cursor = i;
      while (walkedBy[cursor] != i) {
        walkedBy[cursor] = i;
        cursor = parentOf[cursor];
      }
      parentOf[cursor] = -1;
      issues.add(TreeIssue(TreeIssueKind.cycle, input[cursor]));
      appendSubtree(cursor);
    }

    final nodes = [for (final i in order) input[i]];
    final parents = Int32List(count);
    final depths = Int32List(count);
    for (var position = 0; position < count; position++) {
      final parent = parentOf[order[position]];
      parents[position] = parent == -1 ? -1 : positionOf[parent];
      depths[position] = parent == -1 ? 0 : depths[parents[position]] + 1;
    }
    final ends = Int32List(count);
    final criticalCounts = Int32List(count);
    for (var position = count - 1; position >= 0; position--) {
      ends[position] = math.max(ends[position], position + 1);
      if (nodes[position].isCritical) criticalCounts[position]++;
      final parent = parents[position];
      if (parent == -1) continue;
      ends[parent] = math.max(ends[parent], ends[position]);
      criticalCounts[parent] += criticalCounts[position];
    }

    return AssetTree._(
      List.unmodifiable(nodes),
      parents,
      depths,
      ends,
      criticalCounts,
      {for (var i = 0; i < count; i++) nodes[i].id: i},
      List.unmodifiable(issues),
    );
  }

  /// Palavras acima deste limite são ignoradas na busca: o casamento usa uma
  /// máscara de bits, que na web só é segura até 32 bits.
  static const int maxSearchWords = 30;

  final List<AssetNode> _nodes;
  final Int32List _parents;
  final Int32List _depths;
  final Int32List _ends;
  final Int32List _criticalCounts;
  final Map<String, int> _positions;

  final List<TreeIssue> issues;

  late final List<List<String>> _words = [
    for (final node in _nodes) splitWords(node.name),
  ];

  int get length => _nodes.length;

  bool contains(String id) => _positions.containsKey(id);

  /// Posição do nó em pré-ordem, ou `null` se o id não existe.
  int? positionOf(String id) => _positions[id];

  AssetNode nodeAt(int position) => _nodes[position];

  AssetNode? nodeById(String id) {
    final position = _positions[id];
    return position == null ? null : _nodes[position];
  }

  int depthAt(int position) => _depths[position];

  bool hasChildrenAt(int position) => _ends[position] > position + 1;

  /// Sensores em alerta na subárvore, incluindo o próprio nó.
  int criticalCountAt(int position) => _criticalCounts[position];

  /// Caminho da raiz até o nó, inclusive. Vazio se o id não existe.
  List<AssetNode> pathTo(String id) {
    final path = <AssetNode>[];
    var position = _positions[id] ?? -1;
    while (position != -1) {
      path.add(_nodes[position]);
      position = _parents[position];
    }
    return path.reversed.toList();
  }

  /// Aplica [filter] em uma passada para casar e outra para trazer os
  /// ancestrais. Com [withinId], só procura dentro daquela subárvore.
  ///
  /// Cada palavra do texto precisa ser prefixo de alguma palavra do nome do
  /// nó ou de um ancestral. Sem critério de sensor, ao menos uma precisa
  /// estar no próprio nó; do contrário buscar "linha" traria tudo que há nela.
  TreeSelection filter(AssetFilter filter, {String? withinId}) {
    final flags = Uint8List(length);
    final matches = <int>[];
    final words = filter.words.take(maxSearchWords).toList();
    final allWords = (1 << words.length) - 1;
    final masks = Int32List(length);

    var start = 0;
    var end = length;
    if (withinId != null) {
      final root = _positions[withinId];
      start = root ?? 0;
      end = root == null ? 0 : _ends[root];
    }

    // As máscaras partem da raiz mesmo com withinId: o nome dos ancestrais
    // continua valendo como contexto.
    for (var position = 0; position < end; position++) {
      final own = _ownMask(position, words);
      final parent = _parents[position];
      masks[position] = parent == -1 ? own : own | masks[parent];
      if (position < start) continue;

      final node = _nodes[position];
      final textMatches =
          masks[position] == allWords &&
          (words.isEmpty || own != 0 || filter.targetsSensors);
      if (textMatches &&
          (filter.sensorType == null || filter.sensorType == node.sensorType) &&
          (filter.status == null || filter.status == node.status) &&
          (filter.kind == null || filter.kind == node.kind)) {
        matches.add(position);
        flags[position] = TreeSelection._included;
      }
    }

    for (var position = end - 1; position >= 0; position--) {
      final parent = _parents[position];
      if (flags[position] != 0 && parent != -1) {
        flags[parent] |=
            TreeSelection._included | TreeSelection._hasIncludedChildren;
      }
    }
    return TreeSelection._(List.unmodifiable(matches), flags);
  }

  int _ownMask(int position, List<String> words) {
    if (words.isEmpty) return 0;
    var mask = 0;
    final nameWords = _words[position];
    for (var i = 0; i < words.length; i++) {
      if (nameWords.any((nameWord) => nameWord.startsWith(words[i]))) {
        mask |= 1 << i;
      }
    }
    return mask;
  }

  /// Posições a exibir, na ordem da tela. Subárvores recolhidas ou fora de
  /// [selection] são puladas inteiras.
  List<int> visibleRows({
    required bool Function(String id) isExpanded,
    TreeSelection? selection,
  }) {
    final rows = <int>[];
    var position = 0;
    while (position < length) {
      if (selection != null && !selection.includes(position)) {
        position = _ends[position];
        continue;
      }
      rows.add(position);
      position = isExpanded(_nodes[position].id)
          ? position + 1
          : _ends[position];
    }
    return rows;
  }
}

/// Resultado de um filtro: os nós que casaram e os ancestrais que os mantêm
/// em contexto.
final class TreeSelection {
  const TreeSelection._(this.matches, this._flags);

  static const int _included = 1;
  static const int _hasIncludedChildren = 2;

  /// Posições que satisfazem o filtro, em pré-ordem, sem os ancestrais.
  final List<int> matches;
  final Uint8List _flags;

  bool get isEmpty => matches.isEmpty;

  bool includes(int position) => _flags[position] & _included != 0;

  bool hasIncludedChildren(int position) =>
      _flags[position] & _hasIncludedChildren != 0;
}
