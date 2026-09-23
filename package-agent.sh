#!/usr/bin/env bash
# Gera três definições locais e autossuficientes a partir do mesmo procedimento.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE="$SCRIPT_DIR/agents/brain-goal.md"
CLAUDE_TARGET="$SCRIPT_DIR/.claude/agents/brain-goal.md"
OPENCODE_TARGET="$SCRIPT_DIR/.opencode/agents/brain-goal.md"
CODEX_TARGET="$SCRIPT_DIR/.codex/agents/brain-goal.toml"

if [ ! -f "$SOURCE" ]; then
  echo "Fonte ausente: agents/brain-goal.md" >&2
  exit 1
fi

# TOML multiline literal não permite esta sequência dentro do conteúdo.
if grep -Fq "'''" "$SOURCE"; then
  echo "A fonte contém uma sequência incompatível com o TOML literal do Codex." >&2
  exit 1
fi

mkdir -p "$(dirname "$CLAUDE_TARGET")" "$(dirname "$OPENCODE_TARGET")" "$(dirname "$CODEX_TARGET")"

if ! {
  printf '%s\n' '---' 'name: brain-goal' 'description: Conduz uma mudança de ponta a ponta com autonomia explícita: decide o design, cria o plano, implementa e verifica sem pedir aprovação entre as skills. Use somente quando o usuário pedir o ciclo completo sem pausas; não use para brainstorming, planejamento ou execução isolados.' '---' ''
  cat "$SOURCE"
} > "$CLAUDE_TARGET"; then
  echo "Falha ao gerar .claude/agents/brain-goal.md" >&2
  exit 1
fi

if ! {
  printf '%s\n' '---' 'description: Executa brainstorming, plano e implementação com decisões próprias quando o usuário pedir autonomia explícita para o ciclo completo.' 'mode: subagent' '---' ''
  cat "$SOURCE"
} > "$OPENCODE_TARGET"; then
  echo "Falha ao gerar .opencode/agents/brain-goal.md" >&2
  exit 1
fi

if ! {
  printf '%s\n' 'name = "brain-goal"' 'description = "Executa brainstorming, plano e implementação com decisões próprias quando o usuário pedir autonomia explícita para o ciclo completo."' "developer_instructions = '''"
  cat "$SOURCE"
  printf '%s\n' "'''"
} > "$CODEX_TARGET"; then
  echo "Falha ao gerar .codex/agents/brain-goal.toml" >&2
  exit 1
fi

echo "✅ brain-goal gerado para Claude Code, OpenCode e Codex."
