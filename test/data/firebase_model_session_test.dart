import 'dart:async';

import 'package:asset_tree_copilot/data/assistant/firebase_model_session.dart';
import 'package:asset_tree_copilot/data/assistant/gemini_assistant.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/domain/assistant/asset_tools.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('declara as ferramentas no formato do SDK', () {
    final spec = AssetTools.specs.firstWhere(
      (spec) => spec.name == AssetTools.searchAssets,
    );

    final json = toFunctionDeclaration(spec).toJson();

    expect(json['name'], 'search_assets');
    final parameters = json['parameters']! as Map<String, Object?>;
    expect(parameters['required'], ['query']);
    final properties = parameters['properties']! as Map<String, Object?>;
    expect((properties['kind']! as Map<String, Object?>)['enum'], [
      'location',
      'asset',
      'component',
    ]);
  });

  test('todas as ferramentas, inclusive a de resposta, são declaráveis', () {
    final specs = [...AssetTools.specs, GeminiAssistant.submitAnswerSpec];

    expect(
      specs.map((spec) => toFunctionDeclaration(spec).toJson()['name']).toSet(),
      hasLength(specs.length),
    );
  });

  test('traduz falhas em mensagens para o usuário', () {
    expect(
      toAssistantException(TimeoutException('x')),
      isA<AssistantUnavailable>(),
    );
    expect(
      toAssistantException(http.ClientException('x')),
      isA<AssistantUnavailable>(),
    );
    expect(
      toAssistantException(
        FirebaseException(plugin: 'app_check', message: 'detalhe interno'),
      ),
      isA<AssistantNotConfigured>().having(
        (error) => error.message,
        'message',
        isNot(contains('detalhe interno')),
      ),
    );
  });
}
