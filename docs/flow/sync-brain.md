---
generated_at: 2026-07-13
source_commit: 420d38b
source_state: clean
verified_at: 2026-12-19
status: current
---

# Flow: Sincronização via `sync-brain.sh`

> **Resumo:** O script clona a origem, atualiza a si mesmo, instala as skills `flow` e `flow-init` em `.claude/skills/` e `.agents/skills/` e remove skills e agentes descontinuados de versões anteriores.

## Visão Geral

O repositório consumidor executa `./sync-brain.sh`. O script clona `SOURCE_REPO` na branch `SOURCE_BRANCH` para uma pasta temporária e, se a cópia clonada de si mesmo diferir da local, sobrescreve a local e reinicia antes de distribuir arquivos. Ele valida as duas skills e espelha cada uma para `.claude/skills/` e `.agents/skills/`. Depois apaga, se existirem, as skills e os agentes locais removidos na 3.0.0. Ao final, migra diretórios legados `plan/` e `flow/` para `docs/`.

## Passo a Passo

1. **Configurar** — `sync-brain.sh` define `SOURCE_REPO`, `SOURCE_BRANCH`, `SOURCE_SKILLS_PATH`, `BRAIN_SKILLS`, `LEGACY_SKILLS` e `LEGACY_AGENT_FILES`. As variáveis `SOURCE_*` aceitam override por ambiente.
2. **Clonar** — cria `TMP_DIR` com `mktemp -d`, registra `cleanup` no trap de saída e executa `git clone --depth 1 --branch`.
3. **Auto-atualizar** — compara a cópia local com a clonada; se diferirem, substitui a local e chama `exec` para reiniciar com os mesmos argumentos.
4. **Preparar skills** — exige `SKILL.md` para cada nome em `BRAIN_SKILLS` e copia a origem para staging com `rsync -a --delete`.
5. **Instalar skills** — espelha a staging para `.claude/skills/<skill>/` e `.agents/skills/<skill>/`. `.github/skills/` pertence ao fluxo de `package-brain.sh`.
6. **Remover legado** — apaga `.claude/skills/<skill>/` e `.agents/skills/<skill>/` para cada nome em `LEGACY_SKILLS` e cada arquivo de `LEGACY_AGENT_FILES` (agentes em `.claude/agents/`, `.opencode/agents/` e `.codex/agents/`).
7. **Migrar diretórios** — `migrate_root_dir_to_docs` move `plan/` e `flow/` da raiz para `docs/` com `rsync -a` e remove o diretório antigo.

### Caminhos alternativos

- **Skill ausente na origem:** o script encerra antes de instalar qualquer skill.
- **Clone indisponível:** `set -e` encerra e o trap limpa o diretório temporário.
- **Legado ou diretórios antigos ausentes:** as etapas 6 e 7 não fazem nenhuma alteração.

## Arquivos Envolvidos

| Camada | Arquivo | Responsabilidade |
|--------|---------|------------------|
| Script | `sync-brain.sh` | Clone, auto-atualização, validação, staging, cópia, limpeza e migração |
| Skills de origem | `plugins/brain-flows/skills/<skill>/SKILL.md` | Conteúdo distribuível das duas skills |
| Destinos | `.claude/skills/<skill>/`, `.agents/skills/<skill>/` | Espelhos exatos das skills |

## Regras de Negócio Relevantes

- **Lista fechada** — somente nomes em `BRAIN_SKILLS` são sincronizados.
- **Limpeza restrita** — só os nomes exatos de `LEGACY_SKILLS` e `LEGACY_AGENT_FILES` são apagados; outras skills e agentes do consumidor permanecem.
- **Espelhamento** — `rsync --delete` remove arquivos que desapareceram da skill na origem.
- **Auto-atualização** — diferença no próprio script provoca substituição e reexecução antes da sincronização.

## Dependências Externas

- `git`, `rsync` e `mktemp`; acesso de rede quando `SOURCE_REPO` é remoto.

## Observações

- O script usa o próprio diretório como raiz do repositório consumidor, mesmo quando invocado de outro lugar.
