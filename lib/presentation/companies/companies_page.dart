import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/presentation/shared/loader.dart';
import 'package:asset_tree_copilot/presentation/shared/message_view.dart';
import 'package:asset_tree_copilot/presentation/tree/tree_page.dart';
import 'package:material_ui/material_ui.dart';

class CompaniesPage extends StatefulWidget {
  const CompaniesPage({
    required this.title,
    required this.repository,
    required this.assistant,
    super.key,
  });

  final String title;
  final AssetRepository repository;
  final AiAssistant assistant;

  @override
  State<CompaniesPage> createState() => _CompaniesPageState();
}

class _CompaniesPageState extends State<CompaniesPage> {
  late final Loader<List<Company>> _loader = Loader(
    widget.repository.companies,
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

  void _open(Company company) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TreePage(
        company: company,
        repository: widget.repository,
        assistant: widget.assistant,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: LoaderView(
      loader: _loader,
      builder: (context, companies) => companies.isEmpty
          ? MessageView(
              icon: Icons.factory_outlined,
              message: 'Nenhuma empresa cadastrada.',
              actionLabel: 'Atualizar',
              onAction: _loader.load,
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: companies.length,
              itemBuilder: (context, index) => ListTile(
                leading: const Icon(Icons.factory_outlined),
                title: Text(companies[index].name),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(companies[index]),
              ),
            ),
    ),
  );
}
