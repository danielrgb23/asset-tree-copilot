# ADR 0003: Gemini opcional, com ferramentas e sem chave no repositório

Data: 2026-12-27. Situação: aceita.

## Contexto

O copiloto precisa funcionar para quem só clona o projeto, sem conta nem custo, e também com um modelo real. Mandar a árvore inteira no prompt seria caro e não deixaria conferir as citações.

## Decisão

- `AiAssistant` é a interface do domínio. O padrão é `DemoAssistant`, por regras locais e identificado como tal na tela.
- `AI_PROVIDER=gemini` ativa o Gemini Developer API pelo Firebase AI Logic. O modelo consulta a árvore por function calling e encerra com uma ferramenta de resposta, validada antes de aparecer.
- Os valores do Firebase entram por `--dart-define-from-file`, em arquivo ignorado pelo git. Nada de `google-services.json`.
- O App Check é ativado junto, porque o console passa a exigi-lo ao habilitar o AI Logic.
- `ModelSession` separa o laço de ferramentas do SDK e permite testá-lo com um modelo falso.

## Alternativas

- **Chave da Gemini API no app:** pode ser extraída do APK.
- **Backend próprio:** melhor controle de cota e de prompt, mas exige servidor para uma demonstração.
- **`AutoFunctionDeclaration` do SDK:** executa as ferramentas sozinho, mas esconderia o laço e a lista de ids vistos, que é a base da validação.

## Consequências

- O SDK do Firebase entra no app mesmo em modo demo e aumenta o tamanho do APK.
- O modo Gemini não é exercitado no CI. O que é testado: laço, validação, tradução de erros e formato das ferramentas.
