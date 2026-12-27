import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';

/// Copiloto de manutenção: responde perguntas sobre uma árvore de ativos.
///
/// É somente leitura. Toda implementação consulta a árvore pelas mesmas
/// ferramentas (`AssetTools`) e só cita ativos que elas devolveram.
abstract interface class AiAssistant {
  AssistantMode get mode;

  /// Responde [question] ou lança [AssistantException].
  Future<AssistantReply> ask(String question, AssetTree tree);
}

enum AssistantMode {
  /// Regras locais, sem modelo e sem rede.
  demo,

  /// Modelo Gemini pelo Firebase AI Logic.
  gemini,

  /// A configuração pedida é inválida ou está incompleta.
  notConfigured,
}

final class AssistantReply {
  const AssistantReply({
    required this.text,
    this.citedIds = const [],
    this.toolUses = const [],
  });

  final String text;

  /// Ids de ativos existentes na árvore, na ordem em que devem aparecer.
  final List<String> citedIds;

  /// Consultas feitas para chegar à resposta, exibidas ao usuário.
  final List<ToolUse> toolUses;
}

final class ToolUse {
  const ToolUse(this.name, this.arguments);

  final String name;
  final Map<String, Object?> arguments;

  @override
  String toString() {
    final values = arguments.entries.map((e) => '${e.key}: ${e.value}');
    return '$name(${values.join(', ')})';
  }
}

sealed class AssistantException implements Exception {
  const AssistantException(this.message);

  /// Texto pronto para o usuário.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Falta configuração. Tentar de novo não resolve.
final class AssistantNotConfigured extends AssistantException {
  const AssistantNotConfigured(super.message);
}

/// Rede, tempo esgotado, cota ou recusa do serviço.
final class AssistantUnavailable extends AssistantException {
  const AssistantUnavailable(super.message);
}

/// O modelo respondeu algo que não passou na validação.
final class AssistantInvalidResponse extends AssistantException {
  const AssistantInvalidResponse(super.message);
}
