# ADR 0009 — Janela no protocolo Wayland sem libwayland e fontes pelo FreeType

**Status:** aceito
**Data:** 2026-12-07

## Contexto

A fase 1 abre uma janela e desenha texto de um `.ttf`. A visão (nota do vault `Yohakio/projeto-app-de-notas-em-zig.md`) pede a janela "direto no protocolo Wayland", o mesmo que um compositor usa, e a seção de segurança dela trata o `.ttf` como dado externo, que pode ter sido construído para atacar o app. Falta decidir até onde vai o "do zero" nas duas pontas.

O protocolo Wayland é pequeno: mensagens binárias num socket Unix, descritas em XML. Já um rasterizador de fontes com qualidade (hinting, antialiasing) é um projeto à parte.

## Opções consideradas

- **`libwayland-client` e uma lib de fontes:** o caminho mais curto, e o EGL na plataforma Wayland funciona direto. Mas o protocolo fica escondido, que é justamente o que a visão quer aprender.
- **Tudo do zero:** o protocolo e também o parser TTF e o rasterizador. Atrasaria o marco em meses por causa das fontes.
- **Wayland do zero e fontes por lib.** Na lib, há duas opções:
  - **`stb_truetype`:** um header só e uma API mínima, mas o autor do `stb` avisa que ele não confere limites contra fontes maliciosas, e não tem hinting.
  - **FreeType:** fuzzado de forma contínua (OSS-Fuzz), com hinting, mas com uma API grande e uma dependência dinâmica do sistema.

## Decisão

**Wayland do zero.** O cliente fala com o compositor pelo socket Unix, serializa e lê as mensagens na mão e passa descritores de arquivo por `SCM_RIGHTS`. Os bindings de cada interface são gerados dos XMLs do protocolo por um scanner próprio, num passo do build. A GPU entra pelo caminho do ADR 0008 (GBM e `zwp_linux_dmabuf_v1`), já que não há `wl_display` da libwayland para o EGL.

**Fontes pelo FreeType**, a lib do sistema, só para carregar a fonte e rasterizar os glifos. O atlas, o layout das linhas e o desenho são do Yohakio. Se um dia vier um rasterizador próprio, ele troca só essa ponta.

O leitor de mensagens do Wayland nunca confia em tamanho vindo da entrada: todo tamanho, contagem ou deslocamento lido do socket é conferido contra os bytes realmente recebidos antes de ser usado, e uma mensagem que não fecha a conta é um erro, nunca um pânico.

## Consequências

- O protocolo que um compositor usa fica visível e é aprendido por inteiro, e os bindings saem do XML, sem nada escrito à mão interface por interface.
- O `.ttf` passa por uma lib fuzzada, e o texto fica nítido nos tamanhos pequenos.
- Ficam como perguntas abertas, porque não travam a decisão: o shaping (HarfBuzz) e o texto fora do Latin (P6); o mapa de teclado, `xkbcommon` ou próprio, com o gatilho no input de teclado da fase 2 (P7); HiDPI e escala fracionária (P8); onde mora o scanner e de onde vêm os XMLs do protocolo (P9); e de onde vem o `.ttf` (P10).
- Fica mais difícil: sem a libwayland, cada detalhe do protocolo (ordem de eventos, descritores de arquivo, erros do compositor) é responsabilidade do Yohakio, e somado ao caminho dmabuf do ADR 0008 é a parte da fase 1 com mais chance de travar. Se travar, a saída é voltar para a `libwayland-client`, com um ADR que revise este e também o 0008, porque com a libwayland o EGL volta a poder usar o `wl_egl_window`, e o caminho GBM e dmabuf deixa de ser obrigatório.
