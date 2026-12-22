#!/usr/bin/env bash
# codex-setup — turn a cloned ShadowDesk folder into a CODEX folder.
#
# The clone ships for Claude Code: instructions in CLAUDE.md, a .claude/ folder with Claude-only
# skills, settings and the Claude key script. Codex reads none of it, so leaving it there gives the
# client a folder full of files their agent ignores, and two competing instruction files.
#
#   CLAUDE.md          -> AGENTS.md written (what Codex reads); CLAUDE.md moved to a backup
#   .claude/skills/*   -> any skill the client made moves to .agents/skills/ (day-one stays behind:
#                         it installs a Claude plugin). begin-session and capture-voice arrive
#                         Codex-ready from codex-switch.sh.
#   .claude/           -> moved to ~/.shadowdesk/claude-backup-<time>/, never deleted
#   SKILLS.md, CONNECTIONS.md, references/, learn/ -> Claude wording changed to Codex wording
#   an older AGENTS.md / .gitignore (a first-version Codex folder) -> the memory/ line and the two
#                         per-machine ignore lines are added once; nothing else in them changes
#
# Run it from inside the SecondBrain folder, once, before codex-switch.sh --here:
#   bash codex/codex-setup.sh
set -euo pipefail

die() { echo "STOP: $*" >&2; exit 1; }

[ -f SKILLS.md ] && [ -d references ] || die "run this from the top of your SecondBrain folder (the one with SKILLS.md)."

BASE="${USERPROFILE:+$(cygpath "$USERPROFILE" 2>/dev/null || printf '%s' "${USERPROFILE//\\//}")}"
BASE="${BASE:-$HOME}"
BACKUP="$BASE/.shadowdesk/claude-backup-$(date +%Y%m%d-%H%M%S)"

# AGENTS.md is the whole point: Codex reads it, CLAUDE.md it ignores.
if [ -f AGENTS.md ]; then
  echo "kept:    AGENTS.md (already here, not touched)"
elif [ -f codex/AGENTS.md ]; then
  cp codex/AGENTS.md AGENTS.md
  echo "created: AGENTS.md"
else
  curl -fsSL -o AGENTS.md \
    https://raw.githubusercontent.com/n-widmer/shadowdesk-template/main/codex/AGENTS.md \
    || die "could not get AGENTS.md. Check the internet connection."
  echo "created: AGENTS.md (downloaded)"
fi

# A folder set up before 09/18 kept its first AGENTS.md, which never tells Codex where memory lives.
# Add that one line at the end of section 2 and change nothing else. (The coach offers the standing
# sections itself, with the client's yes.)
MEMLINE='My memory lives in `memory/` in this folder: read `memory/MEMORY.md` when you start, and add to it when you learn something that should last.'
if ! grep -q 'memory/MEMORY.md' AGENTS.md; then
  awk -v line="$MEMLINE" '/^## 3\./ && !done { print line; print ""; done = 1 } { print } END { if (!done) { print ""; print line } }' \
    AGENTS.md > AGENTS.md.tmp && mv AGENTS.md.tmp AGENTS.md
  echo "updated: AGENTS.md now tells Codex to read memory/"
fi

# Same for an older .gitignore: private/ holds the coach's client names and figures, and
# .codex/hooks.json is registered per machine with an absolute path. Neither belongs in the backup.
touch .gitignore
for pat in private/ .codex/hooks.json; do
  # grep -c, not -q: -q can exit before tr finishes, and pipefail would read that as "not found".
  tr -d '\r' < .gitignore | grep -cxF "$pat" >/dev/null || { printf '\n%s\n' "$pat" >> .gitignore; echo "updated: .gitignore now leaves out $pat"; }
done

# Skills the client built while on Claude keep working in Codex: same file format.
mkdir -p .agents/skills memory
[ -f memory/MEMORY.md ] || printf '# Memory\n' > memory/MEMORY.md
if [ -d .claude/skills ]; then
  for dir in .claude/skills/*/; do
    [ -f "$dir/SKILL.md" ] || continue
    name="$(basename "$dir")"
    [ "$name" = "day-one" ] && continue
    if [ ! -d ".agents/skills/$name" ]; then
      cp -R "$dir" ".agents/skills/$name"
      # The template's own two skills are Nick's: mark them so the installer knows it may replace
      # them with their Codex versions. Anything else here is the client's and is never marked.
      case "$name" in begin-session|capture-voice) : > ".agents/skills/$name/.shadowdesk-managed" ;; esac
      echo "kept:    $name -> .agents/skills/"
    fi
  done
fi

# Move, never delete: anything the client had in .claude/ can be recovered from the backup.
if [ -d .claude ] || [ -f CLAUDE.md ]; then
  mkdir -p "$BACKUP"
  if [ -d .claude ]; then mv .claude "$BACKUP/.claude"; echo "moved:   .claude/ -> $BACKUP"; fi
  if [ -f CLAUDE.md ]; then mv CLAUDE.md "$BACKUP/CLAUDE.md"; echo "moved:   CLAUDE.md -> $BACKUP"; fi
fi

# Codex reads AGENTS.md in each folder from the project root down, never CLAUDE.md. Rename any other
# CLAUDE.md a skill created (the clients/ rollup, per-client notes). If that folder already has an
# AGENTS.md, keep it and park the CLAUDE.md in the backup instead of merging two sets of rules.
find . -name CLAUDE.md -not -path './.git/*' -not -path './.agents/*' 2>/dev/null | while IFS= read -r f; do
  d="$(dirname "$f")"
  if [ -f "$d/AGENTS.md" ]; then
    mkdir -p "$BACKUP/$d" && mv "$f" "$BACKUP/$d/CLAUDE.md" && echo "moved:   $f -> backup ($d/AGENTS.md already existed)"
  else
    mv "$f" "$d/AGENTS.md" && echo "renamed: $f -> $d/AGENTS.md"
  fi
done

# The client's own docs still talk about Claude. Same wording rules the skills get at build time.
translated=0
for f in SKILLS.md CONNECTIONS.md README.md $(find references learn -type f -name '*.md' 2>/dev/null); do
  [ -f "$f" ] || continue
  before="$(cat "$f")"
  perl -pi -e '
    s#`?/shadowdesk:update`?#`\$update`#g;
    s#`?/shadowdesk:adapt( [a-z<>-]+)?`?#`\$adapt$1`#g;
    s#`/shadowdesk:`#`\$`#g;
    s#/shadowdesk:([a-z0-9-]+)#\$$1#g;
    s#\.claude/skills/#.agents/skills/#g;
    s#CLAUDE\.md#AGENTS.md#g;
    s#Claude desktop app#ChatGPT desktop app#g;
    s#Claude Code#Codex#g;
    s#\bClaude\b#Codex#g;
  ' "$f"
  [ "$before" = "$(cat "$f")" ] || translated=$((translated + 1))
done
echo "updated: $translated doc(s) now say Codex instead of Claude"

echo
echo "Done. Next: bash codex/codex-switch.sh --here <code>, then fill in section 1 of AGENTS.md."
