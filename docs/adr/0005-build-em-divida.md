# ADR 0005 — Build em dívida

**Status:** aceito
**Data:** 2026-12-07
**Resolve:** P4

## Contexto

O `zig init` gerou o `build.zig` e o `build.zig.zon` na raiz, fora da área fechada (ADR 0002). Sem regra, eles ficam livres para o assistente, e nada registra que o autor pretende aprender o build.

## Opções consideradas

- **Livre, sem regra:** o assistente escreve, mas a dívida fica invisível.
- **`aprendendo`:** o autor escreve o build agora e tira o foco do primeiro código.
- **`divida`:** o assistente escreve, e a dívida fica registrada.

## Decisão

`build.zig` e `build.zig.zon` ficam em `divida`, com uma entrada no `docs/dividas.md`. Passam a `aprendendo` quando o autor decidir puxar a dívida, com um ADR curto.

## Consequências

- O build anda sem travar o código.
- Fica mais difícil: quanto mais o build crescer antes de o autor puxar a dívida, maior ela fica.
