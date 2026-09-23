---
generated_at: 2026-07-13
source_commit: 8bfc73e
source_state: dirty
verified_at: 2026-09-22
status: current
related_plans: [docs/plan/brain-flows-2-0-0.md]
---

# Flow: Sincronização via `sync-brain.sh`

> **Resumo:** O script clona a origem, atualiza a si mesmo e instala cinco skills e agentes locais nos caminhos nativos de Claude Code, OpenCode e Codex.

## Visão Geral

O repositório consumidor executa `./sync-brain.sh`. O script clona `SOURCE_REPO` na branch `SOURCE_BRANCH` para uma pasta temporária e, se houver uma versão mais nova de si mesmo, copia o script e reinicia antes de distribuir arquivos. Ele valida as cinco skills, espelha cada uma para `.claude/skills/` e `.agents/skills/`, depois valida e copia as definições completas dos agentes locais. Ao final, migra diretórios legados `plan/` e `flow/` para `docs/`.

## Passo a Passo

1. **Configurar** — `sync-brain.sh` define `SOURCE_REPO`, `SOURCE_BRANCH`, `SOURCE_SKILLS_PATH`, `SOURCE_AGENTS_PATH`, `BRAIN_SKILLS`, `BRAIN_AGENTS` e `BRAIN_NATIVE_AGENTS`. As quatro variáveis `SOURCE_*` aceitam override por ambiente.
2. **Clonar** — `sync-brain.sh` cria `TMP_DIR` com `mktemp -d`, registra `cleanup` no trap de saída e executa `git clone --depth 1 --branch` na origem configurada.
3. **Auto-atualizar** — `sync-brain.sh` compara sua cópia local com a clonada; se forem diferentes, substitui a local e chama `exec` para reiniciar com os mesmos argumentos.
4. **Preparar skills** — `sync-brain.sh` exige `SKILL.md` para cada nome em `BRAIN_SKILLS` e usa `rsync -a --delete` para copiar a origem para staging.
5. **Instalar skills** — `sync-brain.sh` espelha a staging para `.claude/skills/<skill>/` e `.agents/skills/<skill>/`. `.github/skills/` pertence ao fluxo de `package-brain.sh`.
6. **Preparar agentes** — `sync-brain.sh` exige os três arquivos listados em `BRAIN_AGENTS` sob `SOURCE_AGENTS_PATH` e os dois caminhos em `BRAIN_NATIVE_AGENTS`; todos são copiados para staging antes de instalar qualquer agente.
7. **Instalar agentes** — `sync-brain.sh` copia os três `.md` para `.claude/agents/` e as definições completas para `.opencode/agents/brain-goal.md` e `.codex/agents/brain-goal.toml`.
8. **Migrar legado** — `sync-brain.sh` chama `migrate_root_dir_to_docs` para `plan` e `flow`, copiando com `rsync -a` e removendo o diretório antigo após o sucesso.

### Caminhos alternativos

- **Skill ausente:** o script encerra antes de instalar skills.
- **Definição de agente ausente:** o script encerra antes de instalar agentes; as skills já podem ter sido instaladas nessa execução.
- **Clone indisponível:** `set -e` encerra e o trap limpa o diretório temporário.
- **Diretórios legados ausentes:** a migração não faz nenhuma alteração.

## Arquivos Envolvidos

| Camada | Arquivo | Responsabilidade |
|--------|---------|------------------|
| Script | `sync-brain.sh` | Clone, auto-atualização, validação, staging, cópia e migração |
| Skills de origem | `plugins/brain-flows/skills/<skill>/SKILL.md` | Conteúdo distribuível das cinco skills |
| Destinos de skills | `.claude/skills/<skill>/`, `.agents/skills/<skill>/` | Espelhos exatos das skills |
| Agentes Claude | `.claude/agents/brain-agent-loop.md`, `.claude/agents/brain-agent-loop-exec.md`, `.claude/agents/brain-goal.md` | Definições locais sincronizadas |
| Agentes OpenCode e Codex | `.opencode/agents/brain-goal.md`, `.codex/agents/brain-goal.toml` | Definições locais completas para as duas plataformas |
| Guia | `README.md` | Instalação e invocação do agente |

## Regras de Negócio Relevantes

- **Listas fechadas** — `sync-brain.sh`: somente nomes em `BRAIN_SKILLS`, `BRAIN_AGENTS` e `BRAIN_NATIVE_AGENTS` são sincronizados.
- **Origem obrigatória** — `sync-brain.sh`: a ausência de qualquer arquivo declarado interrompe a etapa antes de copiar seus destinos.
- **Espelhamento de skills** — `sync-brain.sh`: `rsync --delete` remove arquivos de skills que desapareceram da origem. Os agentes são copiados individualmente e arquivos extras de agentes locais permanecem.
- **Auto-atualização** — `sync-brain.sh`: diferenças no próprio script provocam substituição e reexecução antes da sincronização.

## Dependências Externas

- `git` para clonar o repositório-fonte; `rsync` para espelhar skills e migrar diretórios; `mktemp` para staging temporário.
- Acesso de rede à origem quando `SOURCE_REPO` aponta para um servidor remoto.

## Observações

- O script usa o diretório em que ele próprio está como raiz do repositório consumidor, mesmo quando invocado de outro diretório.
- Os agentes locais não entram no plugin; a instalação do plugin sozinha não instala `brain-goal`.
