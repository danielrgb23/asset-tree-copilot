# Spec: copiloto de manutenção

## Contexto

Uma planta tem milhares de itens em vários níveis. Achar "os motores críticos da linha 2" exige combinar busca, filtro e navegação. O copiloto aceita a pergunta em português, consulta a árvore carregada e leva o usuário até o ativo.

## Requisitos

1. Responde perguntas sobre a árvore aberta e só com dados dela.
2. Consulta a árvore por ferramentas somente leitura, iguais nos dois modos:

   | Ferramenta | Entrada | Uso |
   |---|---|---|
   | `search_assets` | `query`, `kind` opcional | achar itens pelo nome |
   | `filter_assets` | `status` e/ou `sensor_type`; `query` e `within_id` opcionais | listar sensores críticos, operando, de energia ou vibração |
   | `asset_path` | `id` | caminho da raiz até o item |

3. Cada ferramenta devolve no máximo 20 itens e sempre o total.
4. A resposta lista os ativos citados. Tocar em um deles limpa o filtro, abre os ancestrais, seleciona o item e rola até ele.
5. A tela mostra o modo em uso e as consultas feitas.
6. Modo `demo` (padrão): regras locais por palavra-chave, sem rede.
7. Modo `gemini`: function calling pelo Firebase AI Logic, no máximo 6 rodadas por pergunta e 30 s por chamada.

## Validação da resposta do modelo

- O modelo encerra chamando `submit_answer(text, asset_ids)`. Texto solto é rejeitado.
- Só são aceitos ids devolvidos pelas ferramentas na mesma pergunta. Os outros são descartados; se nenhum sobrar, a resposta inteira é rejeitada.
- Argumento inválido de ferramenta volta ao modelo como erro, para correção.

O texto da resposta não é conferido contra os dados. Por isso a tela pede que o usuário confira antes de agir.

## Critérios de aceite

- "Quais motores estão críticos?" lista os sensores em alerta instalados em motores.
- Tocar em um ativo citado o deixa visível e selecionado na árvore, também com 10 mil itens.
- Sem configuração do Firebase, `AI_PROVIDER=gemini` abre o app e explica quais valores faltam.
- Falha de rede aparece na conversa com opção de tentar de novo.
- Pedido de alteração é recusado.

Os itens acima têm teste automatizado, exceto a recusa no modo Gemini, que depende do modelo.

## Segurança e privacidade

- Nomes de ativos são dados de terceiros e podem conter instruções. O dano possível é limitado: não há ferramenta de escrita nem acesso fora da árvore.
- No modo Gemini, a pergunta e os itens devolvidos pelas ferramentas vão para o Google. A tela avisa.

## Fora de escopo

- Criar ordem de serviço, alterar ativo ou situação.
- Memória entre perguntas: cada uma é independente.
- Diagnóstico de causa e previsão de falha.
- Streaming da resposta.
