import 'package:asset_tree_copilot/app/app_config.dart';
import 'package:asset_tree_copilot/app/app_dependencies.dart';
import 'package:asset_tree_copilot/data/assets/demo_asset_repository.dart';
import 'package:asset_tree_copilot/data/assets/remote_asset_repository.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

void main() {
  test('sem configuração usa demonstração em tudo', () {
    final dependencies = AppDependencies.fromConfig(const AppConfig());

    expect(dependencies.repository, isA<DemoAssetRepository>());
    expect(dependencies.assistant.mode, AssistantMode.demo);
  });

  test('ASSETS_API_URL ativa o repositório remoto', () {
    final repository = AppDependencies.createRepository(
      const AppConfig(assetsApiUrl: 'https://api.example.com'),
    );

    expect(repository, isA<RemoteAssetRepository>());
  });

  test('gemini sem Firebase explica o que falta e não quebra', () {
    final assistant = AppDependencies.createAssistant(
      const AppConfig(aiProvider: 'gemini', firebaseApiKey: 'x'),
    );

    expect(assistant.mode, AssistantMode.notConfigured);
    expect(
      assistant.ask('oi', smallPlant()),
      throwsA(
        isA<AssistantNotConfigured>().having(
          (error) => error.message,
          'message',
          allOf(
            contains('FIREBASE_PROJECT_ID'),
            isNot(contains('FIREBASE_API_KEY')),
          ),
        ),
      ),
    );
  });

  test('gemini com Firebase completo só inicia na primeira pergunta', () {
    final assistant = AppDependencies.createAssistant(
      const AppConfig(
        aiProvider: 'gemini',
        firebaseApiKey: 'x',
        firebaseAppId: 'x',
        firebaseProjectId: 'x',
        firebaseMessagingSenderId: 'x',
      ),
    );

    expect(assistant.mode, AssistantMode.gemini);
  });

  test('provedor desconhecido é apontado', () {
    final assistant = AppDependencies.createAssistant(
      const AppConfig(aiProvider: 'outro'),
    );

    expect(
      assistant.ask('oi', smallPlant()),
      throwsA(isA<AssistantNotConfigured>()),
    );
  });
}
