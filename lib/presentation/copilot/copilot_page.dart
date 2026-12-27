import 'package:asset_tree_copilot/presentation/copilot/copilot_controller.dart';
import 'package:asset_tree_copilot/presentation/copilot/copilot_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Copiloto em tela cheia. Fecha devolvendo o id do ativo a revelar.
class CopilotPage extends StatelessWidget {
  const CopilotPage({required this.controller, super.key});

  final CopilotController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Copiloto')),
    body: SafeArea(
      child: CopilotPanel(
        controller: controller,
        onReveal: (id) => Navigator.of(context).pop(id),
      ),
    ),
  );
}
