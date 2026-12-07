# ADR 0003 — Versão do Zig e estratégia de atualização

**Status:** aceito
**Data:** 2026-12-07
**Origem:** ADR 0028 do BairdWire

## Contexto

O Zig é pré-1.0 e quebra a cada release. As bibliotecas da comunidade podem demorar a acompanhar.

## Opções consideradas

- **Release estável:** quebras agrupadas e documentadas, e migrações planejadas.
- **Master (nightly):** quebras semanais, build não reproduzível.

## Decisão

- **Fixar na estável mais recente**, com `.zig-version` na raiz (lido pelo mise), `minimum_zig_version` no `build.zig.zon` e a CI instalando exatamente essa versão.
- Dependências Zig fixadas por hash no `build.zig.zon`.
- **Migração** numa branch `zig-0.N` dedicada, nunca no meio de uma feature. Esperar **até 4 semanas** após a release para as dependências acompanharem. **Não pular versões.**
- Cada migração é registrada em `docs/migracoes-zig.md`.

## Consequências

- O build é reproduzível, e as migrações viram eventos planejados.
- O projeto pode ficar até cerca de 1 mês atrás da estável.
- Fica mais difícil: usar features do master antes da release.
