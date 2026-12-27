/// Fronteira entre o laço de ferramentas e o SDK do modelo. Mantém o laço
/// testável sem Firebase e sem rede.
abstract interface class ModelSession {
  Future<ModelTurn> sendQuestion(String question);

  Future<ModelTurn> sendToolResponses(List<ModelToolResponse> responses);
}

/// Abre uma conversa nova. Pode falhar por falta de configuração.
typedef ModelSessionFactory = Future<ModelSession> Function();

final class ModelTurn {
  const ModelTurn({this.text, this.calls = const []});

  final String? text;
  final List<ModelToolCall> calls;
}

final class ModelToolCall {
  const ModelToolCall(this.name, this.arguments, {this.id});

  final String name;
  final Map<String, Object?> arguments;

  /// Devolvido na resposta para o modelo casar chamada e resultado.
  final String? id;
}

final class ModelToolResponse {
  const ModelToolResponse(this.call, this.body);

  final ModelToolCall call;
  final Map<String, Object?> body;
}
