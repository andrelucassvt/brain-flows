# Estudo: orquestrador de modelos (Opus no comando, Haiku, Sonnet e Opus como subagentes)

Data: 2027-01-01. Base da skill `orquestrador` e dos subagentes `orq-*`.

## Conclusão

O formato que atende ao pedido é uma **skill na sessão principal**, com **três subagentes, um por modelo**, e uma **trava** que impede Fable e impede que outro modelo assuma o comando.

O ganho só aparece quando há volume para entregar: leitura extensa ou peças independentes. Em tarefa pequena ou em cadeia, Opus sozinho sai mais barato e mais rápido, por isso a skill começa decidindo se vale delegar.

## O que as fontes dizem

| Achado | Número | Efeito no desenho |
|---|---|---|
| Opus em `medium` é o ponto de partida recomendado [1] | | Pai em Opus, sem forçar effort alto |
| Líder Opus com até 25 trabalhadores Sonnet, em busca de defeitos sobre 22 milhões de tokens de código [1] | cerca de 1/3 mais barato, nota parecida | Delegar trabalho volumoso compensa |
| Cadeia dependente ou trabalho que cabe em um contexto [1] | planejar e juntar custa mais do que economiza | Passo 1 da skill: decidir se delega |
| **Obrigar** a delegar, em vez de oferecer [3] | +55% de custo por atendimento | Os agentes ficam disponíveis; nada é obrigatório |
| Revisor em cada etapa [3] | +89% de custo, sem ganho de acerto | No máximo uma revisão, no fim, e só em mudança grande |
| Rodar tudo em `low` e repetir só as falhas em `high` (Opus 5.5) [1] | 97% a US$ 0,17, contra 95,3% a US$ 0,29 | Escalar por falha, não por precaução |
| Modelos pequenos: bons quando o erro é fácil de notar, fracos em tarefas longas [1] | | Haiku lê, busca e roda testes; não edita |
| Conselheiro mais forte ao lado de um executor [1] | nenhum dos 4 pares testados venceu com clareza | Padrão descartado |

Os números vêm de testes da Anthropic, a maioria com a geração 5.5. Servem de direção, não de promessa para um projeto específico.

### Preços de tabela (por milhão de tokens) [1][4]

| Modelo | Entrada | Saída | Leitura de cache |
|---|---|---|---|
| Opus 5.6 | US$ 4,00 | US$ 20,00 | US$ 0,20 |
| Sonnet 5.6 | US$ 2,00 | US$ 10,00 | US$ 0,10 |
| Haiku 5.5, prompt até 100 mil tokens | US$ 0,10 | US$ 0,50 | US$ 0,01 |
| Haiku 5.5, prompt acima de 100 mil | US$ 0,50 | US$ 2,50 | US$ 0,05 |

Exemplo calculado: uma varredura com 60 mil tokens de entrada, 300 mil de cache e 5 mil de saída custa cerca de US$ 0,40 em Opus, US$ 0,20 em Sonnet e US$ 0,01 em Haiku, sem contar a gravação de cache. Além disso, essa leitura deixa de ocupar o contexto do Opus nos turnos seguintes.

## Onde o pedido diverge das fontes

- **Sem Fable.** O artigo recomenda Fable para liderar muitos subagentes, grandes migrações e planejamento de arquitetura. Sem ele, o teto é Opus em `xhigh`. Para os trabalhos mais difíceis, a alternativa é dividir em peças menores ou aceitar mais acompanhamento humano.
- **Sonnet escrevendo código.** As fontes se dividem: o guia de modelos indica Sonnet para código bem delimitado; o de custos prefere manter toda edição no modelo principal [1][2]. A skill fica no meio: Sonnet só implementa com especificação fechada, arquivos próprios e um comando que prove o resultado.
- **Papéis fixos.** A Anthropic relata que um agente único com skills muitas vezes supera um time de especialistas predefinidos [3]. Por isso os agentes são divididos por modelo e permissão, e não por área (tela, dados, testes). O conhecimento de stack continua nas skills do projeto, citadas no briefing.

## Decisões técnicas

**Skill, e não `claude --agent`.** Um agente como sessão principal substituiria todo o prompt de sistema do Claude Code [5]. A skill mantém esse prompt e pode ser chamada no meio de uma conversa.

**Trava em vez de `model: opus` na skill.** O campo `model` vale só para o turno em que a skill é chamada com `/`, e não vale quando o Claude a ativa sozinho [6]. Os subagentes rodam em segundo plano e entregam em turnos seguintes, quando a sessão já teria voltado ao modelo anterior. O hook `PreToolUse` roda a cada delegação e recebe os dois modelos, o da sessão e o do subagente [7]:

| Situação | Resultado |
|---|---|
| Subagente pedido em Fable, ou sessão em Fable | bloqueia |
| Agente `orq-*` chamado de sessão Sonnet ou Haiku | bloqueia e pede `/model opus` |
| Sessão Opus com Haiku, Sonnet ou Opus | passa |

**Nome do modelo por apelido.** `opus`, `sonnet` e `haiku` acompanham a versão atual sem editar arquivos.

**Sem subagente de subagente.** `orq-implementador` e `orq-especialista` têm `disallowedTools: Agent`; `orq-leitor` tem uma lista fechada de ferramentas. O controle fica em um lugar só.

**Distribuição.** Há dois caminhos, e a skill funciona nos dois:

- **Plugin:** os subagentes ficam em `plugins/brain-flows/agents/` e recebem prefixo (`brain-flows:orq-leitor`) [8]. A trava aceita o nome com e sem prefixo, e o hook procura o script primeiro na pasta do plugin.
- **`sync-brain.sh`:** copia só os três arquivos `orq-*` para `.claude/agents/`; os subagentes próprios do projeto ficam intactos.

## Limites

- A trava vale depois que a skill é ativada e dura até `/clear`. Antes disso, nada impede o uso de Fable. Para proibir sempre, a organização pode usar `availableModels` nas configurações gerenciadas [4].
- A checagem do modelo da sessão exige Claude Code 2.1.345 ou mais recente. Em versões anteriores, só a trava do Fable no subagente funciona.
- Um agente do projeto que declare `model: fable` no próprio arquivo não é detectado, porque o hook só vê a chamada.
- Em Bedrock, Google Cloud, Microsoft Foundry e Claude Platform on AWS, `haiku` ainda aponta para o Haiku 4.5, mais caro e com contexto menor [1][4].
- O limite de 4 subagentes simultâneos é escolha deste projeto, não recomendação das fontes.
- No Codex a skill é distribuída, mas não se aplica.

## Como medir

Pegue uma tarefa real do backlog e rode duas vezes, em sessões separadas: só com Opus e com `/orquestrador`. Compare custo em `/usage`, tempo e retrabalho. Mantenha a orquestração apenas nos tipos de tarefa em que ela vencer.

## Fontes

1. [Which Claude model should you build with?](https://claude.dev/blog/which-claude-model-should-you-build-with/) (artigo enviado no pedido)
2. [What a task costs on Opus 5.5](https://claude.dev/blog/what-a-task-costs-on-opus-5-5/)
3. [Unhobbling agent harnesses](https://claude.dev/blog/unhobbling-agent-harnesses/)
4. [Model configuration](https://code.claude.com/docs/en/model-config) e referência de preços da API (o artigo lista os mesmos valores para a geração 5.5)
5. [Subagents](https://code.claude.com/docs/en/sub-agents)
6. [Skills](https://code.claude.com/docs/en/skills)
7. [Hooks](https://code.claude.com/docs/en/hooks)
8. [Plugin components](https://code.claude.com/docs/en/plugins/components)
