#!/usr/bin/env bash
# Bootstrap for the official Flutter and Dart agent skills.
#
# Skills are installed into .agents/skills/ (gitignored); their origin is
# recorded in .agents/skills-lock.json (committed).
#
# The `skills` CLI hardcodes skills-lock.json to the current working directory,
# so this script drives `skills add` directly from the lockfile instead of using
# `experimental_install`, then moves the CLI's freshly written lock back into
# .agents/. That keeps a single source of truth inside .agents/.
#
# Idempotent: running it with the skills already present is a no-op.
#
#   .agents/install-skills.sh          # install the locked skills that are missing
#   .agents/install-skills.sh --check  # verify only, exit 1 if any is missing
#   .agents/install-skills.sh --update # re-resolve from upstream, refresh the lock

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENTS_DIR="$REPO_ROOT/.agents"
LOCKFILE="$AGENTS_DIR/skills-lock.json"
ROOT_LOCK="$REPO_ROOT/skills-lock.json"
SKILLS_DIR="$AGENTS_DIR/skills"
SOURCES=("flutter/agent-plugins" "dart-lang/skills")

cd "$REPO_ROOT"

command -v node >/dev/null || { echo "skills: node is required (ships with npx)." >&2; exit 1; }

# The CLI rewrites the root lockfile on every add. Sweep it unless install()
# has already moved it into .agents/.
cleanup() { rm -f "$ROOT_LOCK"; }
trap cleanup EXIT

# Prints "<installed>/<total>" from the lockfile. No lockfile: "0/0".
skill_status() {
  if [[ ! -f "$LOCKFILE" ]]; then
    echo "0/0"
    return
  fi
  node -e '
    const fs = require("fs"), path = require("path");
    const lock = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const names = Object.keys(lock.skills ?? {});
    const have = names.filter((n) =>
      fs.existsSync(path.join(process.argv[2], n, "SKILL.md"))).length;
    console.log(`${have}/${names.length}`);
  ' "$LOCKFILE" "$SKILLS_DIR"
}

# One tab-separated line per source that still has missing skills:
# "<source>\t<skill> <skill> ...". Nothing to do prints no lines.
missing_by_source() {
  node -e '
    const fs = require("fs"), path = require("path");
    const lock = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const dir = process.argv[2];
    const bySource = {};
    for (const [name, entry] of Object.entries(lock.skills ?? {})) {
      if (fs.existsSync(path.join(dir, name, "SKILL.md"))) continue;
      (bySource[entry.source] ??= []).push(name);
    }
    for (const [source, names] of Object.entries(bySource))
      console.log(`${source}\t${names.join(" ")}`);
  ' "$LOCKFILE" "$SKILLS_DIR"
}

# Installs every skill in the given source, refreshing the lock as a side effect.
add_source() {
  npx --yes skills add "$1" --skill '*' --agent universal --yes
}

status="$(skill_status)"
have="${status%%/*}"
total="${status#*/}"

if [[ "${1:-}" == "--update" ]]; then
  echo "skills: re-resolving from upstream…"
  for source in "${SOURCES[@]}"; do
    add_source "$source"
  done
  mv -f "$ROOT_LOCK" "$LOCKFILE"
elif [[ ! -f "$LOCKFILE" ]]; then
  echo "skills: no lockfile, resolving from upstream…"
  for source in "${SOURCES[@]}"; do
    add_source "$source"
  done
  mv -f "$ROOT_LOCK" "$LOCKFILE"
else
  if [[ "$total" -gt 0 && "$have" -eq "$total" ]]; then
    echo "skills: $have/$total already installed in .agents/skills/ — nothing to do."
    exit 0
  fi
  if [[ "${1:-}" == "--check" ]]; then
    echo "skills: $have/$total installed — bootstrap required." >&2
    exit 1
  fi
  echo "skills: $have/$total installed, completing…"
  # The CLI merges into the root lock rather than replacing it, so seed it from
  # the canonical copy first; otherwise each add writes a lock of its own and
  # the last one drops every skill handled by the previous one.
  cp -f "$LOCKFILE" "$ROOT_LOCK"
  # npx reads stdin, which would swallow the rest of the loop; </dev/null keeps
  # the while loop fed. $names is unquoted on purpose: it must split into
  # separate argv entries.
  while IFS=$'\t' read -r source names; do
    npx --yes skills add "$source" --skill $names --agent universal --yes </dev/null
  done < <(missing_by_source)
  mv -f "$ROOT_LOCK" "$LOCKFILE"
fi

status="$(skill_status)"
have="${status%%/*}"
total="${status#*/}"

if [[ "$total" -gt 0 && "$have" -eq "$total" ]]; then
  echo "skills: $have/$total ready in .agents/skills/."
  echo "skills: restart your agent so it loads them."
  exit 0
fi

echo "skills: incomplete install ($have/$total)." >&2
exit 1
