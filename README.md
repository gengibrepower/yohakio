# Yohakio

Um app de notas próprio, escrito em Zig do zero: janela direto no protocolo Wayland, renderização na GPU, toolkit de UI e editor. Substitui o BairdWire como o meu projeto de longo prazo.

Estou fazendo isso pra usar nas minhas notas todo dia e pra aprender gráficos, fontes, toolkits, estruturas de dados de texto e segurança de baixo nível no caminho.

## Princípios

1. **O teclado basta.** Nenhuma ação exige o mouse, e os vim motions são de verdade, não o mínimo.
2. **O vault é só uma pasta de `.md`.** Nada que importa vive fora dos arquivos. O nvim e o Obsidian leem o vault do mesmo jeito que o app.
3. **O texto é a tela.** O padrão é só o texto; o resto aparece quando chamado.

## Status

**Rumo ao M1: um `.md` aparece na tela.** Ainda não dá pra usar. O critério de pronto e as decisões estão em [`docs/`](docs/).

- [Escopo do próximo marco](docs/escopo.md)
- [Decisões (ADRs)](docs/adr/README.md)
- [Perguntas abertas](docs/perguntas-abertas.md)

## Como vai funcionar (resumo)

- **Janela** no protocolo Wayland, sem libwayland, SDL nem GLFW.
- **Renderização** em OpenGL 4.6 Core via EGL e GBM, com texto de um `.ttf` num atlas na GPU.
- **Fontes** pelo FreeType.
- **Notas** são arquivos markdown no disco, sem banco nem formato próprio.

## Licença

[AGPL-3.0-or-later](LICENSE).
