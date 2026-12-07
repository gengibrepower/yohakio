import { execFileSync } from "node:child_process";
import { entrada, raiz } from "./entrada.mjs";

const arquivo = entrada.tool_input?.file_path;
if (!arquivo?.endsWith(".zig")) process.exit(0);

try {
  execFileSync("mise", ["exec", "--", "zig", "fmt", arquivo], { cwd: raiz, stdio: ["ignore", "ignore", "pipe"] });
} catch (erro) {
  process.stderr.write(`zig fmt ${arquivo}: ${erro.stderr ?? erro.message}\n`);
}
