import 'dart:async';

import 'package:asset_tree_copilot/app/app.dart';
import 'package:asset_tree_copilot/app/app_dependencies.dart';
import 'package:asset_tree_copilot/data/assets/synthetic_plant.dart';
import 'package:asset_tree_copilot/data/assistant/demo_assistant.dart';
import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/presentation/tree/asset_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fixtures.dart';

final class _FakeRepository implements AssetRepository {
  _FakeRepository(this._tree);

  final AssetTree _tree;
  AssetDataException? error;

  @override
  Future<List<Company>> companies() async => [
    const Company(id: 'c', name: 'Fábrica'),
  ];

  @override
  Future<AssetTree> tree(String companyId) async {
    if (error case final error?) throw error;
    return _tree;
  }
}

final class _FakeAssistant implements AiAssistant {
  _FakeAssistant(this._answers);

  final List<Future<AssistantReply> Function()> _answers;

  @override
  AssistantMode get mode => AssistantMode.gemini;

  @override
  Future<AssistantReply> ask(String question, AssetTree tree) =>
      _answers.removeAt(0)();
}

void main() {
  Future<_FakeRepository> openTree(
    WidgetTester tester, {
    AssetTree? tree,
    AiAssistant assistant = const DemoAssistant(),
    Size size = const Size(400, 800),
    AssetDataException? error,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakeRepository(tree ?? smallPlant())..error = error;
    await tester.pumpWidget(
      AssetTreeApp(
        dependencies: AppDependencies(
          repository: repository,
          assistant: assistant,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fábrica'));
    await tester.pumpAndSettle();
    return repository;
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(
      find.widgetWithText(TextField, 'Pergunte sobre os ativos'),
      question,
    );
    await tester.tap(find.byTooltip('Enviar pergunta'));
    await tester.pumpAndSettle();
  }

  testWidgets('abre a empresa e expande a árvore', (tester) async {
    await openTree(tester);
    expect(find.text('Motor A'), findsNothing);

    await tester.tap(find.text('Produção'));
    await tester.pumpAndSettle();

    expect(find.text('Motor A'), findsOneWidget);
    expect(find.text('Mancal'), findsNothing);
  });

  testWidgets('filtra por texto e situação e mostra estado vazio', (
    tester,
  ) async {
    await openTree(tester);

    await tester.tap(find.text('Crítico'));
    await tester.pumpAndSettle();
    expect(find.text('2 resultados'), findsOneWidget);
    expect(find.text('Mancal'), findsOneWidget);
    expect(find.text('Motor B'), findsNothing);

    await tester.enterText(find.byType(TextField), 'guindaste');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nenhum item atende'), findsOneWidget);

    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('2 resultados'), findsOneWidget);
  });

  testWidgets('falha ao carregar aparece e pode ser repetida', (tester) async {
    final repository = await openTree(
      tester,
      error: const AssetDataException(AssetDataFailure.timeout),
    );
    expect(find.textContaining('demorou demais'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Produção'), findsOneWidget);
  });

  testWidgets('empresa sem ativos mostra estado vazio', (tester) async {
    await openTree(tester, tree: AssetTree.build(const []));

    expect(find.textContaining('ainda não tem ativos'), findsOneWidget);
  });

  testWidgets('inconsistências ficam visíveis', (tester) async {
    await openTree(
      tester,
      tree: AssetTree.build([asset('m', 'Motor', parent: 'sumiu')]),
    );

    await tester.tap(find.byTooltip('Ver inconsistências nos dados'));
    await tester.pumpAndSettle();

    expect(find.textContaining('pai que não existe'), findsOneWidget);
  });

  testWidgets('copiloto cita o ativo e o toque o revela na árvore', (
    tester,
  ) async {
    await openTree(tester);
    await tester.tap(find.text('Perguntar ao copiloto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sem modelo de IA'), findsOneWidget);

    await ask(tester, 'Quais motores estão críticos?');
    await tester.tap(find.text('Mancal'));
    await tester.pumpAndSettle();

    expect(find.text('Copiloto'), findsNothing);
    expect(find.text('Produção › Motor A › Mancal'), findsOneWidget);
    final row = tester.widget<AssetRow>(
      find.ancestor(of: find.text('Mancal'), matching: find.byType(AssetRow)),
    );
    expect(row.isSelected, isTrue);
  });

  testWidgets('tela larga mostra árvore e copiloto juntos', (tester) async {
    await openTree(tester, size: const Size(1200, 800));

    await ask(tester, 'bomba reserva');
    await tester.tap(find.widgetWithText(ListTile, 'Bomba Reserva'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AssetRow, 'Bomba Reserva'), findsOneWidget);
  });

  testWidgets('10 mil itens: constrói só as linhas visíveis e rola até a '
      'revelada', (tester) async {
    await openTree(
      tester,
      tree: AssetTree.build(generateSyntheticPlant(10000)),
      size: const Size(1200, 800),
    );
    await ask(tester, 'onde fica o motor 300.7');
    await tester.tap(find.widgetWithText(ListTile, 'Motor 300.7'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AssetRow, 'Motor 300.7'), findsOneWidget);
    expect(
      find.byType(AssetRow, skipOffstage: false).evaluate().length,
      lessThan(60),
    );
  });

  testWidgets('falha do copiloto aparece e pode ser repetida', (tester) async {
    await openTree(
      tester,
      size: const Size(1200, 800),
      assistant: _FakeAssistant([
        () async => throw const AssistantUnavailable('Sem conexão.'),
        () async => const AssistantReply(text: 'Tudo certo.'),
      ]),
    );
    await ask(tester, 'oi');
    expect(find.text('Sem conexão.'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Sem conexão.'), findsNothing);
    expect(find.text('Tudo certo.'), findsOneWidget);
    expect(find.text('oi'), findsOneWidget);
  });

  testWidgets('falta de configuração aparece sem botão de repetir', (
    tester,
  ) async {
    await openTree(
      tester,
      size: const Size(1200, 800),
      assistant: _FakeAssistant([
        () async => throw const AssistantNotConfigured('Falta a chave.'),
      ]),
    );
    await ask(tester, 'oi');

    expect(find.text('Falta a chave.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsNothing);
  });

  testWidgets('sair durante uma pergunta não gera erro', (tester) async {
    final pending = Completer<AssistantReply>();
    await openTree(
      tester,
      size: const Size(1200, 800),
      assistant: _FakeAssistant([() => pending.future]),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Pergunte sobre os ativos'),
      'oi',
    );
    await tester.tap(find.byTooltip('Enviar pergunta'));
    await tester.pump();
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    pending.complete(const AssistantReply(text: 'tarde demais'));
    await tester.pumpAndSettle();

    expect(find.text('Fábrica'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('acessível com fonte dobrada no tema ${brightness.name}', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      Future<void> expectAccessible() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await openTree(tester, size: const Size(360, 720));
      await tester.tap(find.text('Produção'));
      await tester.pumpAndSettle();
      await expectAccessible();
      expect(
        find.bySemanticsLabel('Produção, local, nível 1, 1 sensor crítico'),
        findsOneWidget,
      );

      await tester.tap(find.text('Perguntar ao copiloto'));
      await tester.pumpAndSettle();
      await ask(tester, 'motores críticos');
      await expectAccessible();
      semantics.dispose();
    });
  }
}
