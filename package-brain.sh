#!/usr/bin/env bash
# Distribui as três skills locais de .claude/skills/ para os espelhos por
# plataforma e para o diretório distribuível do plugin, e os subagentes de
# .claude/agents/ para plugins/brain-flows/agents/.
#
# .claude/skills/ é a fonte de verdade da edição local; sync-brain.sh só
# atualiza .claude/ e .agents/ a partir do repositório remoto, então .github/
# depende deste script para não ficar defasado.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_SKILLS_DIR="$SCRIPT_DIR/.claude/skills"
BRAIN_SKILLS=(flow flow-init orquestrador)
BRAIN_AGENTS=(orq-leitor orq-implementador orq-especialista)
TARGET_SKILLS_DIRS=(
  "$SCRIPT_DIR/.agents/skills"
  "$SCRIPT_DIR/.github/skills"
  "$SCRIPT_DIR/plugins/brain-flows/skills"
)
TARGET_AGENTS_DIR="$SCRIPT_DIR/plugins/brain-flows/agents"
STAGING_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$STAGING_DIR"
}
trap cleanup EXIT

for skill in "${BRAIN_SKILLS[@]}"; do
  source_skill_dir="$SOURCE_SKILLS_DIR/$skill"
  staging_skill_dir="$STAGING_DIR/$skill"

  if [ ! -f "$source_skill_dir/SKILL.md" ]; then
    echo "Fonte ausente: .claude/skills/$skill/SKILL.md" >&2
    echo "Execute ./sync-brain.sh antes de empacotar." >&2
    exit 1
  fi

  mkdir -p "$staging_skill_dir"
  rsync -a --delete "$source_skill_dir/" "$staging_skill_dir/"
done

for agent in "${BRAIN_AGENTS[@]}"; do
  if [ ! -f "$SCRIPT_DIR/.claude/agents/$agent.md" ]; then
    echo "Fonte ausente: .claude/agents/$agent.md" >&2
    exit 1
  fi
done

for target_skills_dir in "${TARGET_SKILLS_DIRS[@]}"; do
  mkdir -p "$target_skills_dir"
  rsync -a --delete "$STAGING_DIR/" "$target_skills_dir/"
  echo "  ✅ ${target_skills_dir#"$SCRIPT_DIR/"}"
done

rm -rf "$TARGET_AGENTS_DIR"
mkdir -p "$TARGET_AGENTS_DIR"
for agent in "${BRAIN_AGENTS[@]}"; do
  cp "$SCRIPT_DIR/.claude/agents/$agent.md" "$TARGET_AGENTS_DIR/"
done
echo "  ✅ ${TARGET_AGENTS_DIR#"$SCRIPT_DIR/"}"

echo "📦 Skills e subagentes distribuídos a partir de .claude/."

echo "🔍 Conferindo versão única (3 skills + 2 manifestos)..."
DIVERGENT="$({ grep -h -o 'version: "[0-9.]*"' "$SOURCE_SKILLS_DIR"/*/SKILL.md; grep -h -o '"version": "[0-9.]*"' "$SCRIPT_DIR"/plugins/brain-flows/.claude-plugin/plugin.json "$SCRIPT_DIR"/plugins/brain-flows/.codex-plugin/plugin.json; } | grep -o '[0-9][0-9.]*' | sort -u)"
if [ "$(printf '%s\n' "$DIVERGENT" | wc -l)" -ne 1 ]; then
  echo "Versões divergentes — rode ./bump-brain.sh <versão>:" >&2
  printf '%s\n' "$DIVERGENT" >&2
  exit 1
fi
echo "🔖 Versão única: $DIVERGENT"
