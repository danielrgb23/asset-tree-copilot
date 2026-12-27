import 'dart:async';
import 'dart:math' as math;

import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/presentation/copilot/copilot_controller.dart';
import 'package:asset_tree_copilot/presentation/copilot/copilot_page.dart';
import 'package:asset_tree_copilot/presentation/copilot/copilot_panel.dart';
import 'package:asset_tree_copilot/presentation/shared/message_view.dart';
import 'package:asset_tree_copilot/presentation/tree/asset_row.dart';
import 'package:asset_tree_copilot/presentation/tree/tree_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Árvore com busca, filtros e copiloto. Em telas largas o copiloto fica ao
/// lado; em telas estreitas abre em outra página.
class TreeWorkspace extends StatefulWidget {
  const TreeWorkspace({required this.tree, required this.assistant, super.key});

  static const double wideBreakpoint = 900;

  final AssetTree tree;
  final AiAssistant assistant;

  @override
  State<TreeWorkspace> createState() => _TreeWorkspaceState();
}

class _TreeWorkspaceState extends State<TreeWorkspace> {
  late final TreeController _controller = TreeController(widget.tree);
  late final CopilotController _copilot = CopilotController(
    assistant: widget.assistant,
    tree: widget.tree,
  );
  final TextEditingController _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final GlobalKey _headerKey = GlobalKey();

  @override
  void dispose() {
    _controller.dispose();
    _copilot.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reveal(String id) {
    final row = _controller.reveal(id);
    if (row == null) return;
    _search.clear();
    // As linhas novas só têm posição depois do próximo layout.
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(row));
  }

  void _scrollTo(int row) {
    if (!mounted || !_scroll.hasClients) return;
    final extent = AssetRow.extentFor(MediaQuery.textScalerOf(context));
    final header = _headerKey.currentContext?.size?.height ?? 0;
    final position = _scroll.position;
    final target = (header + row * extent - position.viewportDimension / 3)
        .clamp(0, math.max(0, position.maxScrollExtent))
        .toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(target);
    } else {
      unawaited(
        position.animateTo(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  Future<void> _openCopilot() async {
    final id = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        builder: (_) => CopilotPage(controller: _copilot),
      ),
    );
    if (id != null && mounted) _reveal(id);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isWide = constraints.maxWidth >= TreeWorkspace.wideBreakpoint;
      final tree = Column(
        children: [
          Expanded(child: _buildTree()),
          _buildSelectionPath(),
          if (!isWide)
            Padding(
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _openCopilot,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Perguntar ao copiloto'),
                ),
              ),
            ),
        ],
      );
      if (!isWide) return tree;
      return Row(
        children: [
          Expanded(child: tree),
          const VerticalDivider(width: 1),
          SizedBox(
            width: 380,
            child: CopilotPanel(controller: _copilot, onReveal: _reveal),
          ),
        ],
      );
    },
  );

  Widget _buildTree() => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final rows = _controller.rows;
      return CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(
            child: KeyedSubtree(
              key: _headerKey,
              child: _TreeHeader(controller: _controller, search: _search),
            ),
          ),
          if (rows.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: MessageView(
                icon: Icons.search_off,
                message: 'Nenhum item atende à busca e aos filtros.',
              ),
            )
          else
            SliverFixedExtentList.builder(
              itemExtent: AssetRow.extentFor(MediaQuery.textScalerOf(context)),
              itemCount: rows.length,
              itemBuilder: (context, index) => _buildRow(rows[index]),
            ),
        ],
      );
    },
  );

  Widget _buildRow(int position) {
    final node = widget.tree.nodeAt(position);
    return AssetRow(
      key: ValueKey(node.id),
      node: node,
      depth: widget.tree.depthAt(position),
      criticalCount: widget.tree.criticalCountAt(position),
      hasChildren: _controller.hasVisibleChildren(position),
      isExpanded: _controller.isExpanded(node.id),
      isSelected: _controller.selectedId == node.id,
      onTap: () => _controller.activate(position),
    );
  }

  Widget _buildSelectionPath() => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final id = _controller.selectedId;
      if (id == null) return const SizedBox.shrink();
      final names = [for (final node in widget.tree.pathTo(id)) node.name];
      return Container(
        width: double.infinity,
        color: Theme.of(context).colorScheme.surfaceContainer,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          names.join(' › '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    },
  );
}

class _TreeHeader extends StatelessWidget {
  const _TreeHeader({required this.controller, required this.search});

  final TreeController controller;
  final TextEditingController search;

  void _toggleSensor(SensorType type, bool selected) => controller.setFilter(
    controller.filter.withSensorType(selected ? type : null),
  );

  @override
  Widget build(BuildContext context) {
    final filter = controller.filter;
    final issues = controller.tree.issues;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          TextField(
            controller: search,
            textInputAction: TextInputAction.search,
            onChanged: (text) =>
                controller.setFilter(controller.filter.withText(text)),
            decoration: InputDecoration(
              labelText: 'Buscar local, ativo ou componente',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: filter.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        search.clear();
                        controller.setFilter(controller.filter.withText(''));
                      },
                    ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                showCheckmark: false,
                avatar: const Icon(Icons.error_outline),
                label: const Text('Crítico'),
                selected: filter.status == SensorStatus.alert,
                onSelected: (selected) => controller.setFilter(
                  filter.withStatus(selected ? SensorStatus.alert : null),
                ),
              ),
              FilterChip(
                showCheckmark: false,
                avatar: const Icon(Icons.bolt),
                label: const Text('Energia'),
                selected: filter.sensorType == SensorType.energy,
                onSelected: (selected) =>
                    _toggleSensor(SensorType.energy, selected),
              ),
              FilterChip(
                showCheckmark: false,
                avatar: const Icon(Icons.vibration),
                label: const Text('Vibração'),
                selected: filter.sensorType == SensorType.vibration,
                onSelected: (selected) =>
                    _toggleSensor(SensorType.vibration, selected),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(switch (controller.matchCount) {
                  null => '${controller.tree.length} itens',
                  1 => '1 resultado',
                  final count => '$count resultados',
                }),
              ),
              if (issues.isNotEmpty)
                IconButton(
                  tooltip: 'Ver inconsistências nos dados',
                  icon: const Icon(Icons.report_problem_outlined),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => _IssuesDialog(issues: issues),
                  ),
                ),
              IconButton(
                tooltip: 'Recolher tudo',
                icon: const Icon(Icons.unfold_less),
                onPressed: controller.collapseAll,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IssuesDialog extends StatelessWidget {
  const _IssuesDialog({required this.issues});

  /// Uma fonte muito quebrada não deve gerar um diálogo sem fim.
  static const int _maxShown = 20;

  final List<TreeIssue> issues;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Inconsistências nos dados'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          for (final issue in issues.take(_maxShown)) Text(_describe(issue)),
          if (issues.length > _maxShown)
            Text('E mais ${issues.length - _maxShown}.'),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Fechar'),
      ),
    ],
  );

  static String _describe(TreeIssue issue) => switch (issue.kind) {
    TreeIssueKind.duplicateId =>
      '"${issue.node.name}" repete um id já usado e foi ignorado.',
    TreeIssueKind.missingParent =>
      '"${issue.node.name}" aponta para um pai que não existe.',
    TreeIssueKind.cycle =>
      '"${issue.node.name}" fazia parte de um ciclo e virou raiz.',
  };
}
