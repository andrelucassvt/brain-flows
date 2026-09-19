#!/usr/bin/env bash
# Atualiza a versão das cinco skills e dos dois manifestos de plugin.
#   ./bump-brain.sh 2.2.0
#
# A versão vive em sete lugares: `metadata.version` nos cinco `SKILL.md`
# e `version` nos dois `plugin.json` (Claude e Codex). Editar à mão um
# deles e esquecer outro é o erro que este script elimina.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BRAIN_SKILLS=(brainstorming flow flow-init writing-plan executing-plan)
PLUGIN_JSONS=(
  "$SCRIPT_DIR/plugins/brain-flows/.claude-plugin/plugin.json"
  "$SCRIPT_DIR/plugins/brain-flows/.codex-plugin/plugin.json"
)

if [ "${1:-}" = "" ]; then
  echo "Uso: ./bump-brain.sh <versão>  (ex.: ./bump-brain.sh 2.2.0)" >&2
  exit 1
fi

VERSION="$1"
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Versão inválida: '$VERSION' — esperado X.Y.Z (ex.: 2.2.0)." >&2
  exit 1
fi

for skill in "${BRAIN_SKILLS[@]}"; do
  skill_file="$SCRIPT_DIR/.claude/skills/$skill/SKILL.md"
  if [ ! -f "$skill_file" ]; then
    echo "Fonte ausente: .claude/skills/$skill/SKILL.md" >&2
    exit 1
  fi
  sed -i.bak -e "s/^\\( *\\)version: \".*\"/\\1version: \"$VERSION\"/" "$skill_file"
  rm -f "$skill_file.bak"
  echo "  ✅ $skill → $VERSION"
done

for plugin_json in "${PLUGIN_JSONS[@]}"; do
  if [ ! -f "$plugin_json" ]; then
    echo "Manifesto ausente: ${plugin_json#"$SCRIPT_DIR/"}" >&2
    exit 1
  fi
  sed -i.bak -e "s/\"version\": \".*\"/\"version\": \"$VERSION\"/" "$plugin_json"
  rm -f "$plugin_json.bak"
  echo "  ✅ ${plugin_json#"$SCRIPT_DIR/"} → $VERSION"
done

echo "🔍 Conferindo divergência nos sete lugares..."
DIVERGENT="$({ grep -h -o 'version: "[0-9.]*"' "$SCRIPT_DIR"/.claude/skills/*/SKILL.md; grep -h -o '"version": "[0-9.]*"' "${PLUGIN_JSONS[@]}"; } | grep -o '[0-9][0-9.]*' | sort -u)"
if [ "$(printf '%s\n' "$DIVERGENT" | wc -l)" -ne 1 ]; then
  echo "Versões divergentes após o bump:" >&2
  printf '%s\n' "$DIVERGENT" >&2
  exit 1
fi

echo "🔖 Versão única: $VERSION (5 skills + 2 manifestos). Rode ./package-brain.sh para propagar."
