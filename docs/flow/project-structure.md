---
generated_at: 2026-07-22
source_commit: 8bfc73e
source_state: dirty
verified_at: 2026-09-22
status: current
related_plans: [docs/plan/agent-loop-skill.md, docs/plan/subagent-delegation.md, docs/plan/brain-flows-2-0-0.md]
---

# Estrutura do Projeto: Brain Flows

> **Resumo:** Marketplace/plugin de skills para desenvolvimento orientado por documentação. Não é um app: é uma coleção de cinco skills em Markdown (`SKILL.md`), manifestos de plugin para Claude Code e Codex, e scripts Bash que sincronizam e empacotam essas skills entre os diretórios de distribuição.

## Stack e Tecnologias

| Elemento | Valor |
|----------|-------|
| Formato das skills | Markdown com frontmatter (`SKILL.md`: `name` + `description`) |
| Scripts de automação | Bash (`sync-brain.sh`, `package-brain.sh`, `package-agent.sh`, `bump-brain.sh`), `set -euo pipefail` |
| Manifestos | JSON (`marketplace.json`, `plugin.json` para Claude e Codex) |
| Gerenciador de pacotes | Nenhum — sem manifesto de dependências de linguagem |
| Ferramentas externas | `git`, `rsync`, `mktemp` |
| Plataformas-alvo | Claude Code, OpenCode e Codex (agente local); plugin de skills para Claude Code e Codex |

## Arquitetura

O projeto tem uma única fonte canônica de skills em `plugins/brain-flows/skills/` e três diretórios espelhados por plataforma (`.claude/skills/`, `.agents/skills/`, `.github/skills/`). O `package-brain.sh` reconstrói a pasta canônica do plugin a partir de `.claude/skills/` e atualiza os três espelhos; o `sync-brain.sh` faz o caminho inverso apenas para `.claude/skills/` e `.agents/`. As cinco skills principais formam um workflow encadeado por *handoffs* explícitos, e cada uma produz documentos Markdown em `docs/` como memória compartilhada do processo. O agente local `brain-goal` conduz a cadeia inteira quando recebe pedido explícito de autonomia: escolhe o design, cria o plano e executa sem as pausas de aprovação entre skills. Seu procedimento neutro fica em `agents/brain-goal.md`; `package-agent.sh` gera definições nativas completas para as três plataformas. O par anterior `brain-agent-loop`/`brain-agent-loop-exec` continua como opção específica do Claude Code para entrega via PR.

```
Cadeia de skills (workflow):
flow-init ─> flow ─> brainstorming ─> writing-plan ─> executing-plan
              │                            (handoff / design de origem)
              └─> docs/flow/*.md          docs/plan/*.md

brain-agent-loop (Opus, isolation: worktree):
  brainstorming ─> writing-plan ──Agent foreground──> brain-agent-loop-exec (Sonnet)
                                                       └─> executing-plan ─> commit/push/PR
  sem nenhuma pausa de aprovação — o primeiro agente escolhe o design sozinho
  e ambos operam no mesmo worktree gerenciado pelo Claude Code

brain-goal (Claude Code, OpenCode, Codex):
  brainstorming ─> writing-plan ─> executing-plan ─> entrega verificada
  design escolhido e registrado pelo agente; permissões da sessão preservadas

Distribuição das skills:
.claude/skills/ ──package-brain.sh──> plugins/brain-flows/skills/ (canônico)
repositório-fonte ──sync-brain.sh──> .claude/skills/ + .agents/skills/
repositório-fonte ──sync-brain.sh──> .claude/agents/ + .opencode/agents/ + .codex/agents/
```

### Regras de dependência

- A fonte canônica para empacotamento é `.claude/skills/` (`package-brain.sh:12`); os três diretórios de destino devem ser mantidos idênticos entre si.
- Cinco skills fixas são sincronizadas/empacotadas pelo plugin: `brainstorming`, `flow`, `flow-init`, `writing-plan`, `executing-plan` (`BRAIN_SKILLS` nos dois scripts). `BRAIN_AGENTS` e `BRAIN_NATIVE_AGENTS` em `sync-brain.sh` distribuem os agentes locais fora do plugin.

## Features

Neste projeto, cada "feature" é uma skill do workflow ou um script de distribuição.

| Feature | Caminho principal | Descrição resumida |
|---------|------------------|-------------------|
| Skill `flow-init` | `plugins/brain-flows/skills/flow-init/` | Varre o projeto inteiro e inicializa `docs/flow/` com a estrutura geral e flows opcionais, em paralelo quando há subagentes e sequencialmente como fallback; possui `references/guide-project-instructions.md` |
| Skill `flow` | `plugins/brain-flows/skills/flow/` | Mapeia uma feature de ponta a ponta, delegando a varredura somente-leitura quando possível e gerando `docs/flow/<nome>.md` |
| Skill `brainstorming` | `plugins/brain-flows/skills/brainstorming/` | Explora o design antes de implementar e emite bloco de handoff após aprovação |
| Skill `writing-plan` | `plugins/brain-flows/skills/writing-plan/` | Converte o design aprovado em plano acionável em `docs/plan/`; em plano multi-parte, também avalia a delegabilidade de cada parte para subagentes |
| Skill `executing-plan` | `plugins/brain-flows/skills/executing-plan/` | Executa o plano uma tarefa por vez e atualiza os flows afetados; usa revisor independente em Logic ou 3+ fases quando possível e mantém fallback direto |
| Agente local `brain-agent-loop` | `.claude/agents/brain-agent-loop.md` | Executa `brainstorming → writing-plan` em Opus, escolhe o design sem pausa e recebe do Claude Code um worktree por `isolation: worktree`; delega a execução no mesmo worktree |
| Agente local `brain-agent-loop-exec` | `.claude/agents/brain-agent-loop-exec.md` | Executa `executing-plan` em Sonnet, commita, publica a branch e abre a PR; não cria nem encerra o worktree herdado |
| Agente local `brain-goal` | `agents/brain-goal.md` | Procedimento neutro de ciclo autônomo com escolhas de design registradas e sem aprovação intermediária |
| Definições de `brain-goal` | `.claude/agents/brain-goal.md`, `.opencode/agents/brain-goal.md`, `.codex/agents/brain-goal.toml` | Arquivos nativos completos gerados por `package-agent.sh` |
| Sincronização | `sync-brain.sh` | Baixa as skills para dois destinos e os agentes locais para três plataformas (ver `docs/flow/sync-brain.md`) |
| Empacotamento | `package-brain.sh` | Reconstrói `plugins/brain-flows/skills/` a partir de `.claude/skills/` |

## Camadas / Módulos Compartilhados

| Tipo | Caminho | Responsabilidade |
|------|---------|-----------------|
| Skills canônicas | `plugins/brain-flows/skills/` | Fonte distribuível das cinco skills, empacotada no plugin |
| Espelhos por plataforma | `.claude/skills/`, `.agents/skills/`, `.github/skills/` | Cópias idênticas das skills mantidas em sincronia via `rsync --delete` |
| Agente local portátil | `agents/brain-goal.md` e três arquivos nativos em `.claude/agents/`, `.opencode/agents/`, `.codex/agents/` | Uma fonte neutra, três definições autossuficientes sincronizadas fora do plugin |
| Documentação de processo | `docs/flow/` | Estrutura do projeto e flows individuais (memória compartilhada) |
| Guia de referência | `plugins/brain-flows/skills/flow-init/references/guide-project-instructions.md` | Boas práticas para gerar `AGENTS.md`/`CLAUDE.md` |
| Evals | `submission/evals.json` e `<skill>/evals/evals.json` | Testes positivos/negativos de acionamento das skills |
| Assets | `docs/assets/` | Imagens do workflow usadas no `README.md` |

## Configuração

| Componente | Arquivo | Responsabilidade |
|-----------|---------|-----------------|
| Manifesto do marketplace (Claude) | `.claude-plugin/marketplace.json` | Declara o marketplace `brain-flows` e o plugin apontando para `./plugins/brain-flows` |
| Manifesto do marketplace (Codex/agents) | `.agents/plugins/marketplace.json` | Equivalente para a plataforma Codex |
| Manifesto do plugin (Claude) | `plugins/brain-flows/.claude-plugin/plugin.json` | Nome, versão `2.4.0`, autor, licença |
| Manifesto do plugin (Codex) | `plugins/brain-flows/.codex-plugin/plugin.json` | Nome, versão `2.4.0`, interface, categoria e `defaultPrompt` |
| Distribuição — sync | `sync-brain.sh` | Variáveis `SOURCE_REPO`, `SOURCE_BRANCH`, `SOURCE_SKILLS_PATH` sobrescrevíveis por ambiente |
| Distribuição — package | `package-brain.sh` | Empacota as skills locais na pasta do plugin |

## Dependências Externas Principais

Sem manifesto de dependências de linguagem. As dependências são ferramentas de linha de comando:

| Ferramenta | Uso no projeto |
|--------|---------------|
| `git` | Clona o repositório-fonte no `sync-brain.sh:38` |
| `rsync` | Espelha diretórios de skills (`--delete`) em ambos os scripts |
| `mktemp` | Cria diretórios temporários de trabalho e staging |

## Observações

- O `sync-brain.sh` na raiz deste repositório aponta, por padrão, para o próprio `brain-flows` como `SOURCE_REPO` — executá-lo aqui sincroniza as skills consigo mesmas (dogfooding), conforme detalhado em `docs/flow/sync-brain.md:77`.
- Não existiam `AGENTS.md` nem `CLAUDE.md` na raiz antes desta execução; foram criados por esta skill.
- O `.gitignore` ignora `.DS_Store` e `.sync-brain.sh` (note o ponto inicial — não é o `sync-brain.sh` versionado).
- Antes de um release, o guia (`README.md:180`) instrui a manter a mesma versão nos dois `plugin.json`, rodar os validadores de plataforma e registrar a mudança no `CHANGELOG.md`.
</content>
</invoke>
