# ADR 0011 — Scanner do protocolo em src/scanner/ e XMLs copiados no repositório

**Status:** aceito
**Data:** 2026-12-07
**Resolve:** P9
**Revisa:** 0010 (a licença dos arquivos de terceiros em `protocol/`)

## Contexto

O ADR 0009 decidiu que os bindings de cada interface Wayland são gerados dos XMLs do protocolo por um scanner próprio, num passo do build. Ficou aberto onde o scanner mora e de onde vêm os XMLs (P9). O lugar decide quem escreve (ADR 0002): no `build.zig` ele cairia em `divida` (ADR 0005), e o scanner é metade de aprender o protocolo. A std do Zig não tem parser de XML.

## Opções consideradas

Onde mora o scanner:

- **No `build.zig`**, como função do build: dispensa um executável à parte, mas cai em `divida` e o assistente escreve.
- **Fora de `src/`** (ex.: `tools/scanner/`), com uma regra `aprendendo` no `dominio.json`: mesmo estado de `src/`, com uma regra e um ADR de domínio a mais.
- **Em `src/scanner/`**, compilado pelo build como executável próprio: `aprendendo` sem regra nova.

De onde vêm os XMLs:

- **Do sistema** (`wayland` e `wayland-protocols`, por `pkg-config`): sem cópia, mas o build depende dos pacotes instalados, e o código gerado muda com a versão de cada máquina.
- **Dependência no `build.zig.zon`**, baixando o tarball por hash: reproduzível, mas é dependência nova por dois arquivos.
- **Cópia no repositório**, em `protocol/`.

Como ler o XML:

- **Biblioteca de XML em Zig:** dependência nova, que precisa acompanhar cada versão do Zig (ADR 0003).
- **Leitor próprio** do subconjunto que os XMLs do protocolo usam.

## Decisão

- **O scanner mora em `src/scanner/`** e conta como `aprendendo` (ADR 0002), sem regra nova no `dominio.json`. O `build.zig` o compila para o host, roda sobre os XMLs e expõe o resultado como módulo importável; essa ligação é do assistente (ADR 0005).
- **Os XMLs ficam copiados em `protocol/`**: `wayland.xml` do `wayland` 1.26.0 e `xdg-shell.xml` do `wayland-protocols` 1.50, com o aviso de copyright intacto. Cada protocolo novo entra do mesmo jeito, com a versão de origem anotada.
- **Os arquivos de `protocol/` mantêm a licença MIT** que trazem no próprio XML. O `LICENSE` da raiz (ADR 0010) vale para o resto do repositório.
- **O leitor de XML é próprio**, só do subconjunto que o protocolo usa. XML malformado é erro, nunca pânico.
- **Nenhuma dependência nova.** Usar uma dependência para os XMLs ou para o XML só se reavalia mais à frente, com um ADR que revise este.

## Consequências

- O código gerado é o mesmo no notebook, no PC e na CI, e a CI não precisa instalar os pacotes do Wayland.
- O scanner e o leitor de XML são do autor, como parte de aprender o protocolo.
- `src/` passa a ter código que roda no build e código que roda no app; a pasta própria separa os dois.
- Fica mais difícil: atualizar um protocolo é copiar o XML na mão e anotar a versão, e o autor escreve três módulos (leitor de XML, modelo e gerador) antes de ver a primeira janela.
