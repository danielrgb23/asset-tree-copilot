import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';

/// Ocupa o lugar do assistente quando a configuração não permite usá-lo: o
/// app abre normalmente e o motivo aparece na primeira pergunta.
final class MisconfiguredAssistant implements AiAssistant {
  const MisconfiguredAssistant(this.reason);

  final String reason;

  @override
  AssistantMode get mode => AssistantMode.notConfigured;

  @override
  Future<AssistantReply> ask(String question, AssetTree tree) async =>
      throw AssistantNotConfigured(reason);
}
