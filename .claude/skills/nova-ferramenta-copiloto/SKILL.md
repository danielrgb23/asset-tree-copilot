---
name: nova-ferramenta-copiloto
description: Adiciona uma ferramenta de consulta ao copiloto (AssetTools), com suporte nos modos demo e Gemini e testes. Use quando pedirem uma nova capacidade de pergunta sobre a árvore de ativos.
---

# Nova ferramenta do copiloto

1. Confirme que é consulta. Se altera dados, pare: a spec em `docs/specs/copiloto-de-manutencao.md` exclui escrita.
2. Em `lib/domain/assistant/asset_tools.dart`:
   - crie a constante com o nome em `snake_case`;
   - adicione o `ToolSpec` em `specs`, com descrição que diga quando usar;
   - trate o nome no `switch` de `call`. O caso `_` hoje é `asset_path`; dê um caso próprio à ferramenta nova;
   - devolva `ToolResult.failure` para argumento inválido, sem lançar exceção;
   - respeite `maxItems` e informe o total.
3. O modo Gemini lê `AssetTools.specs` e não precisa de mudança. Parâmetros são sempre texto, com `allowedValues` quando houver lista fechada.
4. Em `lib/data/assistant/demo_assistant.dart`, reconheça a pergunta por palavras-chave e chame a mesma ferramenta. Registre o `ToolUse`.
5. Testes: `test/domain/asset_tools_test.dart` (sucesso e uso inválido) e `test/data/demo_assistant_test.dart` (pergunta em português).
6. Atualize a tabela de ferramentas da spec.
7. Rode `dart format .`, `flutter analyze` e `flutter test`.
