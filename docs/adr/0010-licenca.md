# ADR 0010 — Licença: AGPLv3-or-later

**Status:** aceito
**Data:** 2026-12-07
**Revisado pelo ADR 0011:** os arquivos de terceiros em `protocol/` mantêm a própria licença.

## Contexto

O repositório vai ser público, e a série no YouTube mostra o código (ADR 0004, V2 pede `LICENSE` antes do primeiro vídeo). Sem licença, o código pode ser lido, mas não reutilizado.

O roadmap prevê, depois do primeiro ano, um servidor self-hosted de edição colaborativa. Na GPL, rodar o código num servidor para outras pessoas não conta como distribuir, então um fork do servidor oferecido como serviço não precisaria publicar as mudanças.

As dependências decididas até aqui são compatíveis com a GPLv3: o FreeType pela licença FTL (ele tem licença dupla, FTL ou GPLv2), e o Mesa e o GLVND, que são MIT.

## Opções consideradas

- **MIT ou Apache-2.0:** máxima adoção, mas qualquer um pode fechar um fork.
- **GPLv3:** cobre o app desktop, mas deixa a brecha do servidor.
- **AGPLv3:** a GPLv3 mais a cláusula de rede (seção 13): quem oferece uma versão modificada pela rede tem que oferecer o código aos usuários dela.
- **"Only" ou "or-later":** o `-only` prende a esta versão; o `-or-later` permite usar uma versão futura publicada pela FSF.

## Decisão

O Yohakio é licenciado sob a **AGPL-3.0-or-later**. O texto integral fica no `LICENSE` da raiz, que vale para o repositório inteiro. Não há cabeçalho SPDX por arquivo, porque a convenção do `CLAUDE.md` não prevê comentários desse tipo.

## Consequências

- O app e o futuro servidor de colaboração ficam cobertos pela mesma licença, sem brecha do servidor.
- A V2 do ADR 0004 tem o `LICENSE`, e faltam ainda os outros arquivos.
- Plugins que rodam dentro do processo do app tendem a precisar de licença compatível com a AGPL. Isso se decide quando a API de plugins existir.
- Fica mais difícil: enquanto o autor for o único dono do código, ele pode trocar de licença quando quiser. Depois da primeira contribuição de terceiros aceita sem acordo de cessão (CLA), trocar de licença exige a concordância de cada contribuidor. Se isso importar, o `CONTRIBUTING` da V2 precisa tratar do assunto antes de aceitar a primeira contribuição.
