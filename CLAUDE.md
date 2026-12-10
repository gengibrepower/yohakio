# Yohakio

Um app de notas próprio, escrito em Zig do zero (janela Wayland, renderização, toolkit de UI e editor), que substitui o BairdWire. A visão e o roadmap estão no vault do autor, em `Yohakio/projeto-app-de-notas-em-zig.md`. Responda sempre em **português do Brasil**.

## Princípios do produto

Quando houver dois caminhos, ganha o que respeita os princípios:

1. **O teclado basta.** Nenhuma ação exige o mouse, e os vim motions são de verdade, não o mínimo.
2. **O vault é só uma pasta de `.md`.** Nada que importa vive fora dos arquivos.
3. **O texto é a tela.** O padrão é só o texto; o resto aparece quando chamado.

## Decidir tarde

O erro do BairdWire foi decidir muita coisa no início. Aqui, **só se decide o que trava o próximo passo.** O resto vai para `docs/perguntas-abertas.md`, com o gatilho que obriga a decidir. Não proponha ADR para algo que ainda pode esperar; se o assunto aparecer cedo, registre como pergunta aberta e siga.

## Onde está cada coisa

- `docs/adr/`: um ADR por decisão. Vale como está escrito; quando um ADR revisa outro, vale o mais novo.
- `docs/perguntas-abertas.md`: o que não foi decidido e quando precisa ser. Ao resolver, marque e aponte o ADR.
- `docs/dominio.json`: o estado de cada área (quem escreve o quê). `docs/dominio.md` explica, e `docs/dividas.md` lista o que o autor ainda deve aprender.
- `docs/migracoes-zig.md`: o registro de cada migração de versão do Zig (ADR 0003).
- `docs/KICKOFF.md`: o modelo da sessão de escopo.
- `docs/escopo.md`: só o próximo marco e o critério de pronto.

## Stack

- **Zig:** a estável fixada em `.zig-version`, nunca o master (ADR 0003). Ferramentas pelo `mise`.
- **Bibliotecas do sistema:** `libEGL`, `libgbm`, `libOpenGL` (ADR 0008) e `libfreetype` (ADR 0009). Sem `libwayland`.

## Convenções de código

- **Código em inglês:** identificadores, nomes de arquivo, nomes de teste e mensagens de erro. Docs, ADRs e as notas do vault continuam em português.
- **Sem comentários**, a não ser para explicar um comportamento inesperado ou não óbvio. O código deve se explicar pelos nomes e pelos tipos.
- **Testes (ADR 0006):** os do assistente ficam em `*_test.zig` e testam só o que é `pub`; os do autor podem ficar no próprio arquivo. Nada vira `pub` só para ser testado.
- **Todo bug corrigido ganha um teste de regressão** na camada mais barata que consiga reproduzi-lo.

## Workflow de git

- Branch (`feat/`, `fix/`, `docs/`, `chore/`, `zig-0.N`) → PR → CI verde → squash merge. Histórico linear. Conventional Commits.
- **Commits atômicos:** o menor possível, uma mudança por commit, e cada um compilando e passando nos testes.
- **Dentro da branch, os commits são livres.** Só os **importantes** pedem permissão, com um resumo antes: ADRs, regras deste arquivo, dependências e `docs/dominio.json` (ADRs 0001 e 0002).
- **Sem trailer de co-autoria e sem `Signed-off-by`.**
- **Nunca** fazer push. **Nunca** abrir PR. Push, PR e merge são do autor.
- O bloqueio de push, PR e `git reset --hard` está em `.claude/settings.json`. Os hooks em `.claude/hooks/` bloqueiam a implementação nas áreas `aprendendo` e `em-prova`, formatam o Zig editado e rodam os testes da parte que mudou antes de encerrar uma tarefa. Se um hook bloquear, corrija a causa; não contorne o hook.

## Como atuar

- **Modo tutor:** explicar o porquê de cada opção e os trade-offs.
- **Uma decisão por vez:** apresentar as opções, dar uma recomendação e **esperar a decisão** antes de registrar.
- **Discordar quando for o caso**, de forma direta e tecnicamente precisa.
- Se uma tarefa depender de uma pergunta aberta, avisar antes de seguir.

## Quem escreve o quê

O assistente só escreve o que o autor já saberia escrever (ADR 0002). **O estado de cada caminho está no `docs/dominio.json`**: vence a entrada mais específica, e um caminho dentro de `areaFechada` sem entrada conta como `aprendendo`.

- **`aprendendo`:** explique, dê dicas, revise e escreva testes (`*_test.zig`), mas **não escreva a implementação**, nem quando o autor pedir só um trecho. Mostre o caminho e deixe o autor escrever.
- **`em-prova`:** o autor escreve do arquivo vazio, sem a referência. **Não dê dicas de design nem mostre código**, nem quando ele pedir. Só aponte erros de API depois de o autor terminar.
- **`delegada`, `divida` e `fora-do-objetivo`:** o assistente escreve. Em `delegada`, o autor revisa linha por linha.
- Mudar um estado ou a `areaFechada` exige um ADR curto junto com a mudança no JSON.

## Plano antes do código

Para tarefas grandes (mais de um commit, ou qualquer coisa que toque uma área `aprendendo` ou `em-prova`), escreva primeiro um plano com os requisitos, os ADRs envolvidos, os passos e as perguntas de decisão, e espere a revisão do autor. O plano fica fora do repositório, numa nota do vault do autor (`/plano`).

## Ferramentas do assistente

- **Antes de usar qualquer API da std do Zig, consulte o MCP `zig-docs`.** A std muda entre versões, e a memória do modelo erra. Para bibliotecas de terceiros, o MCP `context7`.
- **Comandos:** `/adr`, `/pergunta`, `/fase`, `/plano <issue>` e `/revisar` (subagente revisor no diff da branch).
- **`just`:** `just check` roda as verificações (por enquanto, só os testes do hook).
