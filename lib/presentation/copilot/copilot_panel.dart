import 'dart:async';

import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/presentation/copilot/copilot_controller.dart';
import 'package:asset_tree_copilot/presentation/tree/asset_visuals.dart';
import 'package:material_ui/material_ui.dart';

/// Conversa com o copiloto. Tocar em um ativo citado chama [onReveal].
class CopilotPanel extends StatefulWidget {
  const CopilotPanel({
    required this.controller,
    required this.onReveal,
    super.key,
  });

  final CopilotController controller;
  final ValueChanged<String> onReveal;

  @override
  State<CopilotPanel> createState() => _CopilotPanelState();
}

class _CopilotPanelState extends State<CopilotPanel> {
  static const List<String> _suggestions = [
    'Quais motores estão críticos?',
    'Sensores de energia em alerta',
    'Sensores de vibração operando',
  ];

  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_scrollToEnd);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_scrollToEnd);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  });

  void _send(String question) {
    if (widget.controller.isBusy) return;
    _input.clear();
    unawaited(widget.controller.ask(question));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final entries = controller.entries;
      return Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  _ModeNotice(mode: controller.mode),
                  if (entries.isEmpty)
                    for (final suggestion in _suggestions)
                      OutlinedButton(
                        onPressed: () => _send(suggestion),
                        child: Text(suggestion),
                      ),
                  for (final entry in entries) _buildEntry(entry),
                  if (controller.isBusy)
                    const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Consultando a árvore',
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                      labelText: 'Pergunte sobre os ativos',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Enviar pergunta',
                  icon: const Icon(Icons.send),
                  onPressed: controller.isBusy
                      ? null
                      : () => _send(_input.text),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _buildEntry(CopilotEntry entry) => switch (entry) {
    QuestionEntry(:final text) => _QuestionBubble(text: text),
    AnswerEntry(:final reply) => _AnswerCard(
      reply: reply,
      tree: widget.controller.tree,
      onReveal: widget.onReveal,
    ),
    FailureEntry(:final message, :final canRetry) => _FailureCard(
      message: message,
      onRetry: canRetry ? widget.controller.retry : null,
    ),
  };
}

class _ModeNotice extends StatelessWidget {
  const _ModeNotice({required this.mode});

  final AssistantMode mode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        switch (mode) {
          AssistantMode.demo =>
            'Modo demonstração: respostas por regras locais, sem modelo de IA '
                'e sem rede.',
          AssistantMode.gemini =>
            'Gemini: a pergunta e os ativos consultados são enviados ao '
                'Google. Confira as respostas antes de agir.',
          AssistantMode.notConfigured =>
            'Copiloto sem configuração válida.',
        },
        style: TextStyle(color: colors.onTertiaryContainer),
      ),
    );
  }
}

class _QuestionBubble extends StatelessWidget {
  const _QuestionBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: TextStyle(color: colors.onPrimaryContainer)),
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.reply,
    required this.tree,
    required this.onReveal,
  });

  final AssistantReply reply;
  final AssetTree tree;
  final ValueChanged<String> onReveal;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Semantics(liveRegion: true, child: Text(reply.text)),
          ),
          for (final id in reply.citedIds) ?_buildCitation(context, id),
          if (reply.toolUses.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Consultas feitas: ${reply.toolUses.join('; ')}',
                style: textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget? _buildCitation(BuildContext context, String id) {
    final node = tree.nodeById(id);
    if (node == null) return null;
    final ancestors = [
      for (final step in tree.pathTo(id))
        if (step.id != id) step.name,
    ];
    return ListTile(
      leading: Icon(iconFor(node)),
      title: Text(node.name),
      subtitle: ancestors.isEmpty ? null : Text(ancestors.join(' › ')),
      trailing: node.isCritical
          ? Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.error,
              semanticLabel: 'crítico',
            )
          : null,
      onTap: () => onReveal(id),
    );
  }
}

class _FailureCard extends StatelessWidget {
  const _FailureCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
            if (onRetry != null)
              FilledButton(
                onPressed: onRetry,
                child: const Text('Tentar de novo'),
              ),
          ],
        ),
      ),
    );
  }
}
