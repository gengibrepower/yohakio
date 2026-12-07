# Domínio por área

O assistente só escreve o que o autor já saberia escrever ([ADR 0002](adr/0002-dominio-por-area.md)). Os estados, a promoção e o rebaixamento estão no ADR.

**A fonte da verdade é o [`dominio.json`](dominio.json).** A tabela abaixo é uma cópia para leitura; se divergir, vale o JSON.

## Como o caminho é resolvido

- `caminho` é um prefixo de pasta (termina em `/`) ou um arquivo. Vence a entrada mais específica.
- Um caminho dentro de `areaFechada` sem entrada conta como `aprendendo`. Fora dela, é livre.
- Se o JSON estiver ausente ou inválido, toda escrita no repositório fica bloqueada, exceto no próprio JSON.

## Como mudar um estado

Um ADR curto mais a mudança no `dominio.json`, com o número do ADR novo em `adr`. É um commit importante e pede permissão (ADR 0001).

## Estado atual

**Área fechada:** `src/`

| Caminho | Estado | ADR |
|---|---|---|
| `.claude/` | `fora-do-objetivo` | [0002](adr/0002-dominio-por-area.md) |
| `build.zig`, `build.zig.zon` | `divida` | [0005](adr/0005-build-em-divida.md) |
