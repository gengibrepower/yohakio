import { readFileSync } from "node:fs";
import { join } from "node:path";

export const ESTADOS = ["aprendendo", "em-prova", "delegada", "divida", "fora-do-objetivo"];
export const ARQUIVO = "docs/dominio.json";
const BLOQUEADOS = ["aprendendo", "em-prova"];

export function lerDominio(raiz) {
  try {
    const dominio = JSON.parse(readFileSync(join(raiz, ARQUIVO), "utf8"));
    const valido =
      typeof dominio?.areaFechada === "string" &&
      dominio.areaFechada.endsWith("/") &&
      Array.isArray(dominio.regras) &&
      dominio.regras.every((r) => typeof r?.caminho === "string" && r.caminho !== "" && ESTADOS.includes(r.estado));
    return valido ? dominio : null;
  } catch {
    return null;
  }
}

const cobre = (regra, caminho) =>
  regra.caminho.endsWith("/") ? caminho.startsWith(regra.caminho) : caminho === regra.caminho;

// caminho relativo à raiz do repositório; dominio null = dominio.json ausente ou inválido
export function decidir(caminho, dominio) {
  if (caminho.startsWith("../")) return { permitir: true };
  if (dominio === null) {
    // sem o JSON não se sabe qual é a área fechada, então fecha tudo menos o próprio JSON
    return caminho === ARQUIVO
      ? { permitir: true }
      : {
          permitir: false,
          motivo: `${ARQUIVO} está ausente ou inválido, então toda escrita no repositório fica bloqueada, exceto nele (ADR 0002). Corrija o JSON antes de continuar.`,
        };
  }

  const fechada = caminho.startsWith(dominio.areaFechada);
  const regra = dominio.regras
    .filter((r) => cobre(r, caminho))
    .reduce((maior, r) => (maior && maior.caminho.length >= r.caminho.length ? maior : r), null);
  const estado = regra?.estado ?? (fechada ? "aprendendo" : null);
  if (!BLOQUEADOS.includes(estado) || caminho.endsWith("_test.zig")) return { permitir: true, estado };

  const adr = regra?.adr ?? "0002";
  const origem = regra
    ? `está em \`${estado}\` (ADR ${adr})`
    : `não está em ${ARQUIVO} e conta como \`aprendendo\` (ADR 0002)`;
  const regraDoEstado =
    estado === "em-prova"
      ? "O autor escreve sozinho, do arquivo vazio: não escreva código nem sugira design; só aponte erros de API depois de o autor terminar."
      : "Explique, revise ou escreva testes em *_test.zig, mas não escreva a implementação, nem um trecho.";
  return { permitir: false, estado, motivo: `${caminho} ${origem}. ${regraDoEstado}` };
}
