#!/usr/bin/env bash
# Busca as três skills do Brain Flows no repositório-fonte e as instala em:
#   .claude/skills/
#   .agents/skills/
# Os subagentes da skill orquestrador vão para .claude/agents/ (só Claude Code).
# Também remove skills e agentes de versões anteriores que deixaram de existir.
#   chmod +x sync-brain.sh
#   ./sync-brain.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_NAME="$(basename "${BASH_SOURCE[0]}")"
SOURCE_REPO="${SOURCE_REPO:-https://github.com/andrelucassvt/brain-flows.git}"
SOURCE_BRANCH="${SOURCE_BRANCH:-main}"
SOURCE_SKILLS_PATH="${SOURCE_SKILLS_PATH:-plugins/brain-flows/skills}"
SOURCE_AGENTS_PATH="${SOURCE_AGENTS_PATH:-plugins/brain-flows/agents}"
BRAIN_SKILLS=(flow flow-init orquestrador)
BRAIN_AGENTS=(orq-leitor orq-implementador orq-especialista)
LEGACY_SKILLS=(brainstorming writing-plan executing-plan)
LEGACY_AGENT_FILES=(
  .claude/agents/brain-agent-loop.md
  .claude/agents/brain-agent-loop-exec.md
  .claude/agents/brain-goal.md
  .opencode/agents/brain-goal.md
  .codex/agents/brain-goal.toml
)
TARGET_SKILLS_DIRS=(
  "$SCRIPT_DIR/.claude/skills"
  "$SCRIPT_DIR/.agents/skills"
)

TMP_DIR="$(mktemp -d)"
SOURCE_DIR="$TMP_DIR/source"
STAGING_DIR="$TMP_DIR/skills"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "⬇️  Buscando skills de $SOURCE_REPO ($SOURCE_BRANCH:$SOURCE_SKILLS_PATH)..."
git clone --depth 1 --branch "$SOURCE_BRANCH" "$SOURCE_REPO" "$SOURCE_DIR" --quiet

# ── Auto-atualização do script ─────────────────────────────
SCRIPT_SRC="$SOURCE_DIR/$SCRIPT_NAME"
if [ -f "$SCRIPT_SRC" ]; then
  if ! diff -q "$SCRIPT_SRC" "$SCRIPT_DIR/$SCRIPT_NAME" > /dev/null 2>&1; then
    echo "🔄 Nova versão do script encontrada. Atualizando e reiniciando..."
    cp "$SCRIPT_SRC" "$SCRIPT_DIR/$SCRIPT_NAME"
    chmod +x "$SCRIPT_DIR/$SCRIPT_NAME"
    cleanup
    trap - EXIT
    exec "$SCRIPT_DIR/$SCRIPT_NAME" "$@"
  fi
fi

echo "📁 Preparando as skills do Brain Flows..."
for skill in "${BRAIN_SKILLS[@]}"; do
  source_skill_dir="$SOURCE_DIR/$SOURCE_SKILLS_PATH/$skill"
  staging_skill_dir="$STAGING_DIR/$skill"

  if [ ! -f "$source_skill_dir/SKILL.md" ]; then
    echo "  ❌ Skill ausente no repositório-fonte: $SOURCE_SKILLS_PATH/$skill" >&2
    exit 1
  fi

  mkdir -p "$staging_skill_dir"
  rsync -a --delete "$source_skill_dir/" "$staging_skill_dir/"
  echo "  ✅ $skill"
done

for agent in "${BRAIN_AGENTS[@]}"; do
  if [ ! -f "$SOURCE_DIR/$SOURCE_AGENTS_PATH/$agent.md" ]; then
    echo "  ❌ Subagente ausente no repositório-fonte: $SOURCE_AGENTS_PATH/$agent.md" >&2
    exit 1
  fi
done

echo "📥 Atualizando destinos locais..."
for target_skills_dir in "${TARGET_SKILLS_DIRS[@]}"; do
  mkdir -p "$target_skills_dir"

  for skill in "${BRAIN_SKILLS[@]}"; do
    mkdir -p "$target_skills_dir/$skill"
    rsync -a --delete "$STAGING_DIR/$skill/" "$target_skills_dir/$skill/"
  done

  echo "  ✅ ${target_skills_dir#"$SCRIPT_DIR/"}"
done

# Copia arquivo a arquivo: o projeto pode ter subagentes próprios nesta pasta.
mkdir -p "$SCRIPT_DIR/.claude/agents"
for agent in "${BRAIN_AGENTS[@]}"; do
  cp "$SOURCE_DIR/$SOURCE_AGENTS_PATH/$agent.md" "$SCRIPT_DIR/.claude/agents/"
done
echo "  ✅ .claude/agents (orq-*)"

echo "✅ Brain Flows sincronizado em .claude/skills/, .agents/skills/ e .claude/agents/."

echo "🧹 Removendo skills e agentes descontinuados..."
for target_skills_dir in "${TARGET_SKILLS_DIRS[@]}"; do
  for skill in "${LEGACY_SKILLS[@]}"; do
    if [ -d "$target_skills_dir/$skill" ]; then
      rm -rf "$target_skills_dir/$skill"
      echo "  🗑️  ${target_skills_dir#"$SCRIPT_DIR/"}/$skill"
    fi
  done
done

for agent_file in "${LEGACY_AGENT_FILES[@]}"; do
  if [ -f "$SCRIPT_DIR/$agent_file" ]; then
    rm -f "$SCRIPT_DIR/$agent_file"
    echo "  🗑️  $agent_file"
  fi
done

migrate_root_dir_to_docs() {
  local name="$1"
  local old_dir="$SCRIPT_DIR/$name"
  local new_dir="$SCRIPT_DIR/docs/$name"

  if [ -d "$old_dir" ]; then
    mkdir -p "$new_dir"
    rsync -a "$old_dir/" "$new_dir/"
    rm -rf "$old_dir"
    echo "  ✅ $name/ → docs/$name/"
  fi
}

echo "🗂️  Verificando estrutura antiga (plan/ e flow/ na raiz)..."
migrate_root_dir_to_docs "plan"
migrate_root_dir_to_docs "flow"
