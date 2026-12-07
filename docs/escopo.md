# Escopo

Só o próximo marco. O que vem depois está no roadmap da nota do vault (`Yohakio/projeto-app-de-notas-em-zig.md`) e não é compromisso. O que ainda não foi decidido fica em `docs/perguntas-abertas.md`.

## Marcos cumpridos

| Marco | Fase | Evidência |
|---|---|---|
| M0: uma página com a visão do app | 0 | Nota do vault, princípios no `CLAUDE.md`, nome no ADR 0007 |

## M1: um .md aparece na tela

`yohakio arquivo.md` abre uma janela Wayland e mostra o texto cru do arquivo, renderizado na GPU a partir de um `.ttf` com atlas de glifos, legível e sem artefatos.

ADRs: 0008 (OpenGL 4.6 Core via EGL e GBM) e 0009 (Wayland sem libwayland e FreeType).

Perguntas abertas que o M1 obriga a decidir: P9 (scanner do protocolo) e P10 (origem do `.ttf`).

### Pronto quando

- [ ] `zig build run -- <arquivo.md>` abre uma janela no compositor do autor, com o título do arquivo.
- [ ] O texto aparece do início do arquivo, uma linha por linha do `.md`, nas linhas que cabem na janela. `\n` e `\r\n` contam como fim de linha, e o tab é desenhado como 4 espaços.
- [ ] Os acentos do português aparecem certos em texto NFC.
- [ ] O texto é nítido entre 12 e 16 px em escala 1, sem glifo cortado, sem borda vazando do atlas e sem piscar ao redimensionar.
- [ ] Funciona nas duas máquinas do autor: a Radeon do notebook e a RTX 4060 do PC.
- [ ] Arquivo inexistente ou que não é UTF-8 válido dá uma mensagem de erro clara, sem crash.
- [ ] Fechar a janela pelo compositor encerra o app sem leak no `DebugAllocator` e sem erro na debug output do OpenGL.

### Fica de fora

- Rolagem: é o M2. As linhas que não cabem simplesmente não aparecem.
- Quebra de linha: as linhas longas são cortadas na borda da janela.
- Edição, cursor e input de teclado (P7).
- Markdown renderizado: o texto aparece cru.
- Shaping, texto fora do Latin e acentos em NFD, com marcas combinantes (P6).
- HiDPI e escala fracionária (P8).
