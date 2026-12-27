/// Configuração vinda de `--dart-define`. Sem nenhum valor, o app roda em
/// modo demonstração, sem rede.
final class AppConfig {
  const AppConfig({
    this.assetsApiUrl = '',
    this.aiProvider = 'demo',
    this.geminiModel = defaultGeminiModel,
    this.firebaseApiKey = '',
    this.firebaseAppId = '',
    this.firebaseProjectId = '',
    this.firebaseMessagingSenderId = '',
  });

  static const AppConfig fromEnvironment = AppConfig(
    assetsApiUrl: String.fromEnvironment('ASSETS_API_URL'),
    aiProvider: String.fromEnvironment('AI_PROVIDER', defaultValue: 'demo'),
    geminiModel: String.fromEnvironment(
      'GEMINI_MODEL',
      defaultValue: defaultGeminiModel,
    ),
    firebaseApiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    firebaseAppId: String.fromEnvironment('FIREBASE_APP_ID'),
    firebaseProjectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    firebaseMessagingSenderId: String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    ),
  );

  static const String defaultGeminiModel = 'gemini-4-hydrogen';

  /// URL base da API de ativos. Vazia, usa os dados de demonstração.
  final String assetsApiUrl;

  /// `demo` ou `gemini`.
  final String aiProvider;
  final String geminiModel;

  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseProjectId;
  final String firebaseMessagingSenderId;

  /// Nomes dos valores do Firebase que faltam para usar o Gemini.
  List<String> get missingFirebaseKeys => [
    if (firebaseApiKey.isEmpty) 'FIREBASE_API_KEY',
    if (firebaseAppId.isEmpty) 'FIREBASE_APP_ID',
    if (firebaseProjectId.isEmpty) 'FIREBASE_PROJECT_ID',
    if (firebaseMessagingSenderId.isEmpty) 'FIREBASE_MESSAGING_SENDER_ID',
  ];
}
