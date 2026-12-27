import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:flutter/foundation.dart';

sealed class CopilotEntry {
  const CopilotEntry();
}

final class QuestionEntry extends CopilotEntry {
  const QuestionEntry(this.text);

  final String text;
}

final class AnswerEntry extends CopilotEntry {
  const AnswerEntry(this.reply);

  final AssistantReply reply;
}

final class FailureEntry extends CopilotEntry {
  const FailureEntry(this.message, {required this.canRetry});

  final String message;
  final bool canRetry;
}

/// Histórico da conversa sobre uma árvore. Cada pergunta é independente: o
/// histórico é só visual e não volta ao assistente.
final class CopilotController extends ChangeNotifier {
  CopilotController({required this._assistant, required this.tree});

  final AiAssistant _assistant;
  final AssetTree tree;
  final List<CopilotEntry> _entries = [];
  bool _isBusy = false;
  bool _disposed = false;

  AssistantMode get mode => _assistant.mode;

  List<CopilotEntry> get entries => List.unmodifiable(_entries);

  bool get isBusy => _isBusy;

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || _isBusy) return;
    _entries.add(QuestionEntry(text));
    await _run(text);
  }

  /// Repete a última pergunta, trocando a falha pelo novo resultado.
  Future<void> retry() async {
    if (_isBusy || _entries.lastOrNull is! FailureEntry) return;
    _entries.removeLast();
    final question = _entries.whereType<QuestionEntry>().last;
    await _run(question.text);
  }

  Future<void> _run(String question) async {
    _isBusy = true;
    notifyListeners();
    CopilotEntry entry;
    try {
      entry = AnswerEntry(await _assistant.ask(question, tree));
    } on AssistantException catch (error) {
      entry = FailureEntry(
        error.message,
        canRetry: error is! AssistantNotConfigured,
      );
    } catch (error, stackTrace) {
      // Erro de programação: registra, mas não prende a tela em "ocupado".
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      entry = const FailureEntry(
        'O copiloto falhou de forma inesperada.',
        canRetry: true,
      );
    }
    if (_disposed) return;
    _entries.add(entry);
    _isBusy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
