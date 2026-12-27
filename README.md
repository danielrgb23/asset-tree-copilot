# Asset Tree Copilot

[![CI](https://github.com/danielrgb23/tracian_challenger_mobile/actions/workflows/ci.yml/badge.svg)](https://github.com/danielrgb23/tracian_challenger_mobile/actions/workflows/ci.yml)

> **In English:** a Flutter app that turns flat lists of industrial assets into a searchable tree and adds a read-only maintenance copilot. The copilot queries the tree through tools and cites real assets you can tap to reveal. It runs offline by default with local rules; Gemini, through Firebase AI Logic, is optional.

## O problema

Uma planta industrial tem milhares de locais, máquinas e sensores, e os sistemas costumam entregar isso em listas planas. Quem faz manutenção precisa saber onde está cada item e o que está em alerta agora.

O app monta a hierarquia (local > ativo > componente), deixa filtrar sem perder o contexto e responde perguntas como "quais motores estão críticos?".

## O que faz

- Lista empresas e abre a árvore de ativos de cada uma.
- Busca por nome, sem diferenciar acento, e filtra por situação crítica e por sensor de energia ou vibração. Os ancestrais do resultado continuam visíveis.
- Mostra em cada nível quantos sensores estão críticos abaixo dele.
- Aceita dados imperfeitos: órfãos, ciclos e ids repetidos não derrubam a tela e ficam listados para consulta.
- Constrói só as linhas visíveis. Há uma planta sintética de 10 mil itens para testar.
- Responde perguntas, cita os ativos e, ao toque, revela o ativo na árvore.
- Diferencia carregando, vazio e erro, com opção de tentar de novo.
- Tema claro e escuro, rótulos para leitor de tela e suporte a fonte ampliada.

## Como rodar

Requer Flutter 3.50.4.

```sh
git clone https://github.com/danielrgb23/tracian_challenger_mobile.git && cd tracian_challenger_mobile
flutter pub get
flutter run
```

Sem configuração, tudo roda com dados fictícios e sem rede.

### Usar uma API de ativos

```sh
flutter run --dart-define=ASSETS_API_URL=https://sua-api.example.com
```

A API precisa responder em JSON a `GET /companies`, `GET /companies/{id}/locations` e `GET /companies/{id}/assets`. Os arquivos em `assets/demo/` mostram o formato.

## Arquitetura

```mermaid
flowchart TD
  subgraph presentation
    TP[Árvore e filtros] --> TC[TreeController]
    CP[Painel do copiloto] --> CC[CopilotController]
  end
  subgraph domain[domain: Dart puro]
    AT[AssetTree]
    AR[[AssetRepository]]
    AI[[AiAssistant]]
    TOOLS[AssetTools] --> AT
  end
  subgraph data
    DR[Repositório demo] -.-> AR
    RR[Repositório HTTP] -.-> AR
    DA[DemoAssistant] -.-> AI
    GA[GeminiAssistant] -.-> AI
    GA --> MS[ModelSession: Firebase AI Logic]
  end
  TC --> AT
  CC --> AI
  DA --> TOOLS
  GA --> TOOLS
```

As implementações são escolhidas em `lib/app/app_dependencies.dart` e passadas por construtor.

## Como o copiloto funciona

Os dois modos consultam a árvore pelas mesmas três ferramentas, todas somente leitura: `search_assets`, `filter_assets` e `asset_path`. A resposta mostra quais consultas foram feitas.

| | Demonstração (padrão) | Gemini |
|---|---|---|
| Quem interpreta a pergunta | regras locais por palavra-chave | modelo Gemini, por function calling |
| Rede | não usa | usa |
| Custo | nenhum | conforme o plano do seu projeto Firebase |
| Dados enviados | nenhum | a pergunta e os itens consultados vão para o Google |

O modo demonstração **não é IA** e a tela diz isso. Ele entende um conjunto pequeno de perguntas.

No modo Gemini, o app só aceita citações de ativos que as ferramentas devolveram naquela pergunta. O texto em si não é verificado, então confira antes de agir.

### Ativar o Gemini

1. No console do Firebase, crie um projeto, ative o AI Logic com o Gemini Developer API e registre o app.
2. Copie `config/gemini.example.json` para `config/gemini.local.json` (ignorado pelo git) e preencha os valores.
3. Rode `flutter run --dart-define-from-file=config/gemini.local.json`.
4. Em debug, cadastre no App Check o token que aparece no log.

O Gemini Developer API tem uma [faixa sem custo](https://firebase.google.com/docs/ai-logic/pricing) com limites, sem exigir forma de pagamento. Com faturamento ativo no projeto, o uso passa a ser cobrado. Cada pergunta faz no máximo 6 chamadas ao modelo.

## Testes e CI

`flutter test` cobre a montagem e o filtro da árvore (com comparação contra uma implementação ingênua em árvores aleatórias), as ferramentas, os dois assistentes, os repositórios e as telas, incluindo contraste e alvos de toque com fonte dobrada. O modelo é simulado nos testes, com respostas malformadas e falhas de rede.

O GitHub Actions verifica formatação, análise estática e testes, e gera um APK de debug.

## Decisões

- [Trocar GetX e get_it por ChangeNotifier e construtores](docs/adr/0001-remover-getx.md)
- [Árvore imutável em pré-ordem](docs/adr/0002-arvore-em-pre-ordem.md)
- [Gemini opcional, com ferramentas](docs/adr/0003-gemini-opcional-com-ferramentas.md)
- [Spec do copiloto](docs/specs/copiloto-de-manutencao.md)

## Limitações

- O modo Gemini nunca foi executado contra um projeto Firebase real; só a lógica ao redor dele é testada.
- O iOS não é compilado no CI.
- O copiloto não lembra a pergunta anterior.
- Não há cache: com API remota, abrir uma empresa exige rede.
- A busca casa pelo início das palavras; "otor" não acha "Motor".

## Origem

Nasceu de um desafio técnico mobile e tinha ficado incompleto: listava empresas, mas não abria a árvore. Foi refeito em 2026 como projeto de portfólio, com dados próprios. O nome do repositório e o identificador do app Android são os originais.
