import 'package:asset_tree_copilot/domain/assets/asset_node.dart';
import 'package:asset_tree_copilot/domain/assets/asset_tree.dart';
import 'package:asset_tree_copilot/domain/assets/text_search.dart';
import 'package:asset_tree_copilot/domain/assistant/ai_assistant.dart';
import 'package:asset_tree_copilot/domain/assistant/asset_tools.dart';

/// Interpretador local por palavras-chave. Não é um modelo de IA: entende um
/// conjunto pequeno de perguntas e usa as mesmas [AssetTools] do modo Gemini.
final class DemoAssistant implements AiAssistant {
  const DemoAssistant();

  static const String helpText =
      'No modo demonstração eu entendo perguntas simples sobre a árvore, como '
      '"quais motores estão críticos?", "sensores de energia da caldeira" ou '
      '"onde fica a bomba reserva?".';

  static const String readOnlyText =
      'Eu só consulto a árvore; não altero ativos nem abro ordens de serviço.';

  static const Set<String> _critical = {
    'critico',
    'critica',
    'alerta',
    'alarme',
    'falha',
    'problema',
  };
  static const Set<String> _operating = {
    'operando',
    'funcionando',
    'normal',
    'operacional',
  };
  static const Set<String> _energy = {'energia', 'eletrico', 'eletrica'};
  static const Set<String> _vibration = {'vibracao'};
  static const Set<String> _where = {'onde', 'caminho', 'localizacao'};
  static const Set<String> _writeVerbs = {
    'altere',
    'alterar',
    'apague',
    'apagar',
    'crie',
    'criar',
    'delete',
    'desligue',
    'desligar',
    'exclua',
    'excluir',
    'ligue',
    'ligar',
    'mude',
    'mudar',
    'remova',
    'remover',
  };

  /// Palavras sem valor de busca, já no singular e sem acento.
  static const Set<String> _stopWords = {
    'a', 'ao', 'algum', 'alguma', 'ativo', 'as', 'com', 'da', 'de', 'do', //
    'e', 'em', 'equipamento', 'esta', 'estao', 'existe', 'existem', 'fica',
    'ficam', 'ha', 'item', 'lista', 'liste', 'listar', 'me', 'mostra',
    'mostre', 'mostrar', 'na', 'no', 'o', 'os', 'para', 'planta', 'por',
    'qual', 'quai', 'quanto', 'quanta', 'que', 'se', 'sensor', 'sao', 'tem',
    'tipo', 'todo', 'toda', 'um', 'uma',
  };

  @override
  AssistantMode get mode => AssistantMode.demo;

  @override
  Future<AssistantReply> ask(String question, AssetTree tree) async {
    final words = splitWords(question);
    if (words.any(_writeVerbs.contains)) {
      return const AssistantReply(text: readOnlyText);
    }

    final singular = words.map(_singular).toList();
    final status = singular.any(_critical.contains)
        ? 'critical'
        : singular.any(_operating.contains)
        ? 'operating'
        : null;
    final sensorType = singular.any(_energy.contains)
        ? 'energy'
        : singular.any(_vibration.contains)
        ? 'vibration'
        : null;
    final query = [
      for (final word in singular)
        if (!_isKeyword(word)) word,
    ].join(' ');

    final tools = AssetTools(tree);
    if (singular.any(_where.contains) && query.isNotEmpty) {
      return _locate(tools, tree, query);
    }
    if (status != null || sensorType != null) {
      return _filter(tools, tree, query, status, sensorType);
    }
    if (query.isNotEmpty) return _search(tools, query);
    return const AssistantReply(text: helpText);
  }

  static bool _isKeyword(String word) =>
      _stopWords.contains(word) ||
      _critical.contains(word) ||
      _operating.contains(word) ||
      _energy.contains(word) ||
      _vibration.contains(word) ||
      _where.contains(word);

  /// Plural para singular nos casos comuns do vocabulário de manutenção.
  static String _singular(String word) {
    if (word.length < 4 || !word.endsWith('s')) return word;
    if (word.endsWith('oes')) return '${word.substring(0, word.length - 3)}ao';
    if (word.endsWith('ais')) return '${word.substring(0, word.length - 2)}l';
    if (word.endsWith('res')) return word.substring(0, word.length - 2);
    return word.substring(0, word.length - 1);
  }

  AssistantReply _locate(AssetTools tools, AssetTree tree, String query) {
    final searchArguments = {'query': query};
    final found = tools.call(AssetTools.searchAssets, searchArguments);
    final searchUse = ToolUse(AssetTools.searchAssets, searchArguments);
    if (found.total == 0) return _nothingFound(query, [searchUse]);
    if (found.total > 1) {
      return AssistantReply(
        text:
            'Encontrei ${found.total} itens para "$query". Toque em um deles '
            'para ver onde fica.${_truncationNote(found)}',
        citedIds: found.nodeIds,
        toolUses: [searchUse],
      );
    }

    final id = found.nodeIds.single;
    final pathArguments = {'id': id};
    final located = tools.call(AssetTools.assetPath, pathArguments);
    final path = [
      for (final node in tree.pathTo(located.nodeIds.single)) node.name,
    ];
    return AssistantReply(
      text: 'Fica em: ${path.join(' › ')}.',
      citedIds: located.nodeIds,
      toolUses: [searchUse, ToolUse(AssetTools.assetPath, pathArguments)],
    );
  }

  AssistantReply _search(AssetTools tools, String query) {
    final arguments = {'query': query};
    final found = tools.call(AssetTools.searchAssets, arguments);
    final uses = [ToolUse(AssetTools.searchAssets, arguments)];
    if (found.total == 0) return _nothingFound(query, uses);
    return AssistantReply(
      text:
          'Encontrei ${_count(found.total, 'item', 'itens')} com "$query" no '
          'nome.${_truncationNote(found)}',
      citedIds: found.nodeIds,
      toolUses: uses,
    );
  }

  AssistantReply _filter(
    AssetTools tools,
    AssetTree tree,
    String query,
    String? status,
    String? sensorType,
  ) {
    final arguments = {
      'status': ?status,
      'sensor_type': ?sensorType,
      if (query.isNotEmpty) 'query': query,
    };
    final found = tools.call(AssetTools.filterAssets, arguments);
    final uses = [ToolUse(AssetTools.filterAssets, arguments)];
    final subject = [
      if (sensorType == 'energy') 'de energia',
      if (sensorType == 'vibration') 'de vibração',
      if (status == 'critical') 'em estado crítico',
      if (status == 'operating') 'operando',
    ].join(' ');
    final scope = query.isEmpty ? '' : ' em "$query"';
    if (found.total == 0) {
      return AssistantReply(
        text: 'Não encontrei sensores $subject$scope.',
        toolUses: uses,
      );
    }
    final complete = found.total == found.nodeIds.length;
    final assets = complete
        ? _assetsWith(tree, found.nodeIds)
        : const <String>[];
    final where = assets.isEmpty ? '' : ': ${assets.join(', ')}';
    return AssistantReply(
      text:
          'Encontrei ${_count(found.total, 'sensor', 'sensores')} '
          '$subject$scope$where.${_truncationNote(found)}',
      citedIds: found.nodeIds,
      toolUses: uses,
    );
  }

  /// Nomes dos ativos onde os sensores estão instalados, sem repetir.
  static List<String> _assetsWith(AssetTree tree, List<String> sensorIds) {
    final names = <String, String>{};
    for (final id in sensorIds) {
      final owner = tree
          .pathTo(id)
          .where((node) => node.kind == AssetKind.asset)
          .lastOrNull;
      if (owner != null) names[owner.id] = owner.name;
    }
    return names.values.toList();
  }

  static AssistantReply _nothingFound(String query, List<ToolUse> uses) =>
      AssistantReply(
        text: 'Não encontrei nada com "$query" no nome. $helpText',
        toolUses: uses,
      );

  static String _truncationNote(ToolResult result) =>
      result.total > result.nodeIds.length
      ? ' Mostrando os primeiros ${result.nodeIds.length}.'
      : '';

  static String _count(int total, String one, String many) =>
      '$total ${total == 1 ? one : many}';
}
