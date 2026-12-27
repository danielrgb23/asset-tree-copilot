# ADR 0002: árvore imutável em pré-ordem

Data: 2026-12-27. Situação: aceita.

## Contexto

A API entrega listas planas. O modelo antigo era um nó mutável com lista de filhos e o campo `isExpanded`, e a tela criava os widgets de todos os nós de uma vez, de forma recursiva.

## Decisão

`AssetTree` guarda os nós em um vetor em pré-ordem, com pai, nível e fim da subárvore de cada posição. Expansão e seleção ficam em `TreeController`.

- **Montagem:** linear, com índice por id e pilha explícita.
- **Filtro:** uma passada para casar e outra, de trás para frente, para marcar ancestrais.
- **Linhas visíveis:** subárvore fechada é pulada de uma vez pelo fim conhecido.
- **Tela:** `SliverFixedExtentList` constrói só o que aparece. A altura fixa permite rolar direto até um ativo.

Órfãos viram raiz (ou vão para o local informado) e ciclos são cortados em um nó. Tudo é registrado em `issues` e mostrado ao usuário, sem sumir com itens.

## Consequências

- Árvores profundas não estouram a pilha; há teste com 50 mil níveis.
- Mudar um nó exige montar a árvore de novo. Serve para leitura; edição em tempo real pediria outra estrutura.
- A montagem roda na thread de interface. Com árvores bem maiores que as testadas (10 mil itens), pode valer mover para um isolate.
- Nomes longos são cortados em uma linha; o caminho completo aparece no rodapé ao selecionar.
