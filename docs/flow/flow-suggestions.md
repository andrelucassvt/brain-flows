---
generated_at: 2026-07-22
source_commit: a061589
source_state: dirty
verified_at: 2026-10-30
status: current
---

# Sugestões de Flows a Documentar

> Gerado em 2026-07-22. Invoque a skill `flow` para criar qualquer um destes flows.
> Observação: cada skill já é autodescrita em seu próprio `SKILL.md`, então um flow completo só agrega valor se o processo interno da skill for depurado ou estendido.

## Flows Sugeridos

### Skill `flow-init`
**Arquivo a criar:** `docs/flow/flow-init.md`
**Resumo:** Documenta como a skill varre o repositório, gera `docs/flow/project-structure.md`, delega flows de features em paralelo quando possível (com fallback sequencial), decide entre flows completos ou sugestões e atualiza `AGENTS.md`/`CLAUDE.md` pelo guia.

---

### Skill `flow`
**Arquivo a criar:** `docs/flow/flow.md`
**Resumo:** Documenta como a skill rastreia uma feature do ponto de entrada à camada de dados, podendo delegar a varredura a subagente somente-leitura com fallback direto, e produz `docs/flow/<nome>.md` com ordem, arquivos e regras de negócio.

---

### Script `package-brain.sh`
**Arquivo a criar:** `docs/flow/package-brain.md`
**Resumo:** Documenta a distribuição das duas skills de `.claude/skills/` para `.agents/skills/`, `.github/skills/` e `plugins/brain-flows/skills/` via staging e `rsync --delete`, com conferência de versão única — contrapartida do fluxo já documentado em `sync-brain.md`.

## Já documentados

- `docs/flow/project-structure.md` — Estrutura geral do projeto
- `docs/flow/sync-brain.md` — Sincronização das skills via `sync-brain.sh`
