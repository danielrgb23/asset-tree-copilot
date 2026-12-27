import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/presentation/shared/loader.dart';
import 'package:asset_tree_copilot/presentation/shared/message_view.dart';
import 'package:asset_tree_copilot/presentation/tree/tree_workspace.dart';
import 'package:material_ui/material_ui.dart';

class TreePage extends StatefulWidget {
  const TreePage({
    required this.company,
    required this.repository,
    required this.assistant,
    super.key,
  });

  final Company company;
  final AssetRepository repository;
  final AiAssistant assistant;

  @override
  State<TreePage> createState() => _TreePageState();
}

class _TreePageState extends State<TreePage> {
  late final Loader<AssetTree> _loader = Loader(
    () => widget.repository.tree(widget.company.id),
  );

  @override
  void initState() {
    super.initState();
    _loader.load();
  }

  @override
  void dispose() {
    _loader.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.company.name)),
    body: SafeArea(
      child: LoaderView(
        loader: _loader,
        builder: (context, tree) => tree.length == 0
            ? MessageView(
                icon: Icons.account_tree_outlined,
                message: 'Esta empresa ainda não tem ativos.',
                actionLabel: 'Atualizar',
                onAction: _loader.load,
              )
            : TreeWorkspace(tree: tree, assistant: widget.assistant),
      ),
    ),
  );
}
