import 'package:asset_tree_copilot/app/app_config.dart';
import 'package:asset_tree_copilot/data/assets/demo_asset_repository.dart';
import 'package:asset_tree_copilot/data/assets/remote_asset_repository.dart';
import 'package:asset_tree_copilot/data/assistant/demo_assistant.dart';
import 'package:asset_tree_copilot/data/assistant/firebase_model_session.dart';
import 'package:asset_tree_copilot/data/assistant/gemini_assistant.dart';
import 'package:asset_tree_copilot/data/assistant/misconfigured_assistant.dart';
import 'package:asset_tree_copilot/domain/assets/asset_repository.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Raiz de composição: escolhe as implementações conforme a configuração e as
/// entrega por construtor.
final class AppDependencies {
  const AppDependencies({required this.repository, required this.assistant});

  factory AppDependencies.fromConfig(AppConfig config) => AppDependencies(
    repository: createRepository(config),
    assistant: createAssistant(config),
  );

  final AssetRepository repository;
  final AiAssistant assistant;

  static AssetRepository createRepository(AppConfig config) {
    if (config.assetsApiUrl.isEmpty) return DemoAssetRepository(rootBundle);
    return RemoteAssetRepository(
      client: http.Client(),
      baseUrl: Uri.parse(config.assetsApiUrl),
    );
  }

  static AiAssistant createAssistant(AppConfig config) {
    switch (config.aiProvider) {
      case 'demo':
        return const DemoAssistant();
      case 'gemini':
        final missing = config.missingFirebaseKeys;
        if (missing.isNotEmpty) {
          return MisconfiguredAssistant(
            'O modo Gemini precisa do Firebase configurado. Faltam: '
            '${missing.join(', ')}.',
          );
        }
        final sessions = FirebaseModelSessions(
          options: FirebaseOptions(
            apiKey: config.firebaseApiKey,
            appId: config.firebaseAppId,
            projectId: config.firebaseProjectId,
            messagingSenderId: config.firebaseMessagingSenderId,
          ),
          modelName: config.geminiModel,
        );
        return GeminiAssistant(sessions.open);
      default:
        return MisconfiguredAssistant(
          'AI_PROVIDER="${config.aiProvider}" não existe. Use demo ou gemini.',
        );
    }
  }
}
