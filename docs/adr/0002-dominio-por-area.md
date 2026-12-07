# ADR 0002 — Domínio por área

**Status:** aceito
**Data:** 2026-12-07
**Origem:** ADR 0042 do BairdWire, com a área fechada movida para o JSON

## Contexto

O objetivo é que **o assistente só escreva o que o autor já saberia escrever.** Uma área passa para o assistente quando o autor prova que a domina, e volta para o autor se ele deixar de conseguir explicá-la. As exceções são as áreas que o autor decidiu conscientemente não aprender, e essas ficam registradas.

No BairdWire, a área que falha fechada (`node/src/`) estava escrita no código do hook. Aqui o layout do repositório ainda não foi decidido, então ela vira um campo do próprio JSON.

## Opções consideradas

- **Divisão fixa entre autor e assistente:** simples, mas não acompanha o aprendizado e esconde o que o autor deixou de aprender.
- **Estados por área num arquivo de dados versionado, lido pelo hook, com cada mudança de estado registrada num ADR curto.**

## Decisão

**Estados.**

| Estado | Quem escreve | O que o assistente faz |
|---|---|---|
| `aprendendo` | o autor | explica, dá dicas, revisa e escreve testes (`*_test.zig`). Não escreve a implementação, nem quando o autor pede só um trecho. |
| `em-prova` | o autor, do arquivo vazio, sem a versão de referência e sem pedir código | não dá dicas de design; só aponta erros de API depois de o autor terminar. |
| `delegada` | o assistente | escreve; o autor revisa linha por linha, como o PR de um júnior. |
| `divida` | o assistente | escreve, mas o autor não domina a área e pretende aprender. Fica no `docs/dividas.md`. |
| `fora-do-objetivo` | o assistente | escreve; o autor não pretende aprender, até dizer o contrário. |

**Promoção.** `aprendendo` → `em-prova` → `delegada`, quando as notas do autor mostram:
1. pelo menos um módulo da área escrito do arquivo vazio, sem a referência e sem pedir código;
2. o `/revisar` sem achados graves nesse módulo;
3. o tempo por módulo caindo e as dicas pedidas mudando de design para detalhe de API;
4. o autor explicando cada linha sem consultar nada.

**Rebaixamento.** Se, revisando uma área `delegada`, o autor não souber explicar uma linha, a área pode voltar para `aprendendo`.

**Granularidade.** Um estado vale para um prefixo de pasta ou para um arquivo, e o caminho mais específico vence.

**Fonte da verdade.** `docs/dominio.json`: `{ "areaFechada": "<pasta>/", "regras": [{ "caminho", "estado", "adr" }] }`. O hook bloqueia a escrita nas áreas `aprendendo` e `em-prova`, exceto `*_test.zig`. Falha fechado: um caminho dentro de `areaFechada` sem regra conta como `aprendendo`, e um JSON ausente ou inválido bloqueia toda escrita no repositório, exceto no próprio JSON.

**Mudança de estado.** Mudar um estado ou a `areaFechada` exige um ADR curto, junto com a mudança no JSON. É um commit importante (ADR 0001).

**Testes do hook.** A lógica de decisão tem testes próprios (`just check-hooks`), que rodam ao fim de cada tarefa quando o hook ou o JSON mudam.

**Estado inicial.** `areaFechada` é `src/`, a convenção do `zig init`, e pode mudar quando o layout for decidido. Só `.claude/` tem regra: `fora-do-objetivo`. Cada área nova ganha o estado quando for criada, não antes.

## Consequências

- A divisão acompanha o aprendizado: o assistente ganha área conforme o autor prova domínio.
- O que o autor não sabe e pretende aprender fica visível no `docs/dividas.md`.
- Fica mais difícil: promover exige evidência e um ADR a cada vez; um erro no JSON trava o repositório até ser corrigido; e o `em-prova` tira a ajuda de design justamente no módulo mais difícil, porque essa é a prova.
