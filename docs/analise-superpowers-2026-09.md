# O que trazer do Superpowers 6.x para o Brain Flows

> **Base da análise:** `superpowers-main` na versão **6.3.0** (2026-08-12) contra `brain-flows` **2.1.0** (2026-09-10).
> **Critério:** só entra sugestão que respeite a tese do Brain Flows — dieta de contexto, uma regra num único lugar canônico, paridade Claude Code ↔ Codex, verificação sem rodar o app, plano como memória compartilhada. O que o Superpowers faz por força bruta (subagente por tarefa, servidor visual, bootstrap coercitivo) fica de fora ou vira versão enxuta.

---

## 1. Resumo executivo

O Superpowers 6.x mudou pouco a *forma* das skills e muito a *mecânica de execução*. As novidades relevantes estão quase todas em `subagent-driven-development` (SDD), `writing-plans` e `brainstorming`, e várias delas vêm com evidência medida em sessões reais — o que muda o peso da sugestão.

As oito mudanças de maior retorno para o Brain Flows, em ordem de prioridade:

| # | Sugestão | Skill | Prioridade | Custo de contexto |
|---|---|---|---|---|
| S13 | **Decisões registradas em vez de paradas** — formato `Decisão: o quê — por quê — custo se errada`, quatro classes de parada, lista exaustiva no relatório final | `executing-plan`, agentes | Alta | ~10 linhas |
| S14 | **Contrato do revisor independente** — recebe arquivos (diff em arquivo, não colado), somente-leitura, não confia no relato, veredito "⚠️ não verificável pelo diff", tripwire contra pré-julgamento | `executing-plan/completion-review.md` | Alta | ~12 linhas no reference |
| S15 | **Re-verificação escopada com teto** após corrigir achados — não uma revisão completa nova; 2 rodadas, depois adjudicar com Decisão registrada | `executing-plan` | Alta | ~5 linhas |
| S4/S6 | **Restrições globais** no Handoff e no plano — valores exatos, pisos de versão, nomes/textos que amarram todas as fases | `brainstorming`, `writing-plan` | Alta | ~4 linhas |
| S16 | **Contrato de retorno do subagente de parte** — status fixo, evidências no próprio arquivo da parte, retorno ≤ 15 linhas, escada de bloqueio, sem subagentes próprios | `multi-part-execution.md` | Média-Alta | ~8 linhas |
| S11 | **Baseline + BASE antes do primeiro checkbox** — análise/testes existentes rodam antes de mudar código; commit-base registrado para a revisão final ter range exato | `executing-plan` | Média | ~4 linhas |
| S7 | **Contratos entre fases** (`consome` / `produz` com assinatura) em plano de 3+ fases; auditoria checa divergência de nomes/tipos entre fases | `plan-template.md`, `plan-antipatterns.md` | Média | ~5 linhas |
| S9 | **Qualidade de teste no Template B** — nomear a quebra que o teste pega, valor esperado literal, nada de asserção sobre mock, checagem de mutação | `plan-template.md` | Média | ~6 linhas |

Estimativa somada de todas as sugestões aceitas: **+2,5 a +3,5 KB** no caminho feliz (hoje 34.015 bytes; limite auto-imposto de 40.000).

Duas confirmações importantes que **não exigem mudança**: o Superpowers mediu (v5.0.6) que revisar spec/plano por subagente dobrava o tempo sem ganho de qualidade e voltou à autorrevisão inline — exatamente o modelo de rubricas do Brain Flows; e a campanha de compressão da v6.2 corta as mesmas seções de "venda" que o Brain Flows já não tem.

---

## 2. O que mudou no Superpowers desde a 6.0 (mapa rápido)

| Versão | Mudança | Relevância para o Brain Flows |
|---|---|---|
| 6.0.0 | SDD reescrito: um revisor por tarefa com dois vereditos, diff entregue como **arquivo** (`review-package`), briefing da tarefa como arquivo (`task-brief`), **modelo obrigatório em todo despacho**, revisor somente-leitura e cético do relato, ledger de progresso, revisão final única no modelo mais capaz | Alta — vários itens transplantáveis sem o SDD |
| 6.0.0 | `writing-plans`: bloco **Global Constraints**, bloco **Interfaces** por tarefa, **right-sizing** de tarefa | Alta |
| 6.0.0 | Vocabulário neutro entre harnesses ("despache um subagente", "seu arquivo de instruções") | Já é a prática do Brain Flows |
| 6.1.0 | Bootstrap comprimido; Codex **deixa de ter hook** de SessionStart porque aciona skills nativamente | Confirma a decisão do Brain Flows 2.0.0 de não usar hooks |
| 6.2.0 | Workspace do SDD por plano; **fix loop resume-o-implementador** + re-review escopado + disjuntor de 5 rodadas; `writing-good-tests.md` (catálogo positivo de testes honestos); campanha de compressão | Alta (loop e testes), confirma direção (compressão) |
| 6.3.0 | Brainstorming com **três caminhos** (spike / bounded / architectural) e catraca de uma via; controlador **decide em vez de travar** (rulings) — só destrutivo/irreversível para o humano; scan de conflitos do plano vira **tabela registrada**; **lote de tarefas pequenas** num despacho; implementador/revisor **não despacham subagentes**; plano carrega ponteiro `Spec:`; remoção de worktree nunca usa `--force` | Alta (rulings, três caminhos), média (scan, lote), baixa (worktree) |

Evidências citadas pelo próprio Superpowers que justificam as prioridades acima:

- Uma sessão doada ficou **quase nove horas** parada numa pergunta que o controlador poderia ter decidido (→ S13).
- Um piso de versão (`go 1.26.1`) foi violado porque nenhum controlador colou as restrições do spec no despacho (→ S4/S6).
- Re-despachar sequências inteiras de tarefas já concluídas após compactação foi "a falha mais cara observada" (o Brain Flows já se protege com o plano como fonte de verdade — nada a fazer, mas S11 fecha o range do diff).
- Despachos com **42k caracteres** dos quais 99% eram histórico colado (→ S14/S16: entregar arquivos, não texto).
- Modelo omitido no despacho herda o mais caro da sessão: uma execução colocou **26 revisores no tier máximo** (→ S8).
- Cada revisor que um implementador criou por conta própria **duplicou** a revisão que o controlador já ia despachar (→ S16).

---

## 3. Sugestões por skill

Cada sugestão traz: o que o Superpowers faz, o que o Brain Flows tem hoje, a proposta concreta (com texto sugerido no estilo das skills) e onde ela mora para não repetir regra.

### 3.1 `brainstorming`

#### S1 — Terceiro resultado da Fase 0: **spike** (pergunta de viabilidade)

**Superpowers:** classifica todo pedido em *spike* / *bounded* / *architectural*. Spike é "dá para…?", "é possível…?", "quick and dirty serve" — a saída é uma **resposta**, não código que fica. Anuncia a classificação em voz alta para o usuário poder corrigir.

**Brain Flows hoje:** Fase 0 é binária — vale brainstorming ou é mecânico. Pergunta de viabilidade cai no fluxo completo (tabela de opções, design) ou é dispensada como mecânica; nenhum dos dois encaixa.

**Proposta** (Fase 0, +4 linhas):

```markdown
Se o pedido for uma **pergunta de viabilidade** ("dá para…?", "é possível…?"), a saída é uma
resposta, não um design: diga em 2–3 linhas o que vai investigar, investigue pelo caminho mais
barato que ainda responda com precisão e devolva uma recomendação. Código produzido nesse
caminho é descartável e sai rotulado como tal — mantê-lo é um pedido novo, que volta à Fase 0.
```

Os caminhos *bounded* e *architectural* já existem no Brain Flows sob outros nomes (mudança pequena que segue direto vs. handoff → `writing-plan`), não precisam de renomeação.

#### S2 — Catraca de uma via, explícita

**Superpowers:** "complexidade oculta descoberta no meio da tarefa sobe de caminho; nada desce". Também: "aprovaram o spike, logo a mudança seguinte está aprovada" é sinal vermelho.

**Brain Flows hoje:** Fase 0 já diz "Se surgir qualquer escolha com impacto observável, volte ao fluxo completo". Falta a metade "nunca desce" e a regra vale só no brainstorming — em `executing-plan` o equivalente é o tratamento de drift (passo 2), que só cita contradição com a Decisão aprovada.

**Proposta:** uma frase na Fase 0 ("A classificação só sobe: complexidade descoberta no meio leva ao fluxo completo; nada volta a mecânico") e uma no passo 4 de `executing-plan` ("Escolha de design que aparece durante uma tarefa não é drift pequeno — é decisão nova, tratada como S13").

#### S3 — Checagem de decomposição antes das perguntas

**Superpowers:** antes de refinar detalhes, avalia escopo: se o pedido descreve **subsistemas independentes** ("chat, storage, billing e analytics"), sinaliza na hora, decompõe em sub-projetos, e brainstorma só o primeiro — cada um ganha o próprio ciclo spec → plano → execução.

**Brain Flows hoje:** o escopo grande é absorvido pelo plano multi-parte (uma decisão de design, várias entregas). Isso serve quando há **um** design; não serve quando são **vários** designs independentes que só compartilham o pedido. Hoje nada impede que o brainstorming gaste as perguntas refinando o subsistema 3 antes de decidir se o 1 é o único que importa agora.

**Proposta** (Fase 1, +3 linhas, antes das perguntas de clarificação):

```markdown
Antes de perguntar detalhes, olhe o escopo: se o pedido descreve subsistemas independentes, diga
isso primeiro, proponha a ordem e trate só o primeiro nesta rodada — cada subsistema tem o
próprio ciclo brainstorming → plano → execução. Multi-parte (`writing-plan`) é para **um** design
com várias entregas, não para vários designs num pedido.
```

#### S4 — Campo **Restrições globais** no Handoff

**Superpowers:** `## Global Constraints` no cabeçalho do plano — pisos de versão, limites de dependência, regras de nome e texto, valores exatos, copiados **verbatim** do spec. Toda tarefa herda a seção; o revisor recebe o bloco como "lente de atenção". Motivação medida: um piso de versão foi violado porque a restrição vivia em prosa do spec e ninguém a colou no despacho.

**Brain Flows hoje:** o Handoff tem seis campos (decisão, alternativas, tipo, arquivos, expert, flows). Restrição transversal — "manter compatibilidade com API 24", "texto do botão é exatamente X", "não adicionar dependência nova" — só sobrevive se couber em "Decisão aprovada" ou nos bullets de Design; o `writing-plan` não tem onde recebê-la e o `executing-plan` não tem o que defender.

**Proposta:** sétimo campo no Handoff, omitido quando vazio:

```markdown
- **Restrições globais:** [valor exato, piso de versão, nome/texto obrigatório, dependência
  proibida — uma por linha, ou omitir a linha]
```

A rubrica `design-review.md`, dimensão 5 (Handoff derivável), passa a citar "sete campos" e ganha o falso positivo "Restrições globais ausentes é válido quando o design não impõe nenhuma".

#### S5 — Perguntas de múltipla escolha (ajuste fino)

**Superpowers:** "prefira múltipla escolha quando possível; uma pergunta por mensagem".

**Brain Flows hoje:** "uma pergunta de clarificação por vez, começando pela que mais altera o design" — já cobre a cadência, falta o formato. Acrescentar "de preferência com opções" à frase existente. Custo zero de linhas.

---

### 3.2 `writing-plan`

#### S6 — Seção **Restrições globais** no plano (par de S4)

**Proposta:** em `plan-template.md`, dentro de **Design de Origem** (curto, completo e `00-indice.md`), uma linha `- **Restrições globais:** [copiadas verbatim do Handoff, ou "nenhuma"]`. No `SKILL.md`, o passo 0 ganha "Restrições globais" na lista do que é copiado do Handoff. No `executing-plan`, o passo 2 (revisão crítica) confronta cada fase com as restrições e a revisão final (S14) as recebe como lente.

Mantém o lugar canônico único: a lista vive no Design de Origem; ninguém a repete por fase.

#### S7 — **Contratos entre fases** em plano de arquivo único

**Superpowers:** bloco `Interfaces:` por tarefa — `Consumes:` (o que usa de tarefas anteriores, assinatura exata) e `Produces:` (o que tarefas posteriores dependem — nomes, parâmetros, tipos). Justificativa: o implementador vê só a própria tarefa; a autorrevisão do plano checa **consistência de tipos** entre tarefas (`clearLayers()` na tarefa 3 vs `clearFullLayers()` na 7 é bug de plano). Medido: com Interfaces, uma rodada de correção onde o controle precisava de duas a quatro.

**Brain Flows hoje:** o critério 5 de delegação ("Contrato fechado no arquivo") exige isso **só** para partes delegáveis de plano multi-parte. Plano de arquivo único com 3–6 fases não tem onde declarar que a Fase 2 produz `UserRepository.findById(id: String): User?` que a Fase 4 consome — a retomabilidade (dimensão 5 da rubrica) depende disso quando outra sessão executa a partir da Fase 4.

**Proposta:**

1. `plan-template.md`, formato completo, logo abaixo do título de cada fase, opcional: `> **Contrato:** produz `Símbolo(assinatura)` · consome `Símbolo` da Fase N` — só quando uma fase produz o que outra consome.
2. `plan-antipatterns.md`: novo anti-padrão **P14 Contrato divergente** na dimensão Acionabilidade ("nome ou assinatura de um símbolo muda entre a fase que o produz e a que o consome"). A auditoria do passo 4.5 passa a comparar os contratos declarados.
3. `multi-part-plan.md`: o critério 5 passa a apontar para a mesma linha de contrato, em vez de descrever o conceito por conta própria.

#### S8 — Dimensionamento de fase e **nível sugerido** para partes delegáveis

**Superpowers (right-sizing):** "uma tarefa é a menor unidade que carrega o próprio ciclo de teste e vale o portão de um revisor; setup, configuração e docs entram na tarefa que precisa deles; divida só onde um revisor poderia reprovar uma e aprovar a vizinha". Medido: tarefas como "criar `.gitignore`" custam um despacho + revisão inteiros (~US$0,60–1,00 fixos).

**Superpowers (modelo):** "sempre declare o modelo ao despachar"; tier mais barato **só** quando o texto da tarefa já traz o código completo (transcrição); piso intermediário para revisores e para implementadores que trabalham de prosa; "contagem de turnos vence preço do token" — o modelo mais barato leva 2–3× mais turnos em trabalho multi-etapa e sai mais caro.

**Brain Flows hoje:** "3–7 passos por fase", P11 (fase de enchimento) e P12 (fatiamento por camada). Seleção de modelo por parte foi **deixada fora de escopo** na 1.9.0, não rejeitada. Os planos do Brain Flows descrevem ações com arquivo, não trazem código completo — logo, pela regra do Superpowers, o piso para uma parte delegada é o tier intermediário, nunca o mais barato.

**Proposta:**

1. Regra de qualidade em `writing-plan/SKILL.md` (substitui a frase "3–7 passos por fase"): "Uma fase é a menor unidade com verificação própria que vale um checkpoint — setup, configuração e documentação entram na fase que precisa deles; divida só onde uma fase poderia falhar sozinha."
2. `multi-part-plan.md`: a coluna `Delegável` ganha, quando `sim`, o sufixo `· nível: mecânico | padrão` — mecânico só se a parte for transcrição de contrato já fechado (S7) com verificação binária; padrão nos demais casos. `multi-part-execution.md`: "quando a plataforma permitir escolher o modelo do subagente, declare-o explicitamente conforme o nível da parte; modelo omitido herda o da sessão". Redação neutra, sem nomear modelo — respeita a convenção de não introduzir sintaxe de plataforma.

#### S9 — Qualidade de teste no Template B (de `writing-good-tests.md`)

**Superpowers:** o reference de TDD virou catálogo positivo com duas leis — *todo teste nomeia a quebra que pega* e *todo teste exercita a coisa real* — e fecha buracos nomeados: asserção-espelho (valor esperado calculado pelo próprio código sob teste), detector de mudança (`expect(MAX_RETRIES).toBe(5)`), asserção sobre a presença do mock, teste de texto de script/skill ("o observável é comportamento, nunca texto"), e uma **checagem de mutação** ao fechar o arquivo de teste.

**Brain Flows hoje:** Template B pede "caso de sucesso / erro / loading" e a verificação "falham pelos motivos certos"; P7 "Teste de fachada" reconhece o problema na auditoria. Não há orientação sobre **como** o teste prova algo — é a lacuna que deixa passar teste que passa sem testar.

**Proposta** (Template B em `plan-template.md`, +4 bullets; P7 em `plan-antipatterns.md` ganha os sintomas):

```markdown
> Cada teste nomeia a quebra que pega (ramo errado, efeito ausente, limite); valor esperado é
> literal ou fixture conferida à mão — nunca calculado pelo código sob teste; asserção sobre o
> mock não conta como teste; constante ou texto exato só se o comportamento depender deles.
- [ ] Verificação: mutação mental do código (constante errada, ramo trocado, retorno vazio) — pelo
  menos um teste falha para cada uma
```

A checagem de mutação entra como verificação da fase de implementação, não como fase nova.

#### S10 — Ponteiro para o design de origem: **não** adotar arquivo de spec

**Superpowers:** `Spec:` no cabeçalho do plano aponta para `docs/superpowers/specs/<data>-<tema>-design.md`; o SDD lê o spec e resolve conflitos do plano contra ele.

**Brain Flows hoje:** o Design de Origem é **embutido** no plano — auto-contido por construção. É a versão enxuta do mesmo objetivo; um arquivo de spec separado dobraria artefatos e reabriria a dependência entre documentos. Recomendação: manter como está e cobrir a lacuna real (restrições que se perdem entre design e plano) com S4/S6.

---

### 3.3 `executing-plan`

#### S11 — Baseline e BASE antes do primeiro checkbox

**Superpowers:** `using-git-worktrees` roda a suíte antes de qualquer mudança ("baseline sujo torna toda falha posterior ambígua"); `finishing-a-development-branch` roda de novo antes do menu. O SDD registra `BASE=$(git rev-parse HEAD)` antes de cada despacho e proíbe `HEAD~1` como base de diff — trunca tarefas com mais de um commit.

**Brain Flows hoje:** o passo 2 revisa o plano contra o repositório, mas não estabelece o estado verde inicial; a revisão final (passo 7) recebe "o `git diff`" sem range definido.

**Proposta** (passo 2, +3 linhas):

```markdown
Antes do primeiro checkbox, rode a análise estática e a suíte existente do projeto (no harness,
sem subir o app) e registre o resultado e `git rev-parse --short HEAD` no cabeçalho do plano
(`> **Base da execução:** abc1234 — análise limpa, 42/42 testes`). Baseline vermelho não é seu
para corrigir: relate e pergunte se segue — falha que já existia não pode virar achado da
revisão final. O commit-base é o início do range que a revisão final (passo 7) recebe.
```

#### S12 — Guarda de branch principal (baixa)

**Superpowers:** "nunca inicie implementação em `main`/`master` sem consentimento explícito".

**Brain Flows hoje:** git é do usuário (fora do agente autônomo). Uma linha no passo 2 basta: "Se estiver em `main`/`master`, pergunte uma vez se cria uma branch antes de começar — sem criar por conta própria." Custo: 1 linha. Prioridade baixa; a regra de "verificação nunca executa o app" já mostra que o Brain Flows delega ao usuário o que é dele.

#### S13 — **Decisões registradas em vez de paradas** (a mudança mais valiosa)

**Superpowers:** "Rulings, not stalls. Um plano em execução não espera um humano. Conflitos, ambiguidades, defeitos do plano — decida. Registre cada decisão como `Ruling: o que decidiu — por quê — o que custa se estiver errada` e continue. Uma decisão errada custa retrabalho que o humano vê e desfaz; uma sessão parada numa pergunta custa o dia inteiro e não compra nada." Só **quatro** coisas param: operação irreversível/destrutiva; ação sensível a segurança; efeito colateral fora do worktree que a norma manda perguntar (merge, push em branch compartilhada, publicar); plano tão quebrado que todo caminho é chute. No fim, **todas** as decisões vão para o relatório sob "Rulings I made" — "uma decisão que morre com o workspace foi tomada em segredo".

**Brain Flows hoje:** passo 4 manda **parar** por "falta de informação, autoridade, dependência externa ou mudança do design aprovado". "Falta de informação" cobre desde ambiguidade trivial (nome de arquivo, ordem de dois passos independentes) até decisão real — e o modelo, na dúvida, para. O passo 5 já pede registrar drift pequeno no plano; a rubrica E5 já reprova drift silencioso. O que falta é o **formato**, o **lugar** e a **fronteira** entre decidir e parar. Os agentes locais já dizem "Decisão documentada, não perguntada", sem formato.

**Proposta** — reescrever o parágrafo de parada do passo 4 e dar casa à decisão:

```markdown
Ambiguidade que a **Decisão aprovada** e as **Restrições globais** não contradizem é sua para
resolver: escolha, registre no plano sob `## Decisões durante a execução` como
`Decisão: o quê — por quê — custo se estiver errada` e siga. Pare somente por: operação
destrutiva ou irreversível; credencial, segredo ou permissão que você não tem; efeito fora do
repositório (push, publicação, merge, chamada externa com side effect); contradição com o
Design de Origem; ou plano em que todo caminho adiante é chute. Nunca troque verificação
indisponível por afirmação.
```

E em **Ao finalizar**: "Lista **exaustiva** das decisões registradas, na ordem, cada uma com o custo se estiver errada — é o único lugar em que elas chegam ao usuário." A rubrica `completion-review.md` cita a seção nova em E5/E7 (drift e ampliação passam a ser "decisão não registrada", não "decisão tomada"). Os dois agentes locais trocam "registrado com uma frase de justificativa" pelo formato de três partes e repassam a lista no corpo do PR.

Para o plano multi-parte a seção vive no `00-indice.md` (ao lado do Design de Origem), não em cada parte.

#### S14 — Contrato do revisor independente

**Superpowers** (task-reviewer-prompt.md + regras do controlador), o que difere do Brain Flows:

1. O revisor recebe **arquivos**: diff em arquivo (`git log --oneline` + `git diff --stat` + `git diff -U10 BASE..HEAD` redirecionados), o texto da tarefa e o relato do implementador. O diff nunca entra no contexto do controlador.
2. Revisão é **somente-leitura** no checkout (um revisor que fez `git checkout` orfanou commits).
3. Revisor **não despacha subagentes** — cada revisor extra duplicou a revisão já agendada.
4. **Não confia no relato**: afirmações e justificativas ("deixei sem abstração por YAGNI") são reivindicações, verificadas contra o diff; uma justificativa nunca rebaixa a severidade de um achado.
5. **Não reroda a suíte** para confirmar o relato — a evidência registrada é a evidência; roda teste só quando a leitura levanta dúvida específica, e então focado. Evidência ilegível se relê, não se regenera.
6. Veredito extra **"⚠️ não verificável pelo diff"** para requisito que mora em código não tocado — o controlador resolve com o contexto que o revisor não tem.
7. Todo achado com `arquivo:linha`; o relatório **começa** pelo veredito, sem preâmbulo.
8. **Tripwire contra pré-julgamento**: se o despacho contém "não sinalize", "no máximo menor", "o plano escolheu" — pare, você está poupando a si mesmo de uma rodada.
9. **Defeito exigido pelo plano** ainda é achado — rotulado "exigido pelo plano", severidade Importante; "o plano não avalia o próprio trabalho; o humano decide". (Medido: sob controlador barato, o portão de qualidade virou advocacia do plano — "sem asserção, conforme exigido" listado como ponto forte — e o defeito plantado passou em 4/5 execuções.)

**Brain Flows hoje:** passo 7 despacha "um revisor em contexto limpo com o caminho do plano, o `git diff` e os arquivos novos/não rastreados do escopo, e o caminho de `completion-review.md`". A rubrica julga a execução, não define o comportamento do revisor. "O `git diff`" lido literalmente é diff colado no despacho — o que o Superpowers mediu como o maior custo de revisor.

**Proposta:** nova seção **"Contrato do revisor"** em `completion-review.md` (o revisor já lê esse arquivo — é o lugar canônico), ~12 linhas, com os itens 2–9 como recipe positiva ("O relatório é: veredito por dimensão; achados com `arquivo:linha`; itens ⚠️; nada mais"). No `SKILL.md`, o passo 7 troca "o `git diff`" por "o **arquivo** de diff (`git log --oneline`, `git diff --stat` e `git diff -U10 <base>..HEAD` redirecionados para um único arquivo fora do repositório, ex.: o scratchpad da sessão) — o diff não entra no seu contexto" e acrescenta a tripwire do item 8 como uma linha. As Restrições globais (S6) vão no despacho como lente.

#### S15 — Re-verificação escopada com teto

**Superpowers:** o loop de correção era "repita até aprovado" — sem teto, e cada rodada era revisão completa nova, então um revisor não-determinístico achava coisa nova toda vez. Redesenho (6.2): quem corrige é o **mesmo** implementador (contexto intacto); a re-revisão é **escopada** aos achados + diff da correção, com veredito `ATENDIDO | NÃO ATENDIDO` por achado e "quebra nova no diff da correção"; achados fora do diff vão para o ledger, nunca estendem o loop; teto de 5 rodadas (3 retomadas, 2 despachos frescos em modelo mais capaz); ao estourar, o controlador **adjudica** cada achado aberto com ruling registrado e segue — para só se o achado for estrutural.

**Brain Flows hoje:** "a thread corrige os achados e só então declara conclusão" — sem re-verificação dos achados corrigidos, sem teto, e na parte delegada não diz quem corrige.

**Proposta** (passo 7, +5 linhas):

```markdown
Corrigido um achado, a re-verificação é **escopada**: só os achados abertos e o diff da correção,
com veredito por achado (atendido / não atendido) e quebra nova nesse diff — nunca uma revisão
completa de novo; achado fora do diff da correção entra como observação, não reabre o loop. Em
parte delegada, quem corrige é o mesmo subagente (retomado, ou redespachado com o arquivo da
parte + achados). Duas rodadas; na terceira, adjudique cada achado aberto com uma Decisão
registrada (S13) e siga — pare só se o achado contrariar o Design de Origem ou bloquear fase
posterior.
```

Teto de 2 em vez de 5: o Brain Flows corrige na thread na maioria dos casos (sem custo de despacho) e o achado que sobrevive a duas rodadas quase sempre é discordância, não erro.

#### S16 — Contrato de retorno do subagente de parte

**Superpowers:** implementador devolve **status fixo** (`DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT`), escreve o relato completo num **arquivo** (com evidência RED/GREEN quando TDD se aplica) e retorna ≤ 15 linhas; não despacha subagentes; o controlador segue uma **escada** para `BLOCKED` (mais contexto → modelo mais capaz → dividir → plano errado → ruling); em lote, o revisor confere que **cada arquivo listado no briefing** tem o hunk correspondente no diff.

**Brain Flows hoje:** `multi-part-execution.md` já entrega arquivos (parte + índice) e exige "evidências, não afirmação". Faltam: onde as evidências ficam (voltam coladas na resposta — o que enche o contexto da thread que a delegação queria poupar), o vocabulário de status, a escada de bloqueio, a proibição de subagentes próprios e a conferência arquivo-a-arquivo.

**Proposta** (`multi-part-execution.md`, +8 linhas):

```markdown
O subagente escreve as evidências no próprio arquivo da parte, sob `## Evidências` (comando,
saída resumida, commit), e responde em até 15 linhas com um destes status: `CONCLUÍDA`,
`CONCLUÍDA_COM_RESSALVAS` (trabalho feito, dúvida registrada), `BLOQUEADA` (o que travou, o que
tentou), `FALTA_CONTEXTO` (o que precisa). Ele não despacha subagentes — nem ajudante, nem
revisor; a revisão vem da thread. Diante de `BLOQUEADA`: dê contexto e redespache; se for
raciocínio, modelo mais capaz; se for tamanho, divida a parte; se for o plano, registre a
Decisão (S13) e redespache com ela. Ao conferir, cada arquivo da tabela Arquitetura/Escopo da
parte precisa aparecer no diff — arquivo listado e não tocado é pendência, por mais limpo que
o resto esteja.
```

#### S17 — Causa raiz antes de corrigir; três falhas = parar

**Superpowers** (`systematic-debugging`): "nenhuma correção sem investigar a causa raiz"; uma hipótese por vez, menor mudança possível; **três correções falhas** indicam problema de arquitetura — parar e discutir, não tentar a quarta; "sem 'já que estou aqui'".

**Brain Flows hoje:** passo 4: "Se falhar, mantenha desmarcado e corrija dentro do escopo". Não há skill de debugging e a convenção fixa cinco skills — uma sexta seria decisão sua, não desta análise. A versão enxuta cabe no passo 4:

```markdown
Verificação que falha pede causa antes de correção: leia a saída inteira, reproduza, mude uma
coisa por vez. Três correções falhas na mesma tarefa não pedem a quarta — pedem parar e relatar
o que foi tentado.
```

#### S18 — Narração mínima

**Superpowers (SDD):** "entre chamadas de ferramenta, no máximo uma linha curta — o ledger e os resultados carregam o registro".

**Brain Flows hoje:** `brainstorming` tem "Não narre o processo"; `executing-plan` não tem equivalente. Uma linha nas Regras gerais: "Entre tarefas, no máximo uma linha — o plano e as saídas das verificações são o registro."

#### S19 — Tabela de racionalizações para deslizes de disciplina

**Superpowers:** toda skill de disciplina tem `| Excuse | Reality |`. A doutrina deles (ver §4) mede que essa forma funciona para **quem sabe a regra e a pula sob pressão** — e que é a forma errada para problemas de formato de saída.

**Brain Flows hoje:** as rubricas (B/P/E/F) são tabelas de reconhecimento para **formato de saída**, lidas na auditoria. Não há nada para o deslize de disciplina durante a execução — marcar antes de verificar, "a verificação de antes ainda vale", "vou subir o app só pra confirmar", "corrijo isso já que estou aqui", "achado pequeno, pulo a re-verificação".

**Proposta** (`executing-plan/SKILL.md`, Regras gerais, ~8 linhas):

| Pensamento | Realidade |
|---|---|
| "Marco agora e verifico no fim" | Checkbox é trabalho comprovado. Verificação depois é afirmação. |
| "A verificação de antes ainda vale" | Vale para o código de antes. Mudou, rerode. |
| "Subo o app só para confirmar" | Validação funcional é do usuário. Análise, build e harness são o seu limite. |
| "Corrijo isso já que estou aqui" | Escopo infiltrado (E6). Relate, não incorpore. |
| "Achado pequeno, pulo a re-verificação" | Correção sem verificação é como regressão entra. Re-verifique escopado. |
| "Paro e pergunto, é mais seguro" | Se não contraria o Design de Origem nem é irreversível, decida e registre (S13). Parar custa o dia do usuário. |

---

### 3.4 Agentes locais (`brain-agent-loop`, `brain-agent-loop-exec`)

#### S20 — Regras de encerramento do `finishing-a-development-branch`

**Superpowers 6.2/6.3:** confirmar a **branch-base** antes de merge/PR ("esta branch saiu de `<palpite>` — correto?"); push rejeitado nunca vira force-push; remoção de worktree que recusa por arquivos não commitados **nunca** usa `--force` — mostra a lista e pergunta; PR criado com o CLI do forge ou com a URL que o push imprime (neutro de forge); o menu não oferece descartar o trabalho.

**Brain Flows hoje:** `brain-agent-loop-exec` commita, faz `git push -u origin <branch>` e `gh pr create`; sem remoto ou `gh`, preserva o worktree. Não confirma base, não trata push rejeitado, não tem fallback sem `gh`.

**Proposta** (passo 2 do agente exec):

- Base do PR = branch de onde o worktree foi criado (`git merge-base` / upstream), nomeada no corpo do PR; se não der para determinar, tratar como limite de capacidade (o agente não pergunta).
- Push rejeitado = parar e relatar; nunca `--force`.
- Sem `gh`: usar a URL que o `git push` imprime, se houver; senão, limite de capacidade como hoje.
- Corpo do PR inclui a lista exaustiva de **Decisões** (S13) — é onde o usuário lê o que foi decidido por ele.

#### S21 — Spike em modo autônomo

Com S1, o `brain-agent-loop` precisa de uma linha: pedido de viabilidade com autonomia total devolve **resposta**, não PR — o agente não cria plano nem delega ao `exec`.

---

## 4. Metodologia de escrita das skills (o que o Superpowers mediu e vale como regra de casa)

Isto não é uma mudança de skill; é orientação para as próximas edições — candidata a entrar em `AGENTS.md` sob "Convenções".

#### S22 — A forma certa para cada tipo de falha

Micro-testes do Superpowers (2026-06-10, 5 amostras por fraseado, opus, com controle sem orientação):

| Falha de base | Forma que funciona | Forma que piora |
|---|---|---|
| Pula uma regra que conhece, sob pressão | Proibição + tabela de racionalização + sinais vermelhos | "prefira…", "considere…" |
| Cumpre, mas a saída tem o formato errado (inchada, veredito enterrado, pedido reescrito) | **Recipe positiva**: o que a saída **é** — partes, em ordem | Lista de proibições ("não repita", "não narre") — mediu **pior que nenhuma orientação** (4,4 vs 3,6 no controle) |
| Omite um elemento de algo que já produz | Campo obrigatório no template | Lembrete em prosa perto do template |
| Comportamento depende de condição | Condicional sobre predicado observável | Regra incondicional + cláusulas de exceção |

Duas regras derivadas, ambas medidas: **cláusula de nuance degrada a recipe** ("não X, a menos que…" levou a melhor variante de consistente a ruidosa) — exceção real vira condicional própria; e **empate vai para o texto mais curto** (o Codex relê o `SKILL.md` ~500× numa sessão longa).

**Aplicação ao Brain Flows:** o `brainstorming` já está na forma certa — a Fase 2 é uma recipe (template com partes em ordem) e a rubrica é reconhecimento na auditoria. As proibições de composição que sobraram no `SKILL.md` ("não o parafraseie de volta", "Não narre o processo", "nada de 'analisei os flows'…") são, pela medição deles, redundantes com a recipe na melhor hipótese e contraproducentes na pior. Sugestão: numa próxima rodada, cortar as proibições de composição do `SKILL.md` e deixar B12/B13/B14 só na rubrica (reconhecimento funciona); manter as proibições de **política** ("não altere código", "não rode o app"), que são de outra categoria e funcionam. Micro-testar antes de cortar: 5 amostras com e sem a frase, contra um pedido pequeno, lendo cada saída à mão.

#### S23 — Cortar bytes sem cortar comportamento

Na campanha de compressão da 6.2, **um** corte degradou o comportamento de forma mensurável: remover a seção "Why Order Matters" do TDD derrubou a adesão a test-first de 8/10 para 5/10 sob a pressão "escreve logo, testa depois". A solução foi mover cada argumento para uma linha da tabela de racionalização — o texto some, o argumento dispara onde o agente o encontra. Regra de casa para os próximos `wc -c` do Brain Flows: um corte em conteúdo que rebate uma racionalização precisa de destino (linha de rubrica ou de tabela), não de exclusão.

---

## 5. Distribuição e ferramental

#### S24 — Hook de SessionStart (opcional, baixa)

**Superpowers:** injeta o `using-superpowers` em cada sessão do Claude Code; **removeu** o hook do Codex na 6.1 porque o Codex aciona skills nativamente e o hook piorava a UX.

**Brain Flows:** a 2.0.0 descartou hooks para preservar paridade com o Codex. A descoberta do Superpowers reenquadra a questão: um hook **só no `plugin.json` do Claude** não quebra paridade, porque as skills compartilhadas continuam neutras. O que ele compraria: acionamento em projetos que **não** rodaram `flow-init` (que é quem escreve a tabela de roteamento no `AGENTS.md`). O que custa: bytes em toda sessão. Se for adotado, o conteúdo é uma tabela de roteamento de ~10 linhas (a mesma de "Which skill should I use?" do README), nunca o `SKILL.md` de uma skill. Recomendação: não priorizar; `flow-init` já cobre o caso principal.

#### S25 — Script de bump de versão (baixa, barato)

**Superpowers:** `.version-bump.json` lista todo arquivo/campo que carrega a versão; `bump-version.sh` atualiza todos e um teste audita divergência.

**Brain Flows:** a versão vive em **sete** lugares (dois `plugin.json` + `metadata.version` nos cinco `SKILL.md`) e a convenção é manual ("Mantenha a mesma `version`"). Um `bump-brain.sh <versão>` que edita os sete e um `grep` de conferência no `package-brain.sh` removem a convenção de `AGENTS.md`. Cabe no mesmo estilo dos dois scripts existentes.

#### S26 — Evals de comportamento

Os `submission/evals.json` do Brain Flows testam **acionamento** (positivo/negativo). O Superpowers moveu testes de comportamento para um harness separado (`drill`). Sem adotar o harness, vale acrescentar cenários que cubram as mudanças acima, no mesmo formato: plano com ambiguidade que não toca o Design de Origem → execução continua com Decisão registrada (S13); achado corrigido → re-verificação escopada, não revisão nova (S15); baseline vermelho → relata e pergunta, não corrige (S11); pergunta de viabilidade → resposta, sem plano (S1).

---

## 6. O que **não** trazer, e por quê

| Do Superpowers | Motivo para deixar fora |
|---|---|
| **Subagente por tarefa** (SDD como um todo) | Rejeitado na 2.0.0 por multiplicar tokens; a delegação por **parte** do Brain Flows é a versão proporcional. S14–S16 pegam as regras do SDD sem a arquitetura. |
| **Visual companion** (servidor Node, chave de sessão, telemetria) | Dependência, superfície de segurança e bytes — contra a tese de zero dependência e dieta de contexto. |
| **Arquivo de spec separado** + `Spec:` no plano | O Design de Origem embutido é o equivalente enxuto (ver S10). |
| **Workspace `.superpowers/sdd/<plano>/` com ledger próprio** | O arquivo do plano já é o ledger; S16 põe as evidências no arquivo da parte. Só o diff da revisão precisa de arquivo fora do repositório (S14). |
| **Bootstrap `<EXTREMELY-IMPORTANT>` / "1% de chance = invoque"** | Coercitivo por design; o Brain Flows aposta em `description` precisa + `AGENTS.md`. |
| **Suporte a 14 harnesses** | Fora do escopo (Claude Code + Codex). |
| **`receiving-code-review`**, **`dispatching-parallel-agents`** | Fora do ciclo; o paralelismo já existe em `flow-init`. |
| **Menu de encerramento (merge / PR / manter)** no fluxo normal | Git é do usuário fora do agente autônomo — coerente com "teste funcional é responsabilidade do usuário". Só S20 (agente) absorve as regras de segurança. |
| **Teto de 5 rodadas + 2 despachos em modelo superior** | Superdimensionado para correção na thread; S15 usa 2. |
| **Lote de tarefas pequenas num despacho** | A delegação por parte já é o lote. |
| Vocabulário "human partner" | Escolha de voz deles, sem evidência transferível. |

---

## 7. Roteiro sugerido

| Versão | Escopo | Sugestões | Motivo do agrupamento |
|---|---|---|---|
| **2.2.0** | `executing-plan` + agentes | S13, S14, S15, S16, S11, S17, S18, S19, S20 | Maior retorno por byte; tudo no mesmo par `SKILL.md` + `completion-review.md` + `multi-part-execution.md`; um único bump. |
| **2.3.0** | `brainstorming` + `writing-plan` | S4/S6, S7, S9, S1, S2, S3, S8, S5, S21 | O Handoff muda (sétimo campo), então brainstorming e plano mudam juntos para não haver versão com produtor sem consumidor. |
| **2.4.0** | casa | S22 (auditoria de proibições), S25, S26, S24 se quiser | Mudanças de método e ferramental, sem alterar contratos entre skills. |

Cada versão: editar em `.claude/skills/`, `./package-brain.sh`, `diff -r` entre os quatro espelhos, `claude plugin validate`, entrada no `CHANGELOG.md`, e — para S22 — micro-teste do fraseado antes de cortar.

---

## 8. Referências no `superpowers-main`

- `skills/brainstorming/SKILL.md` — três caminhos, catraca, decomposição.
- `skills/writing-plans/SKILL.md` — Global Constraints, Interfaces, right-sizing, self-review.
- `skills/subagent-driven-development/SKILL.md` — rulings, quatro paradas, seleção de modelo, fix loop, ledger, scan de conflitos.
- `skills/subagent-driven-development/{implementer,task-reviewer,re-review}-prompt.md` — contratos de implementador, revisor e re-revisão.
- `skills/subagent-driven-development/scripts/{sdd-workspace,task-brief,review-package}` — entrega por arquivo.
- `skills/test-driven-development/writing-good-tests.md` — testes honestos e checagem de mutação.
- `skills/finishing-a-development-branch/SKILL.md` — base da branch, push rejeitado, `--force`.
- `skills/writing-skills/SKILL.md` §"Match the Form to the Failure" e `docs/superpowers/specs/2026-06-10-positive-instruction-redesign-design.md` — doutrina medida sobre proibição vs. recipe.
- `docs/superpowers/specs/2026-07-15-sdd-fix-loop-redesign-design.md` e `2026-06-10-strict-cost-sdd-design.md` — evidência de custo e o guardrail "barateie mecânica, nunca julgamento".
- `RELEASE-NOTES.md` — v6.0.0 a v6.3.0.
