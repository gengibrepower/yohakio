# Perguntas abertas

O que ainda não foi decidido e **o gatilho** que obriga a decidir. Enquanto o gatilho não chega, a pergunta fica aqui, sem ADR. Ao resolver, risque a linha e aponte o ADR.

| # | Pergunta | Quando precisa estar decidida | Contexto |
|---|----------|-------------------------------|----------|
| ~~P1~~ | ~~Nome do projeto~~ | **Resolvida no ADR 0007**: Yohakio | Colisão do nome checada pelo autor em 2026-12-07: nada colide (pendência do ADR 0007). |
| P2 | Mapa de episódios da série | Antes de gravar o episódio 1 | ADR 0004. Os arcos são nomeados conforme acontecem. **Episódio 0 definido em 2026-12-07:** o que é o projeto e por que tomei as decisões iniciais, a partir da nota do vault `Yohakio/projeto-app-de-notas-em-zig.md`. As outras ideias de episódio dessa nota são hipóteses, não mapa. |
| ~~P3~~ | ~~Layout do repositório e se `src/` continua sendo a área fechada~~ | **Resolvida em 2026-12-07, no ADR 0002**: layout do `zig init`, com `src/` como área fechada | Se surgir código Zig fora de `src/`, ele ganha uma regra no `dominio.json` ao ser criado. |
| ~~P4~~ | ~~Estado do `build.zig` e do `build.zig.zon` (livre, `divida` ou `aprendendo`)~~ | **Resolvida no ADR 0005**: `divida` | ADR 0002. Hoje estão fora da área fechada e sem regra, então livres para o assistente. |
| ~~P5~~ | ~~Onde ficam os testes: blocos `test` no próprio arquivo (padrão do `zig init`) ou `*_test.zig` separados~~ | **Resolvida no ADR 0006**: híbrido | ADR 0002. O hook só libera `*_test.zig` nas áreas `aprendendo` e `em-prova`. |
| P6 | Shaping (HarfBuzz) e texto fora do Latin (emoji, CJK, ligaduras, marcas combinantes) | Quando uma nota real do vault aparecer errada por falta de shaping | ADR 0009. O marco 1 desenha um glifo por codepoint, o que cobre os acentos do português em NFC. |
| P7 | Mapa de teclado: `xkbcommon` ou leitor próprio do keymap que o compositor envia | Antes do input de teclado da fase 2 | ADR 0009. O marco 1 não lê teclado. |
| P8 | HiDPI e escala fracionária (`wp_fractional_scale_v1`) | Quando o texto ficar borrado ou do tamanho errado numa tela do autor | ADR 0009. O marco 1 desenha em escala 1. |
| ~~P9~~ | ~~Onde mora o scanner do protocolo e de onde vêm os XMLs (pacotes `wayland` e `wayland-protocols` do sistema ou cópia no repositório)~~ | **Resolvida no ADR 0011**: scanner em `src/scanner/` (`aprendendo`), XMLs copiados em `protocol/`, leitor de XML próprio, sem dependência nova | ADR 0009. O local decide o estado: em `build.zig` cai em `divida` (ADR 0005), fora de `src/` fica livre até ganhar regra, em `src/` conta como `aprendendo`. O scanner faz parte de aprender o protocolo, então não deve cair em `divida` sem querer: se ficar fora de `src/`, ganha regra no `dominio.json` com um ADR curto. |
| P10 | De onde vem o `.ttf` do M1: arquivo no repositório (com a licença dele), caminho fixo do sistema ou fontconfig (mais uma dependência) | Antes de carregar o primeiro glifo | ADR 0009 e `docs/escopo.md`. |
