import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/presentation/shared/loader.dart';
import 'package:material_ui/material_ui.dart';

/// Mensagem centralizada para vazio e erro, com ação opcional.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            ExcludeSemantics(
              child: Icon(
                icon,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (actionLabel case final label?)
              FilledButton(onPressed: onAction, child: Text(label)),
          ],
        ),
      ),
    );
  }
}

/// Mostra carregando, erro com tentar de novo ou o conteúdo pronto.
class LoaderView<T> extends StatelessWidget {
  const LoaderView({required this.loader, required this.builder, super.key});

  final Loader<T> loader;
  final Widget Function(BuildContext context, T value) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<LoadState<T>>(
    valueListenable: loader,
    builder: (context, state, _) => switch (state) {
      Loading<T>() => const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Carregando'),
      ),
      Loaded<T>(:final value) => builder(context, value),
      LoadFailed<T>(:final failure) => MessageView(
        icon: Icons.cloud_off_outlined,
        message: _failureMessage(failure),
        actionLabel: 'Tentar de novo',
        onAction: loader.load,
      ),
    },
  );
}

String _failureMessage(AssetDataFailure failure) => switch (failure) {
  AssetDataFailure.network =>
    'Sem conexão com o servidor de ativos. Verifique a internet.',
  AssetDataFailure.timeout => 'O servidor de ativos demorou demais.',
  AssetDataFailure.server => 'O servidor de ativos recusou o pedido.',
  AssetDataFailure.invalidData =>
    'Os dados recebidos estão em um formato inesperado.',
};
