import 'package:asset_tree_copilot/data/assistant/demo_assistant.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  final tree = smallPlant();
  Future<AssistantReply> ask(String question) =>
      const DemoAssistant().ask(question, tree);

  test('responde quais motores estão críticos', () async {
    final reply = await ask('Quais motores estão críticos?');

    expect(reply.citedIds, ['a-vib']);
    expect(reply.text, contains('Motor A'));
    expect(
      reply.toolUses.single.toString(),
      'filter_assets(status: critical, query: motor)',
    );
  });

  test('entende tipo de sensor e local', () async {
    expect((await ask('sensores de energia da bomba')).citedIds, ['p-ene']);
    expect((await ask('Vibrações na produção')).citedIds, ['a-vib', 'b-vib']);
  });

  test('entende sensores operando', () async {
    expect((await ask('o que está operando?')).citedIds, ['a-ene', 'b-vib']);
  });

  test('localiza um item único com o caminho', () async {
    final reply = await ask('Onde fica a bomba reserva?');

    expect(reply.text, contains('Utilidades › Bomba Reserva'));
    expect(reply.citedIds, ['bomba']);
    expect(reply.toolUses, hasLength(2));
  });

  test('pede para escolher quando há vários itens', () async {
    final reply = await ask('onde ficam os motores');

    expect(reply.citedIds, ['motor-a', 'motor-b']);
  });

  test('busca simples por nome', () async {
    expect((await ask('liste as bombas')).citedIds, ['bomba']);
  });

  test('nada encontrado é dito com clareza e sem citação', () async {
    final search = await ask('guindaste');
    final filter = await ask('guindastes críticos');

    expect(search.text, contains('Não encontrei'));
    expect(filter.text, contains('Não encontrei'));
    expect([...search.citedIds, ...filter.citedIds], isEmpty);
  });

  test('recusa pedido de alteração', () async {
    final reply = await ask('desligue o motor A');

    expect(reply.text, DemoAssistant.readOnlyText);
    expect(reply.toolUses, isEmpty);
  });

  test('pergunta sem assunto devolve ajuda', () async {
    expect((await ask('???')).text, DemoAssistant.helpText);
  });
}
