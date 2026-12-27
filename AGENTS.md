# Asset Tree Copilot

App Flutter que mostra árvores de ativos industriais (locais, ativos, componentes) e responde perguntas sobre elas.

## Stack

Flutter 3.50.4, Dart 3.14, `material_ui` (Material fora do SDK), `http`, `firebase_ai` + `firebase_app_check` (só no modo Gemini). Estado com `ChangeNotifier`; dependências por construtor.

## Comandos

- `flutter pub get`
- `dart format .`
- `flutter analyze`
- `flutter test`
- `flutter run` (modo demonstração, sem rede)

## Estrutura

- `lib/domain/`: Dart puro, sem Flutter. `assets/asset_tree.dart` monta e filtra; `assistant/asset_tools.dart` define as ferramentas do copiloto.
- `lib/data/`: repositórios (demo e remoto) e assistentes (demo e Gemini).
- `lib/presentation/`: telas e controladores.
- `lib/app/`: configuração (`--dart-define`), composição e tema.
- `assets/demo/`: dados fictícios no mesmo formato da API.
- `docs/specs/`, `docs/adr/`: spec do copiloto e decisões.

## Regras

- Importe `package:material_ui/material_ui.dart`; `package:flutter/material.dart` está depreciado.
- `lib/domain/` não importa Flutter, `http` nem Firebase.
- Só `firebase_model_session.dart` e `app_dependencies.dart` importam Firebase.
- O copiloto é somente leitura. Ferramenta nova entra em `AssetTools`, para os dois modos.
- Texto que vai para a tela do modo demo não pode sugerir que há um modelo por trás.
- `AssetTree` não usa recursão nem muda depois de montada.
- Falha de dados é `AssetDataException`; nunca devolva lista vazia no lugar de erro.
- Nenhuma chave no repositório. Configuração local fica em `config/*.local.json`.

## Não edite

- `pubspec.lock` à mão.
- `applicationId` e `namespace` do Android: mantidos do projeto original.
- O órfão e o ciclo de `assets/demo/moinho-exemplo/`: são propositais e testados.
