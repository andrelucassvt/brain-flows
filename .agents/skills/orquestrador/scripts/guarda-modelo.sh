#!/usr/bin/env bash
# Hook PreToolUse da skill orquestrador: roda antes de cada chamada da ferramenta Agent.
# Bloqueia (saída 2) Fable/Mythos como pai ou filho, e agentes orq-* fora de uma sessão Opus.
# Sem jq de propósito: o script roda em qualquer projeto consumidor. Aspas dentro do
# prompt chegam escapadas no JSON, então o texto do briefing não casa com os padrões.

set -uo pipefail

entrada="$(cat)"

modelos="$(grep -oE '"model"[[:space:]]*:[[:space:]]*"[^"]*"' <<<"$entrada" || true)"

if grep -qiE 'fable|mythos' <<<"$modelos"; then
  echo "Orquestrador: Fable está fora desta orquestração. Use haiku, sonnet ou opus no subagente; se a própria sessão estiver em Fable, peça ao usuário para rodar /model opus." >&2
  exit 2
fi

# No plugin, o agente chega com prefixo (brain-flows:orq-...).
# O modelo da sessão vem como ID completo (claude-...); o do subagente, como alias.
# Modelo ausente ou desconhecido passa: versões antigas do Claude Code não o informam.
if grep -qE '"subagent_type"[[:space:]]*:[[:space:]]*"([^":]+:)?orq-' <<<"$entrada" &&
  grep -qiE 'claude-(sonnet|haiku)' <<<"$modelos"; then
  echo "Orquestrador: a sessão principal precisa estar em Opus. Peça ao usuário para rodar /model opus e pare aqui." >&2
  exit 2
fi

exit 0
