import 'dart:async';

import 'package:asset_tree_copilot/data/assistant/gemini_assistant.dart';
import 'package:asset_tree_copilot/data/assistant/model_session.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/domain/assistant/asset_tools.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Único arquivo que conhece o Firebase. Abre sessões do Gemini Developer API
/// pelo Firebase AI Logic e traduz erros do SDK para o domínio.
final class FirebaseModelSessions {
  FirebaseModelSessions({required this._options, required this._modelName});

  static const Duration _timeout = Duration(seconds: 30);

  final FirebaseOptions _options;
  final String _modelName;
  Future<void>? _initialization;

  Future<ModelSession> open() async {
    await _ensureInitialized();
    final specs = [...AssetTools.specs, GeminiAssistant.submitAnswerSpec];
    final model = FirebaseAI.googleAI().generativeModel(
      model: _modelName,
      systemInstruction: Content.system(GeminiAssistant.systemPrompt),
      tools: [
        Tool.functionDeclarations(specs.map(toFunctionDeclaration).toList()),
      ],
      toolConfig: ToolConfig(
        functionCallingConfig: FunctionCallingConfig.any({
          for (final spec in specs) spec.name,
        }),
      ),
    );
    return _FirebaseModelSession(model.startChat());
  }

  Future<void> _ensureInitialized() async {
    try {
      await (_initialization ??= _initialize());
    } on Exception catch (error) {
      _initialization = null;
      debugPrint('Falha ao iniciar o Firebase: $error');
      throw const AssistantNotConfigured(
        'Não foi possível iniciar o Firebase. Confira os valores FIREBASE_* e '
        'o App Check do projeto.',
      );
    }
  }

  Future<void> _initialize() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: _options);
    // O console ativa a exigência de App Check junto com o AI Logic. Em debug,
    // o token impresso no log precisa ser cadastrado no console.
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  }
}

/// Converte a especificação do domínio para a declaração do SDK.
@visibleForTesting
FunctionDeclaration toFunctionDeclaration(ToolSpec spec) => FunctionDeclaration(
  spec.name,
  spec.description,
  parameters: {
    for (final parameter in spec.parameters)
      parameter.name: switch (parameter.allowedValues) {
        null => Schema.string(description: parameter.description),
        final values => Schema.enumString(
          enumValues: values,
          description: parameter.description,
        ),
      },
  },
  optionalParameters: [
    for (final parameter in spec.parameters)
      if (!parameter.isRequired) parameter.name,
  ],
);

final class _FirebaseModelSession implements ModelSession {
  _FirebaseModelSession(this._chat);

  final ChatSession _chat;

  @override
  Future<ModelTurn> sendQuestion(String question) =>
      _send(Content.text(question));

  @override
  Future<ModelTurn> sendToolResponses(List<ModelToolResponse> responses) =>
      _send(
        Content.functionResponses([
          for (final response in responses)
            FunctionResponse(
              response.call.name,
              response.body,
              id: response.call.id,
            ),
        ]),
      );

  Future<ModelTurn> _send(Content content) async {
    try {
      final response = await _chat
          .sendMessage(content)
          .timeout(FirebaseModelSessions._timeout);
      return ModelTurn(
        text: response.text,
        calls: [
          for (final call in response.functionCalls)
            ModelToolCall(call.name, call.args, id: call.id),
        ],
      );
    } on Exception catch (error) {
      debugPrint('Falha na chamada ao Gemini: $error');
      throw toAssistantException(error);
    }
  }
}

/// Traduz falhas do SDK e da rede em mensagens que o usuário entende.
@visibleForTesting
AssistantException toAssistantException(Exception error) => switch (error) {
  TimeoutException() => const AssistantUnavailable(
    'O Gemini demorou demais para responder. Tente de novo.',
  ),
  http.ClientException() => const AssistantUnavailable(
    'Sem conexão com o Gemini. Verifique a internet e tente de novo.',
  ),
  QuotaExceeded() => const AssistantUnavailable(
    'A cota do Gemini acabou por enquanto. Tente mais tarde.',
  ),
  InvalidApiKey() || ServiceApiNotEnabled() => const AssistantNotConfigured(
    'O projeto Firebase recusou a chamada. Confira a chave e se o AI Logic '
    'está ativo.',
  ),
  UnsupportedUserLocation() => const AssistantUnavailable(
    'O Gemini não está disponível na sua região.',
  ),
  FirebaseException() => const AssistantNotConfigured(
    'O App Check recusou este aparelho. Confira o cadastro no console do '
    'Firebase.',
  ),
  FirebaseAISdkException() => const AssistantInvalidResponse(
    'O Gemini devolveu um formato que o app não reconhece.',
  ),
  _ => const AssistantUnavailable(
    'O Gemini não conseguiu responder agora. Tente de novo.',
  ),
};
