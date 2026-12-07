# ADR 0008 — Renderizador em OpenGL 4.6 Core via EGL e GBM

**Status:** aceito
**Data:** 2026-12-07

## Contexto

A fase 1 desenha texto de um `.ttf` com um atlas na GPU. O renderizador precisa de uma API gráfica, e a janela vai direto no protocolo Wayland, sem a `libwayland-client` (ADR 0009). O caminho comum, o EGL na plataforma Wayland (`wl_egl_window`), exige o `wl_display` da libwayland, e o `VK_KHR_wayland_surface` do Vulkan também.

O trabalho do marco é pequeno para a GPU: poucos retângulos texturizados por quadro. As duas máquinas do autor (Radeon Vega integrada com Mesa, RTX 4060 com o driver da NVIDIA) suportam OpenGL 4.6 e Vulkan 1.3. No notebook, o `eglinfo` confirma OpenGL 4.6 Core no `radeonsi`.

## Opções consideradas

- **Vulkan:** ensina como a GPU funciona (memória, filas, sincronização), mas exige semanas de código antes do primeiro glifo, e a sincronização errada falha em silêncio. O ganho dele, menos overhead de driver, não aparece num app de texto 2D.
- **OpenGL ES 3.2:** roda em celular, que não está em nenhuma fase, e não tem o DSA.
- **Software rendering no `wl_shm`:** dispensa a GPU, mas contradiz o atlas na GPU da fase 1.
- **OpenGL 4.6 Core via EGL na plataforma GBM**, com os buffers entregues ao compositor pelo `zwp_linux_dmabuf_v1`.

## Decisão

O renderizador usa **OpenGL 4.6 Core**, com o contexto criado pelo **EGL na plataforma GBM** (`EGL_KHR_platform_gbm`). Cada quadro é desenhado num buffer do GBM e entregue ao compositor como dmabuf pelo `zwp_linux_dmabuf_v1`.

- **DSA** (*direct state access*) em todo o código: os objetos são alterados pelo nome, sem depender do que está ligado no estado global.
- **Debug output** ligada nos builds de debug, com uma função de callback que loga o erro do driver.
- As dependências do sistema são `libEGL`, `libgbm` e `libOpenGL`, a biblioteca do GLVND sem GLX, e não a `libGL`, que puxa o GLX (Mesa ou driver da NVIDIA, 495 ou mais novo, para o GBM).

Não há pergunta aberta sobre o Vulkan: nenhum gatilho de produto pede a troca. Estudar Vulkan, se o autor quiser, é aprendizado, e não decisão do Yohakio.

## Consequências

- O primeiro glifo sai com pouco código, e o Learn OpenGL cobre o caminho.
- A API não muda mais: o OpenGL está em manutenção desde a 4.6, e o material antigo continua valendo.
- O driver da AMD (mais rigoroso) e o da NVIDIA (mais permissivo) se conferem um ao outro: código que só funciona por sorte num deles aparece no outro.
- Fica mais difícil: o caminho GBM e dmabuf é bem menos documentado que o `wl_egl_window`, e é a parte da fase 1 com mais risco de travar. O OpenGL também esconde o que a GPU faz, então o aprendizado de GPU fica raso nessa fase.
