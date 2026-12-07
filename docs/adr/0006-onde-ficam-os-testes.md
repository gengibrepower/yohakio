# ADR 0006 — Onde ficam os testes

**Status:** aceito
**Data:** 2026-12-07
**Resolve:** P5

## Contexto

O idioma do Zig, e o padrão do `zig init`, é o bloco `test` no mesmo arquivo do código. Mas numa área `aprendendo` o hook bloqueia o arquivo inteiro e só libera `*_test.zig` (ADR 0002), e escrever testes é justamente o papel do assistente nesse estado.

## Opções consideradas

- **Só no mesmo arquivo:** idiomático e enxerga o privado, mas o assistente não consegue escrever testes em área `aprendendo` sem um hook que entenda blocos `test`, o que é frágil.
- **Só em `*_test.zig`:**  "attribution": { "commit": "", "pr": "" }, funciona com o hook, mas só enxerga o que é `pub` e tira do autor os testes do interno.
- **Híbrido.**

## Decisão

- Os testes **do assistente** ficam em `*_test.zig`, ao lado do arquivo testado, e testam o contrato público.
- Os testes **do autor** ficam onde ele quiser, inclusive em blocos `test` no próprio arquivo, testando o interno.
- O build descobre os `*_test.zig` (ADR 0005: é do assistente) quando o primeiro existir.
- Nada se torna `pub` só para ser testado por um `*_test.zig`.

## Consequências

- O hook não muda, e o lugar do teste diz quem o escreveu.
- Fica mais difícil: os testes de um módulo ficam em dois lugares.
