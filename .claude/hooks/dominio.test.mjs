import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";
import { decidir, ESTADOS, lerDominio } from "./dominio.mjs";

const aqui = dirname(fileURLToPath(import.meta.url));
const raizDoRepo = join(aqui, "../..");

const dominio = {
  areaFechada: "src/",
  regras: [
    { caminho: "src/core/", estado: "aprendendo", adr: "0002" },
    { caminho: "src/core/sdp.zig", estado: "delegada", adr: "0050" },
    { caminho: "src/core/rtp/", estado: "em-prova", adr: "0051" },
    { caminho: "build/", estado: "divida", adr: "0002" },
    { caminho: "client/", estado: "fora-do-objetivo", adr: "0002" },
  ],
};

const repoTemporario = (conteudo) => {
  const raiz = mkdtempSync(join(tmpdir(), "dominio-"));
  mkdirSync(join(raiz, "docs"));
  if (conteudo !== undefined) writeFileSync(join(raiz, "docs/dominio.json"), conteudo);
  return raiz;
};

test("o docs/dominio.json do repositório é válido", () => {
  assert.notEqual(lerDominio(raizDoRepo), null);
});

test("os cinco estados", () => {
  assert.deepEqual(ESTADOS, ["aprendendo", "em-prova", "delegada", "divida", "fora-do-objetivo"]);
  assert.equal(decidir("src/core/node.zig", dominio).permitir, false);
  assert.equal(decidir("src/core/rtp/parser.zig", dominio).permitir, false);
  assert.equal(decidir("src/core/sdp.zig", dominio).permitir, true);
  assert.equal(decidir("build/mbedtls.zig", dominio).permitir, true);
  assert.equal(decidir("client/src/App.svelte", dominio).permitir, true);
});

test("o caminho mais específico vence, nos dois sentidos", () => {
  assert.equal(decidir("src/core/sdp.zig", dominio).estado, "delegada");
  assert.equal(decidir("src/core/rtp/parser.zig", dominio).estado, "em-prova");
  const invertido = { ...dominio, regras: [...dominio.regras].reverse() };
  assert.equal(decidir("src/core/sdp.zig", invertido).estado, "delegada");
});

test("um arquivo não cobre outro com o mesmo prefixo", () => {
  assert.equal(decidir("src/core/sdp.zig.bak", dominio).estado, "aprendendo");
});

test("*_test.zig é liberado em aprendendo e em-prova", () => {
  assert.equal(decidir("src/core/node_test.zig", dominio).permitir, true);
  assert.equal(decidir("src/core/rtp/parser_test.zig", dominio).permitir, true);
});

test("caminho não coberto na área fechada conta como aprendendo", () => {
  const d = decidir("src/novo.zig", dominio);
  assert.equal(d.permitir, false);
  assert.equal(d.estado, "aprendendo");
  assert.match(d.motivo, /não está em docs\/dominio\.json/);
});

test("a área fechada vem do JSON", () => {
  const outra = { areaFechada: "lib/", regras: [] };
  assert.equal(decidir("lib/x.zig", outra).permitir, false);
  assert.equal(decidir("src/x.zig", outra).permitir, true);
});

test("caminho não coberto fora da área fechada é livre", () => {
  assert.equal(decidir("README.md", dominio).permitir, true);
});

test("a mensagem cita o estado e o ADR, e em-prova proíbe sugerir design", () => {
  const aprendendo = decidir("src/core/node.zig", dominio).motivo;
  assert.match(aprendendo, /`aprendendo` \(ADR 0002\)/);
  assert.match(aprendendo, /não escreva a implementação/);
  const emProva = decidir("src/core/rtp/parser.zig", dominio).motivo;
  assert.match(emProva, /`em-prova` \(ADR 0051\)/);
  assert.match(emProva, /nem sugira design/);
});

test("JSON ausente ou inválido bloqueia o repositório todo, menos o próprio JSON e fora dele", () => {
  for (const conteudo of [
    undefined,
    "{",
    "[]",
    '{"regras":[]}',
    '{"areaFechada":"src","regras":[]}',
    '{"areaFechada":"src/","regras":[{"caminho":"src/","estado":"livre"}]}',
    '{"areaFechada":"src/","regras":[{"estado":"divida"}]}',
  ]) {
    const d = lerDominio(repoTemporario(conteudo));
    assert.equal(d, null, String(conteudo));
    assert.equal(decidir("src/core/node_test.zig", d).permitir, false);
    assert.match(decidir("README.md", d).motivo, /ausente ou inválido/);
    assert.equal(decidir("docs/dominio.json", d).permitir, true);
    assert.equal(decidir("../fora.md", d).permitir, true);
  }
});

test("o hook do Claude Code sai com 2 ao bloquear e 0 ao liberar", () => {
  const raiz = repoTemporario(JSON.stringify(dominio));
  const rodar = (arquivo) =>
    spawnSync(process.execPath, [join(aqui, "area-do-autor.mjs")], {
      input: JSON.stringify({ cwd: raiz, tool_input: { file_path: join(raiz, arquivo) } }),
      env: { ...process.env, CLAUDE_PROJECT_DIR: raiz },
      encoding: "utf8",
    });
  const bloqueado = rodar("src/core/node.zig");
  assert.equal(bloqueado.status, 2);
  assert.match(bloqueado.stderr, /aprendendo/);
  assert.equal(rodar("build/mbedtls.zig").status, 0);
});
