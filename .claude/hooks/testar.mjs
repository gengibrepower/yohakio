import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { decidir, lerDominio } from "./dominio.mjs";
import { entrada, raiz } from "./entrada.mjs";

if (entrada.stop_hook_active) process.exit(0);

const git = (...args) => execFileSync("git", args, { cwd: raiz, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] });
const linhas = (texto) => texto.split("\n").filter(Boolean);
let base = null;
try {
  base = git("merge-base", "HEAD", "main").trim();
} catch {}
// sem a main (repositório sem commits), tudo o que existe conta como mudado
const mudados = [
  ...linhas(base ? git("diff", "--name-only", base) : git("ls-files")),
  ...linhas(git("ls-files", "--others", "--exclude-standard")),
];

// a reescrita do autor fica vermelha de propósito e o assistente não pode corrigi-la (ADR 0002)
const dominio = lerDominio(raiz);
const areaDoAutor = (f) => !decidir(f, dominio).permitir;
const mexeuNoZig =
  existsSync(`${raiz}/build.zig`) &&
  mudados.some((f) => /(\.zig|\.zig\.zon|^\.zig-version|^mise\.toml)$/.test(f) && !areaDoAutor(f));
const mexeuNosHooks = mudados.some((f) => /^(\.claude\/hooks\/|docs\/dominio\.json$)/.test(f));

const falhas = [];
const rodar = (nome, cmd, args) => {
  try {
    execFileSync(cmd, args, { cwd: raiz, encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] });
  } catch (erro) {
    const saida = `${erro.stdout ?? ""}${erro.stderr ?? ""}`.trim().split("\n").slice(-40).join("\n");
    falhas.push(`## ${nome}\n${saida}`);
  }
};

if (mexeuNoZig) rodar("zig build test", "mise", ["exec", "--", "zig", "build", "test"]);
if (mexeuNosHooks) rodar("testes do hook", "node", ["--test", ".claude/hooks/dominio.test.mjs"]);

if (falhas.length > 0) {
  process.stdout.write(
    JSON.stringify({
      decision: "block",
      reason: `Os testes da parte que mudou falharam. Corrija antes de encerrar:\n\n${falhas.join("\n\n")}`,
    }),
  );
}
