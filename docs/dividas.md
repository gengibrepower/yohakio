# Dívidas de aprendizado

Áreas em estado `divida` ([ADR 0002](adr/0002-dominio-por-area.md)): o assistente escreve, mas o autor não domina a área e pretende aprender. O estado de cada caminho fica em [`dominio.json`](dominio.json).

## Formato

```
## <Área>: `caminho/`, `outro/arquivo`

**Por que virou dívida e quando:** data, ADR e o motivo.

**Tópicos, em ordem de estudo**, cada um ligado ao código atual (arquivo, função ou trecho):

1. ...

**Exercício sugerido, fora do repositório:** algo pequeno, escrito do zero, que cubra os tópicos.

**Condição para passar a `aprendendo`:** o gatilho, e a mudança é um ADR curto mais a entrada no `dominio.json`.
```

## Build: `build.zig`, `build.zig.zon`

**Por que virou dívida e quando:** em 2026-12-07, no ADR 0005, o autor escolheu não aprender o build agora, para manter o foco no primeiro código.

**Tópicos, em ordem de estudo**, ligados ao `build.zig` gerado pelo `zig init`:

1. **O grafo de passos do `std.Build`.** O `build()` não compila nada: declara passos (`addExecutable`, `addTest`, `addRunArtifact`) e liga as dependências (`dependOn`). Os passos com nome são o `b.step("run", ...)` e o `b.step("test", ...)`; o `install` vem do `b.installArtifact(exe)`, e o `run` depende dele pelo `b.getInstallStep()`.
2. **Módulos e imports.** O `b.addModule("yohakio", ...)` cria um módulo público (`src/root.zig`), e o `b.createModule(...)` cria o módulo privado do executável (`src/main.zig`), que importa o público pelo `.imports`. O `test` roda os dois: `addTest(.{ .root_module = mod })` e o do `exe.root_module`.
3. **Target e otimização.** O `standardTargetOptions` gera o `-Dtarget`, e o `standardOptimizeOption` gera o `-Doptimize`. Repare que o módulo público não recebe `optimize`, e o do executável recebe.
4. **O `build.zig.zon`.** O `.name`, o `.fingerprint` (identidade do pacote, nunca muda), o `.minimum_zig_version` (ADR 0003), as `.dependencies` com `.url` e `.hash` (o `zig fetch --save` preenche) e o `.paths`, que define o que entra no hash.

**Exercício sugerido, fora do repositório:** um `build.zig` escrito do zero, com uma biblioteca, um executável que a importa e um passo `test` que roda os dois.

**Condição para passar a `aprendendo`:** o autor decidir puxar a dívida. A mudança é um ADR curto mais as entradas no `dominio.json`.
