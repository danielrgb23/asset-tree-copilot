# ADR 0001: trocar GetX e get_it por ChangeNotifier e construtores

Data: 2026-12-27. Situação: aceita.

## Contexto

O projeto declarava `get` e `get_it`. Na prática, nenhum código ativo usava GetX: o único uso (`Obx`, `Get.put`) estava na tela da árvore, toda comentada e dependente de um `TreeStore` que não existia no repositório. O `get_it` registrava seis fábricas para montar uma chamada HTTP.

## Decisão

Remover os dois. Estado de tela fica em `ChangeNotifier`/`ValueNotifier`, que já vêm no Flutter. As dependências são montadas em `AppDependencies` e passadas por construtor.

## Alternativas

- **Manter GetX:** exigiria reescrever a tela com ele do zero, já que não havia código funcionando para preservar.
- **Riverpod ou Bloc:** resolvem bem estado compartilhado entre muitas telas. Aqui são dois controladores, cada um com um dono claro.

## Consequências

- Menos dependências e testes sem registro global.
- Se surgir estado compartilhado entre várias telas, vale rever.
- Quem cria o controlador precisa chamar `dispose`.
