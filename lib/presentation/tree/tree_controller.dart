import 'package:asset_tree_copilot/domain/assets/asset_filter.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:flutter/foundation.dart';

/// Estado de tela da árvore: filtro, nós abertos e nó selecionado.
final class TreeController extends ChangeNotifier {
  TreeController(this.tree) {
    _rows = _computeRows();
  }

  final AssetTree tree;

  final Set<String> _expanded = {};

  /// Com filtro ativo tudo abre sozinho; aqui fica o que o usuário fechou.
  final Set<String> _collapsedInFilter = {};

  AssetFilter _filter = AssetFilter.none;
  TreeSelection? _selection;
  String? _selectedId;
  late List<int> _rows;

  AssetFilter get filter => _filter;

  String? get selectedId => _selectedId;

  /// Posições visíveis, na ordem da tela.
  List<int> get rows => _rows;

  /// Quantos itens satisfazem o filtro, ou `null` sem filtro.
  int? get matchCount => _selection?.matches.length;

  bool isExpanded(String id) => _selection == null
      ? _expanded.contains(id)
      : !_collapsedInFilter.contains(id);

  bool hasVisibleChildren(int position) =>
      _selection?.hasIncludedChildren(position) ?? tree.hasChildrenAt(position);

  void setFilter(AssetFilter filter) {
    _filter = filter;
    _selection = filter.isEmpty ? null : tree.filter(filter);
    _collapsedInFilter.clear();
    _update();
  }

  /// Seleciona o nó e, se ele tiver filhos, abre ou fecha.
  void activate(int position) {
    final id = tree.nodeAt(position).id;
    _selectedId = id;
    if (hasVisibleChildren(position)) {
      final toggled = _selection == null ? _expanded : _collapsedInFilter;
      if (!toggled.remove(id)) toggled.add(id);
    }
    _update();
  }

  void collapseAll() {
    _expanded.clear();
    if (_selection != null) {
      _collapsedInFilter.addAll([
        for (var i = 0; i < tree.length; i++)
          if (hasVisibleChildren(i)) tree.nodeAt(i).id,
      ]);
    }
    _update();
  }

  /// Limpa o filtro, abre os ancestrais e seleciona o nó. Devolve o índice da
  /// linha, ou `null` se o id não existe nesta árvore.
  int? reveal(String id) {
    final position = tree.positionOf(id);
    if (position == null) return null;
    _filter = AssetFilter.none;
    _selection = null;
    _collapsedInFilter.clear();
    for (final node in tree.pathTo(id)) {
      if (node.id != id) _expanded.add(node.id);
    }
    _selectedId = id;
    _update();
    return _rows.indexOf(position);
  }

  List<int> _computeRows() =>
      tree.visibleRows(isExpanded: isExpanded, selection: _selection);

  void _update() {
    _rows = _computeRows();
    notifyListeners();
  }
}
