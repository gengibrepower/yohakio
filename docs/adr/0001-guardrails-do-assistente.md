# ADR 0001 — Guardrails do assistente: commits livres na branch, push e PR bloqueados

**Status:** aceito
**Data:** 2026-12-07
**Origem:** ADR 0039 do BairdWire

## Contexto

No BairdWire, pedir permissão a cada commit empurrava o assistente para commits grandes, contra os commits atômicos. A proteção que importa, não publicar nada sem o autor, vem de nunca fazer push nem abrir PR, e ela precisa estar na configuração, não só no texto.

## Opções consideradas

- **Permissão a cada commit:** histórico pior e muita interrupção.
- **Liberar todos os commits:** perde o momento de revisar as mudanças de decisão antes que entrem no histórico.
- **Commits livres na branch, com permissão só para os importantes e push e PR bloqueados por configuração.**

## Decisão

- Dentro da branch de trabalho, o assistente faz **commits atômicos livremente**.
- Ele **pede permissão, com um resumo, só para os commits importantes:** ADRs, regras do `CLAUDE.md`, dependências novas ou atualizadas, contratos (quando existirem) e o `docs/dominio.json` (ADR 0002).
- **Push, abertura e merge de PR e `git reset --hard` ficam bloqueados em `.claude/settings.json`**, versionado no repositório. Push, PR e merge são do autor.
- **A revisão séria acontece no PR**, depois do `/revisar`.

## Consequências

- O histórico da branch fica granular, e o squash merge mantém a `main` linear.
- O bloqueio depende da configuração estar no repositório e ativa. Sem ela, a regra volta a ser só texto.
- Fica mais difícil: acompanhar a branch commit a commit. O autor passa a revisar o conjunto, no PR.
