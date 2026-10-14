# Execução de plano multi-parte

Use esta referência quando o plano for uma pasta com `00-indice.md` e partes numeradas. A thread principal é a **orquestradora**: lê o índice para absorver objetivo, Design de Origem, ordem, dependências e o nível de cada parte, e despacha cada parte a um subagente. Não carregue partes futuras no contexto.

## Orquestração

Toda parte é executada por um **subagente novo, em contexto limpo** — nunca um que herde o contexto da thread, pois isso anula o ganho que justifica a delegação. Selecione a primeira parte pendente cujas dependências estejam concluídas e despache-a com os caminhos do arquivo da parte e do índice. O subagente executa todos os passos, marca os checkboxes e roda as verificações.

A thread principal fica magra: lê só o índice, o arquivo da parte e as evidências devolvidas. Não abre os arquivos de código da parte nem repete as verificações — confere a evidência contra o que a parte exige.

Quando a plataforma permitir escolher o modelo do subagente, declare-o pela coluna `Nível` do índice: `mecânico` → o modelo mais rápido disponível; `padrão` → o da sessão; `raciocínio` → o mais capaz disponível. Plano antigo com coluna `Delegável` é executado do mesmo jeito: toda parte é despachada, `sim`/`não` não muda isso, e o sufixo `nível:` vale como nível (sem ele, `padrão`).

Sem subagente disponível — a plataforma não oferece a ferramenta, ou esta skill já roda dentro de um subagente que não pode despachar outro — a própria thread lê a parte por completo e a executa passo a passo pelo fluxo do `SKILL.md`. Delegação é otimização, nunca requisito.

## Conferência e checkpoint

Confira as evidências retornadas contra as verificações da parte antes de marcar seu status no índice. Checkbox marcado sem evidência confirmada não vale. Cada arquivo da tabela Arquitetura/Escopo da parte precisa aparecer no diff — arquivo listado e não tocado é pendência, por mais limpo que o resto esteja. Só então marque a parte como concluída no `00-indice.md` e execute o checkpoint final: commit e resumo curto do que ficou pronto.

## Contrato de retorno do subagente

O subagente escreve as evidências no próprio arquivo da parte, sob `## Evidências` (comando, saída resumida, commit), e responde em até 15 linhas com um destes status: `CONCLUÍDA`, `CONCLUÍDA_COM_RESSALVAS` (trabalho feito, dúvida registrada), `BLOQUEADA` (o que travou, o que tentou), `FALTA_CONTEXTO` (o que precisa). A resposta inclui os itens de validação manual que a parte deixa para o usuário. Ele não despacha subagentes — nem ajudante, nem revisor; a revisão vem da thread.

O subagente não fala com o usuário. Diante de uma condição de parada do passo 4 do `SKILL.md` (irreversível, credencial, efeito fora do repositório, contradição com o Design de Origem, plano-chute), ele não executa o passo e devolve `BLOQUEADA` com a pergunta pronta; a thread resolve com o usuário — ou, se não for uma parada real, registra a Decisão — e redespacha.

Diante de `BLOQUEADA`: dê contexto e redespache; se for raciocínio, modelo mais capaz; se for tamanho, divida a parte; se for o plano, registre a Decisão e redespache com ela.

Decisões tomadas durante partes delegadas vivem no `00-indice.md`, sob `## Decisões durante a execução`, ao lado do Design de Origem — não em cada parte.

## Avanço e encerramento

Não pergunte se deve continuar. Após o checkpoint, siga para a próxima parte pendente com dependências satisfeitas, despachando cada uma até a última. Só pare por bloqueio real: verificação sem solução no escopo, dependência externa ausente ou correção que mudaria o Design de Origem.

Depois da última parte, despache a atualização de flows (passo 6) também a um subagente novo, com o caminho do índice, a lista de partes e o `git diff --stat` desde a base; ele devolve os flows tocados.

Se o usuário pedir explicitamente apenas uma parte (por exemplo, "execute a parte 2"), conclua essa parte e pare.
