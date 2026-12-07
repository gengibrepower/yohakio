# Perguntas abertas

O que ainda não foi decidido e **o gatilho** que obriga a decidir. Enquanto o gatilho não chega, a pergunta fica aqui, sem ADR. Ao resolver, risque a linha e aponte o ADR.

| # | Pergunta | Quando precisa estar decidida | Contexto |
|---|----------|-------------------------------|----------|
| ~~P1~~ | ~~Nome do projeto~~ | **Resolvida no ADR 0007**: Yohakio | Falta checar colisão antes de qualquer coisa pública (ADR 0007). |
| P2 | Mapa de episódios da série | Antes de gravar o episódio 1 | ADR 0004. Os arcos são nomeados conforme acontecem. **Episódio 0 definido em 2026-12-07:** o que é o projeto e por que tomei as decisões iniciais, a partir da nota do vault `Yohakio/projeto-app-de-notas-em-zig.md`. As outras ideias de episódio dessa nota são hipóteses, não mapa. |
| ~~P3~~ | ~~Layout do repositório e se `src/` continua sendo a área fechada~~ | **Resolvida em 2026-12-07, no ADR 0002**: layout do `zig init`, com `src/` como área fechada | Se surgir código Zig fora de `src/`, ele ganha uma regra no `dominio.json` ao ser criado. |
| ~~P4~~ | ~~Estado do `build.zig` e do `build.zig.zon` (livre, `divida` ou `aprendendo`)~~ | **Resolvida no ADR 0005**: `divida` | ADR 0002. Hoje estão fora da área fechada e sem regra, então livres para o assistente. |
| ~~P5~~ | ~~Onde ficam os testes: blocos `test` no próprio arquivo (padrão do `zig init`) ou `*_test.zig` separados~~ | **Resolvida no ADR 0006**: híbrido | ADR 0002. O hook só libera `*_test.zig` nas áreas `aprendendo` e `em-prova`. |
