---
generated_at: 2026-07-22
source_commit: abd4556
source_state: dirty
verified_at: 2027-01-01
status: current
---

# Estrutura do Projeto: Brain Flows

> **Resumo:** Marketplace/plugin de skills para documentação de flows e orquestração de modelos. Não é um app: é uma coleção de três skills em Markdown (`flow`, `flow-init` e `orquestrador`), subagentes do Claude Code, manifestos de plugin para Claude Code e Codex, e scripts Bash que sincronizam, empacotam e versionam essas skills entre os diretórios de distribuição.

## Stack e Tecnologias

| Elemento | Valor |
|----------|-------|
| Formato das skills | Markdown com frontmatter (`SKILL.md`: `name` + `description`) |
| Scripts de automação | Bash (`sync-brain.sh`, `package-brain.sh`, `bump-brain.sh`), `set -euo pipefail` |
| Manifestos | JSON (`marketplace.json`, `plugin.json` para Claude e Codex) |
| Gerenciador de pacotes | Nenhum — sem manifesto de dependências de linguagem |
| Ferramentas externas | `git`, `rsync`, `mktemp` |
| Plataformas-alvo | Claude Code e Codex (plugin); OpenCode via `sync-brain.sh` |

## Arquitetura

O projeto tem uma única fonte de edição em `.claude/skills/` e três destinos espelhados (`.agents/skills/`, `.github/skills/` e a pasta distribuível `plugins/brain-flows/skills/`). O `package-brain.sh` reconstrói os três a partir de `.claude/skills/`; o `sync-brain.sh` faz o caminho inverso, do repositório-fonte para `.claude/skills/` e `.agents/skills/` do projeto consumidor.

As skills `flow` e `flow-init` produzem a documentação em `docs/flow/`. O consumo dessa documentação não depende de skill: o `flow-init` grava no `AGENTS.md` do projeto de destino um bloco obrigatório que manda o agente ler os `**Resumo:**` dos flows antes de cada tarefa, atualizar o flow da feature alterada e invocar `flow` para features sem flow (`guide-project-instructions.md`, seção 4.1).

```
Geração:
flow-init ─> docs/flow/project-structure.md ─> flows por feature (via flow) ou flow-suggestions.md
          └─> AGENTS.md (bloco de flows + teste funcional) + CLAUDE.md (@AGENTS.md)
flow      ─> docs/flow/<feature>.md

Consumo (qualquer tarefa no projeto de destino):
AGENTS.md ─> ler Resumos ─> abrir flows relevantes ─> implementar ─> atualizar flow afetado

Distribuição:
.claude/skills/ ──package-brain.sh──> .agents/skills/ + .github/skills/ + plugins/brain-flows/skills/
.claude/agents/ ──package-brain.sh──> plugins/brain-flows/agents/
repositório-fonte ──sync-brain.sh──> .claude/skills/ + .agents/skills/ + .claude/agents/
```

### Regras de dependência

- `.claude/skills/` é a fonte de edição (`SOURCE_SKILLS_DIR` em `package-brain.sh`); os destinos devem ficar idênticos.
- As skills são fixas em `BRAIN_SKILLS=(flow flow-init orquestrador)` nos três scripts; os subagentes, em `BRAIN_AGENTS` de `sync-brain.sh` e `package-brain.sh`. `LEGACY_SKILLS` e `LEGACY_AGENT_FILES` em `sync-brain.sh` removem dos consumidores as skills e agentes descontinuados na 3.0.0.

## Features

Neste projeto, cada "feature" é uma skill ou um script de distribuição.

| Feature | Caminho principal | Descrição resumida |
|---------|------------------|-------------------|
| Skill `flow-init` | `.claude/skills/flow-init/` | Varre o projeto, cria `docs/flow/project-structure.md` e flows opcionais (features grandes e sem arquivos em comum vão a subagentes em paralelo; as demais são documentadas diretamente) e gera `AGENTS.md`/`CLAUDE.md` pelo guia de `references/` |
| Skill `flow` | `.claude/skills/flow/` | Mapeia uma feature de ponta a ponta, delegando a varredura a subagente somente-leitura só em fluxos grandes, e gera `docs/flow/<nome>.md` |
| Skill `orquestrador` | `.claude/skills/orquestrador/`, `.claude/agents/orq-*.md` | Mantém Opus no comando e delega a subagentes em Haiku, Sonnet ou Opus; inclui a trava `scripts/guarda-modelo.sh`. Só Claude Code. Base em `docs/estudo-orquestrador-modelos.md` |
| Sincronização | `sync-brain.sh` | Baixa as skills para dois destinos e os subagentes para `.claude/agents/`, e remove skills/agentes legados (ver `docs/flow/sync-brain.md`) |
| Empacotamento | `package-brain.sh` | Distribui `.claude/skills/` para os três destinos e os subagentes para o plugin, e confere versão única |
| Versionamento | `bump-brain.sh` | Atualiza a versão nos três `SKILL.md` e nos dois `plugin.json` |

## Camadas / Módulos Compartilhados

| Tipo | Caminho | Responsabilidade |
|------|---------|-----------------|
| Skills distribuíveis | `plugins/brain-flows/skills/` | Pasta empacotada no plugin |
| Subagentes distribuíveis | `plugins/brain-flows/agents/` | Cópia de `.claude/agents/orq-*`, só Claude Code |
| Espelhos por plataforma | `.claude/skills/`, `.agents/skills/`, `.github/skills/` | Cópias idênticas mantidas via `rsync --delete` |
| Referências das skills | `<skill>/references/` | Templates e guia de `AGENTS.md`, lidos sob demanda |
| Documentação de processo | `docs/flow/` | Estrutura do projeto e flows individuais |
| Evals | `submission/evals.json` e `<skill>/evals/evals.json` | Testes positivos/negativos de acionamento e comportamento |

## Configuração

| Componente | Arquivo | Responsabilidade |
|-----------|---------|-----------------|
| Manifesto do marketplace (Claude) | `.claude-plugin/marketplace.json` | Declara o marketplace `brain-flows` e o plugin em `./plugins/brain-flows` |
| Manifesto do marketplace (Codex) | `.agents/plugins/marketplace.json` | Equivalente para o Codex |
| Manifesto do plugin (Claude) | `plugins/brain-flows/.claude-plugin/plugin.json` | Nome, versão `3.0.0`, autor, licença |
| Manifesto do plugin (Codex) | `plugins/brain-flows/.codex-plugin/plugin.json` | Nome, versão `3.0.0`, interface e `defaultPrompt` |
| Distribuição — sync | `sync-brain.sh` | `SOURCE_REPO`, `SOURCE_BRANCH`, `SOURCE_SKILLS_PATH` sobrescrevíveis por ambiente |

## Dependências Externas Principais

| Ferramenta | Uso no projeto |
|--------|---------------|
| `git` | Clona o repositório-fonte no `sync-brain.sh` |
| `rsync` | Espelha diretórios de skills (`--delete`) |
| `mktemp` | Diretórios temporários de staging |

## Observações

- Na 3.0.0 as skills `brainstorming`, `writing-plan` e `executing-plan` e os agentes locais `brain-agent-loop`, `brain-agent-loop-exec` e `brain-goal` foram removidos; o histórico está no Git e no `CHANGELOG.md`.
- O `sync-brain.sh` deste repositório aponta por padrão para o próprio `brain-flows` (dogfooding).
- O `.gitignore` ignora `.DS_Store` e `.sync-brain.sh` (com ponto inicial — não o `sync-brain.sh` versionado).
