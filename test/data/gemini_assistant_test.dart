import 'package:asset_tree_copilot/data/assistant/gemini_assistant.dart';
import 'package:asset_tree_copilot/data/assistant/model_session.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

/// Modelo de mentira: devolve os turnos combinados, na ordem.
final class _ScriptedSession implements ModelSession {
  _ScriptedSession(this._turns);

  final List<ModelTurn> _turns;
  final List<List<ModelToolResponse>> responses = [];

  ModelTurn _next() => _turns.length == 1 ? _turns.single : _turns.removeAt(0);

  @override
  Future<ModelTurn> sendQuestion(String question) async => _next();

  @override
  Future<ModelTurn> sendToolResponses(
    List<ModelToolResponse> responses,
  ) async {
    this.responses.add(responses);
    return _next();
  }
}

ModelTurn _call(String name, Map<String, Object?> arguments, {String? id}) =>
    ModelTurn(calls: [ModelToolCall(name, arguments, id: id)]);

ModelTurn _answer(Object? text, [Object? ids]) =>
    _call('submit_answer', {'text': text, 'asset_ids': ids});

void main() {
  final tree = smallPlant();
  final findCritical = _call('filter_assets', {
    'status': 'critical',
    'query': 'motor',
  }, id: 'call-1');

  Future<AssistantReply> run(_ScriptedSession session) =>
      GeminiAssistant(() async => session).ask('pergunta', tree);

  test('executa as ferramentas e devolve resposta com citações', () async {
    final session = _ScriptedSession([
      findCritical,
      _answer(' O Motor A está crítico. ', 'a-vib'),
    ]);

    final reply = await run(session);

    expect(reply.text, 'O Motor A está crítico.');
    expect(reply.citedIds, ['a-vib']);
    expect(reply.toolUses.single.name, 'filter_assets');
    final response = session.responses.single.single;
    expect(response.call.id, 'call-1');
    expect(response.body['total'], 1);
  });

  test('descarta id que nenhuma ferramenta devolveu', () async {
    // "bomba" existe na árvore, mas não apareceu nesta consulta.
    final reply = await run(
      _ScriptedSession([findCritical, _answer('Veja.', 'a-vib, bomba, x')]),
    );

    expect(reply.citedIds, ['a-vib']);
  });

  test('rejeita resposta em que todas as citações são inventadas', () {
    expect(
      run(_ScriptedSession([findCritical, _answer('Veja.', 'x, y')])),
      throwsA(isA<AssistantInvalidResponse>()),
    );
  });

  test('rejeita resposta malformada', () async {
    final malformed = [
      _answer(null),
      _answer('  '),
      _answer(42),
      _answer('ok', ['a-vib']),
      const ModelTurn(text: 'texto solto'),
      const ModelTurn(),
    ];

    for (final turn in malformed) {
      await expectLater(
        run(_ScriptedSession([turn])),
        throwsA(isA<AssistantInvalidResponse>()),
      );
    }
  });

  test('erro de ferramenta volta ao modelo, que pode corrigir', () async {
    final session = _ScriptedSession([
      _call('filter_assets', {'status': 'quebrado'}),
      _call('apagar_tudo', {}),
      findCritical,
      _answer('Corrigido.', 'a-vib'),
    ]);

    final reply = await run(session);

    expect(session.responses[0].single.body, contains('error'));
    expect(session.responses[1].single.body, contains('error'));
    expect(reply.toolUses, hasLength(1));
  });

  test('interrompe modelo que nunca conclui', () async {
    final session = _ScriptedSession([findCritical]);

    await expectLater(
      run(session),
      throwsA(isA<AssistantInvalidResponse>()),
    );
    expect(session.responses, hasLength(GeminiAssistant.maxRounds - 1));
  });

  test('propaga falha de rede e de configuração', () {
    Future<AssistantReply> failing(AssistantException error) =>
        GeminiAssistant(() async => throw error).ask('pergunta', tree);

    expect(
      failing(const AssistantUnavailable('sem rede')),
      throwsA(isA<AssistantUnavailable>()),
    );
    expect(
      failing(const AssistantNotConfigured('sem chave')),
      throwsA(isA<AssistantNotConfigured>()),
    );
  });
}
