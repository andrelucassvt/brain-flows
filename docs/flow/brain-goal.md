---
generated_at: 2026-09-22
source_commit: 8bfc73e
source_state: dirty
verified_at: 2026-09-22
status: current
related_plans: []
---

# Flow: Ciclo autônomo com brain-goal

> **Resumo:** Um pedido explícito de autonomia aciona o agente local `brain-goal`, que escolhe o design, salva um plano e implementa até a verificação em Claude Code, OpenCode ou Codex.

## Visão Geral

O usuário invoca `brain-goal` com um objetivo completo. Cada plataforma carrega uma definição nativa autossuficiente, gerada do texto neutro em `agents/brain-goal.md` por `package-agent.sh`. O agente usa as skills existentes em ordem e substitui apenas as pausas de aprovação entre elas por decisões próprias e registradas. Permissões de ferramenta e ações externas permanecem sob controle da sessão.

## Passo a Passo

1. **Entrada nativa** — `.claude/agents/brain-goal.md`, `.opencode/agents/brain-goal.md` ou `.codex/agents/brain-goal.toml` faz o agente receber o objetivo e já inclui o procedimento completo.
2. **Design** — `plugins/brain-flows/skills/brainstorming/SKILL.md` fornece classificação, contexto, alternativas e rubrica. O agente escolhe a recomendação na Fase 4, registra motivo e custo de erro, e produz o Handoff sem perguntar por aprovação.
3. **Plano** — `plugins/brain-flows/skills/writing-plan/SKILL.md` transforma o Handoff em `docs/plan/` com **Design de Origem**. O agente inicia a execução assim que o arquivo é salvo.
4. **Execução** — `plugins/brain-flows/skills/executing-plan/SKILL.md` orienta tarefas, checkboxes, verificação e atualização de flows. O agente registra decisões compatíveis no plano e entrega o resultado comprovado.

### Caminhos alternativos

- **Pergunta de viabilidade:** a Fase 0 do `brainstorming` encerra com uma resposta, sem plano nem implementação.
- **Permissão ou credencial ausente:** o procedimento comum, presente nas três definições, manda buscar um caminho autorizado; sem ele, preserva o trabalho e relata o bloqueio.
- **Mudança de objetivo ou interrupção:** o agente incorpora a nova instrução e informa o ponto de retomada.

## Arquivos Envolvidos

| Camada | Arquivo | Responsabilidade |
|--------|---------|------------------|
| Fonte neutra | `agents/brain-goal.md` | Contrato, ciclo e limites do agente |
| Gerador | `package-agent.sh` | Embute o mesmo conteúdo nas três definições nativas |
| Definição Claude | `.claude/agents/brain-goal.md` | Agente local completo do Claude Code |
| Definição OpenCode | `.opencode/agents/brain-goal.md` | Subagente local completo do OpenCode |
| Definição Codex | `.codex/agents/brain-goal.toml` | Agente local completo do Codex |
| Distribuição | `sync-brain.sh` | Copia as três definições da origem para repositórios consumidores |
| Skills | `plugins/brain-flows/skills/brainstorming/SKILL.md`, `plugins/brain-flows/skills/writing-plan/SKILL.md`, `plugins/brain-flows/skills/executing-plan/SKILL.md` | Regras de cada etapa do ciclo |

## Regras de Negócio Relevantes

- **Gatilho explícito** — `agents/brain-goal.md`: o agente só conduz o ciclo completo quando o pedido inclui autorização para autonomia; tarefas isoladas continuam nas skills individuais.
- **Decisão rastreável** — `agents/brain-goal.md`: cada escolha registra o quê, por quê e custo se estiver errada no Handoff ou no plano.
- **Permissões preservadas** — `agents/brain-goal.md`: autonomia para decisões entre skills não concede autorização para push, deploy, merge ou efeitos externos irreversíveis.

## Observações

- A instalação do plugin distribui as skills. O agente local é instalado por `sync-brain.sh`; depois da instalação, a definição da plataforma pode funcionar sem arquivos das outras plataformas.
