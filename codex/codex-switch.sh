#!/usr/bin/env bash
# codex-switch — install (or update) the paid ShadowDesk toolkit for a CODEX client.
#
# The Claude path installs a Claude Code plugin. Codex reads the same Agent Skills format from
# .agents/skills, so this copies skills there. The skills are already written for Codex: the
# publish step (AIOS-plugin/build.mjs) builds a Codex edition next to the Claude plugin in the
# private repo and refuses to ship it if any Claude-only wording is left. This script only copies
# that edition and fills in the paths that differ per machine.
#
# Secrets: the client's CODE is saved (reusable, revocable, not a token). The GitHub token is
# fetched fresh each run, handed to git through the environment (never argv, never .git/config,
# never a credential helper), and dropped when the clone finishes.
#
#   bash codex-switch.sh <code>          first install, saves the code
#   bash codex-switch.sh                 update, reuses the saved code
#   bash codex-switch.sh --here [code]   install into ./.agents/skills (this project, backed up with
#                                        it) instead of ~/.agents/skills, and keep updating there
set -euo pipefail

die() { echo "STOP: $*" >&2; exit 1; }

# The two overrides exist for the sealed tests only: a LOCAL copy of the marketplace, a key server
# on THIS machine. A remote value is refused, or a stray environment variable would point the daily
# update at somebody else's repo, or send the client's code to somebody else's server.
API="https://www.shadowdesk.ai/api/key"
case "${SHADOWDESK_KEY_API:-}" in
  "") ;;
  http://127.0.0.1[:/]*|http://localhost[:/]*) API="$SHADOWDESK_KEY_API" ;;
  *) die "SHADOWDESK_KEY_API may only point at this computer. Unset it and try again." ;;
esac
REPO_URL="https://github.com/n-widmer/shadowdesk-marketplace.git"
LOCAL_MKT=""
case "${SHADOWDESK_MKT_URL:-}" in
  "") ;;
  /*|[A-Za-z]:/*|file://*) REPO_URL="$SHADOWDESK_MKT_URL"; LOCAL_MKT=1 ;;
  *) die "SHADOWDESK_MKT_URL may only be a folder on this computer. Unset it and try again." ;;
esac
REF="${SHADOWDESK_MKT_REF:-}"   # test a staged branch before it reaches main

# Windows: Git Bash's $HOME is usually %USERPROFILE%, but a set HOME env var wins. Codex reads the
# real user profile, so prefer USERPROFILE when it is present.
base_dir() {
  if [ -n "${USERPROFILE:-}" ]; then
    if command -v cygpath >/dev/null 2>&1; then cygpath "$USERPROFILE"; else printf '%s' "${USERPROFILE//\\//}"; fi
  else
    printf '%s' "$HOME"
  fi
}
# Paths written INTO skill files must work from PowerShell and Node too, not just Git Bash:
# C:/Users/... (cygpath -m) does, /c/Users/... does not.
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
# sed replacement text: escape the characters sed treats specially (a Windows name can hold &).
sed_escape() { printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'; }

BASE="$(base_dir)"
STATE="$BASE/.shadowdesk"
TOOLKIT="$STATE/toolkit"
DATA="$STATE/data"
GLOBAL_SKILLS="$BASE/.agents/skills"
KEYFILE="$STATE/key"
TARGETFILE="$STATE/skills-dir"
MANIFEST="$STATE/installed-skills"
MARK=".shadowdesk-managed"

# --- where the skills go -------------------------------------------------------------------------
if [ "${1:-}" = "--here" ]; then
  shift
  # Only ever pin to a ShadowDesk folder. Run from a subfolder or anywhere else, this used to plant a
  # second full copy there and move all future updates to it.
  # SKILLS.md + references/ only exist at the root. AGENTS.md alone is not enough: client subfolders
  # get their own AGENTS.md.
  if [ ! -f SKILLS.md ] || [ ! -d references ]; then
    die "run --here from the top of your ShadowDesk folder (the one with SKILLS.md). You are in: $(pwd)"
  fi
  [ "$(pwd -P)" != "$(cd "$BASE" && pwd -P)" ] || die "--here was run from your home folder, not your ShadowDesk folder."
  SKILLS="$(pwd)/.agents/skills"
elif [ -f "$TARGETFILE" ]; then
  SKILLS="$(cat "$TARGETFILE")"
else
  SKILLS="$GLOBAL_SKILLS"
fi
PREVIOUS_SKILLS="$( [ -f "$TARGETFILE" ] && cat "$TARGETFILE" || printf '%s' "$GLOBAL_SKILLS")"

CODE="${1:-}"
if [ -z "$CODE" ] && [ -f "$KEYFILE" ]; then CODE="$(cat "$KEYFILE")"; fi

command -v git >/dev/null 2>&1 || die "Git is not installed. Install Git first, then re-run."
command -v curl >/dev/null 2>&1 || die "curl is not available. On Windows use Git Bash, not PowerShell."
command -v node >/dev/null 2>&1 || echo "note: Node is not installed, so the toolkit cannot update itself or run \$update. Install it from nodejs.org, then run this line again." >&2

TMP="$(mktemp -d)"
# A kill (the startup check gives up after 75s) must END the run, not let it carry on with the
# download folder gone and half the skills copied. bash runs a TERM trap and then continues unless
# the trap exits.
trap 'rm -rf "$TMP"' EXIT
trap 'rm -rf "$TMP"; exit 1' INT TERM HUP

# --- download the Codex edition -------------------------------------------------------------------
# Git gives up on its own when the connection stalls, so the caller's timeout is a backstop and not
# the only thing that can end a hung clone (a killed bash leaves git holding the pipes).
export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS= SSH_ASKPASS= GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=20
GITERR="$TMP/git.err"
# The clone runs quietly; say something first so a person at a terminal knows it is working. Only
# at a terminal: the startup check reads this output and must stay clean.
[ -t 1 ] && echo "Downloading your ShadowDesk toolkit, about a minute..."
if [ -n "$LOCAL_MKT" ]; then
  # Test harness: a local copy of the private repo, no key exchange.
  git -c core.autocrlf=false -c core.eol=lf clone --quiet --depth 1 ${REF:+--branch=$REF} "$REPO_URL" "$TMP/mkt" \
    || die "could not read the test marketplace at $REPO_URL"
else
  [ -n "$CODE" ] || die "no code. Run: bash codex-switch.sh <your-code>"
  TOKEN="$(curl -fsSL --connect-timeout 10 --max-time 30 "$API?k=$CODE")" || {
    case $? in
      6|7|28|35) die "could not reach shadowdesk.ai. Check the internet connection, then try again." ;;
      *) die "that code was not accepted. If it was typed by hand, check it letter by letter (it mixes l, I and 1). Still failing: ask Nick for a fresh one." ;;
    esac
  }
  case "$TOKEN" in
    github_pat_*|ghp_*) ;;
    *) die "shadowdesk.ai did not return a usable key. Tell Nick." ;;
  esac
  AUTH="$(printf 'x-access-token:%s' "$TOKEN" | base64 | tr -d '\n')"
  unset TOKEN
  GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="http.https://github.com/.extraHeader" \
  GIT_CONFIG_VALUE_0="Authorization: Basic $AUTH" \
    git -c credential.helper= -c core.autocrlf=false -c core.eol=lf \
      clone --quiet --depth 1 ${REF:+--branch=$REF} "$REPO_URL" "$TMP/mkt" 2>"$GITERR" \
    || {
      unset AUTH
      if grep -qiE 'Authentication failed|HTTP 401|HTTP 403|not found' "$GITERR" 2>/dev/null; then
        die "that code was not accepted by the toolkit library. It may have expired; ask Nick for a fresh one."
      fi
      die "could not download the toolkit. Check the internet connection, then tell Nick."
    }
  unset AUTH
fi

EDITION="$TMP/mkt/codex"
[ -d "$EDITION/skills" ] || die "the toolkit download has no Codex edition yet. Tell Nick."

# --- install --------------------------------------------------------------------------------------
mkdir -p "$SKILLS" "$DATA"

R_TOOLKIT="$(sed_escape "$(native "$TOOLKIT")")"
R_SKILLS="$(sed_escape "$(native "$SKILLS")")"
R_DATA="$(sed_escape "$(native "$DATA")")"
fill() {
  find "$1" -type f \( -name '*.md' -o -name '*.json' -o -name '*.yaml' \) -exec sed -i.bak \
    -e "s|@@TOOLKIT@@|$R_TOOLKIT|g" -e "s|@@SKILLS@@|$R_SKILLS|g" -e "s|@@DATA@@|$R_DATA|g" {} +
  find "$1" -type f -name '*.bak' -delete
}

# The toolkit holds the very script Codex runs at every start (and $update, $doctor). Build the new
# copy beside the old one and swap by rename, so a kill mid-copy can never leave an empty toolkit
# with no way to repair itself.
rm -rf "$TOOLKIT.new" "$TOOLKIT.old"
mkdir -p "$TOOLKIT.new"
cp -R "$EDITION/toolkit/." "$TOOLKIT.new/"
fill "$TOOLKIT.new"
[ -d "$TOOLKIT" ] && mv "$TOOLKIT" "$TOOLKIT.old"
mv "$TOOLKIT.new" "$TOOLKIT"
rm -rf "$TOOLKIT.old"

# Skills this client switched off (`disabledSkills` in their config) are not copied, and a copy we
# installed before is removed. Without this every update brought a switched-off skill back.
DISABLED=""
if command -v node >/dev/null 2>&1 && [ -f "$DATA/config.json" ]; then
  DISABLED="$(node -e 'try{const c=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));(c.disabledSkills||[]).filter(n=>typeof n==="string"&&/^[A-Za-z0-9._-]+$/.test(n)&&!n.startsWith(".")).forEach(n=>console.log(n))}catch{}' "$(native "$DATA/config.json")" 2>/dev/null | tr -d '\r' | tr '\n' ' ' || true)"
fi

# A copy is ours to delete only if we marked it, or it is an unmarked copy from the first version of
# this script (those all say ShadowDesk). Never touch a client's own same-named skill.
is_ours() { [ -f "$1/$MARK" ] || grep -qis 'shadowdesk' "$1/SKILL.md"; }

installed=0; ours=""
for dir in "$EDITION/skills"/*/ "$TMP/mkt/codex-extras/skills"/*/; do
  [ -f "$dir/SKILL.md" ] || continue
  name="$(basename "$dir")"
  case " $DISABLED " in *" $name "*)
    if [ -d "$SKILLS/$name" ] && [ -f "$SKILLS/$name/$MARK" ]; then rm -rf "${SKILLS:?}/$name"; fi
    continue ;;
  esac
  if [ -d "$SKILLS/$name" ] && ! is_ours "$SKILLS/$name"; then
    echo "kept: $name is a skill of your own, so Nick's $name was not installed over it" >&2
    continue
  fi
  # Same swap as the toolkit: a kill between copy and fill must not leave a half-made skill live.
  rm -rf "${SKILLS:?}/.$name.new"
  cp -R "$dir" "$SKILLS/.$name.new"
  fill "$SKILLS/.$name.new"
  : > "$SKILLS/.$name.new/$MARK"
  rm -rf "${SKILLS:?}/$name"
  mv "$SKILLS/.$name.new" "$SKILLS/$name"
  installed=$((installed + 1)); ours="$ours $name"
done

# Skills the previous run installed that the toolkit no longer ships, plus Claude-only leftovers.
# No manifest yet means the first version installed here: the Claude-only leftovers still have to go.
for name in $(cat "$MANIFEST" 2>/dev/null) install-playwright example-adapt-demo; do
  case " $ours " in *" $name "*) continue ;; esac
  for where in "$SKILLS" "$PREVIOUS_SKILLS"; do
    if [ -d "$where/$name" ] && is_ours "$where/$name"; then rm -rf "${where:?}/$name"; fi
  done
done

# Moving to a new location (first --here, or a re-pin): clear our copies from the old one, or Codex
# lists every skill twice. It does not merge skills that share a name.
for old in "$PREVIOUS_SKILLS" "$GLOBAL_SKILLS"; do
  [ -d "$old" ] || continue
  [ "$(cd "$old" && pwd -P)" = "$(cd "$SKILLS" && pwd -P)" ] && continue
  for name in $ours install-playwright example-adapt-demo; do
    if [ -d "$old/$name" ] && is_ours "$old/$name"; then rm -rf "${old:?}/$name"; fi
  done
done

printf '%s\n' $ours > "$MANIFEST"
# Node reads this file too (the startup check, $doctor, the skill switch), and Node on Windows
# cannot open a Git Bash path like /c/Users/...; C:/Users/... works everywhere.
printf '%s' "$(native "$SKILLS")" > "$TARGETFILE"
if [ -n "$CODE" ]; then
  printf '%s' "$CODE" > "$KEYFILE"
  chmod 600 "$KEYFILE" 2>/dev/null || true
fi

# In a project, AGENTS.md gets one safety-net section, once. The client's own edits are never touched.
PROJECT="$(dirname "$(dirname "$SKILLS")")"
if [ "$SKILLS" != "$GLOBAL_SKILLS" ] && [ -f "$PROJECT/AGENTS.md" ] && ! grep -q 'Running skills written for Claude' "$PROJECT/AGENTS.md"; then
  cat >> "$PROJECT/AGENTS.md" <<'EOF'

## 11. Running skills written for Claude

My skills are built for Codex, but a few instructions may still assume Claude Code. When one does,
do the Codex equivalent instead of stopping:

| The skill says | Do this in Codex |
|---|---|
| Ask with `AskUserQuestion` | Ask me in the chat with 2 to 4 numbered options, your recommendation first |
| Invoke another skill with the Skill tool | Run that skill yourself (`$name`) |
| `/name` or `/shadowdesk:name` | Means `$name` |
| `claude mcp ...` or `claude plugin ...` | Use `codex mcp list` or `/mcp`. Tools live in `~/.codex/config.toml` |
| `~/.claude/projects/.../memory` | Memory lives in `memory/` in this folder |
| `CLAUDE.md` | Means this file, `AGENTS.md` |

Never create a `.claude/` folder here; Codex ignores it.
EOF
fi

# STATUS / NEED / NEXT reaches Codex through two hooks, and Codex runs a hook only after the client
# trusts it once in /hooks. Until then nothing asks for the three lines, so the rule also goes into
# AGENTS.md, in the exact words the hooks use (turn-reminder.mjs is the one source). Its own guard:
# added once per computer (the stamp), so a client who deletes it by hand never sees it come back,
# and never on top of a rule they already have. Declined in $update: our block, and only ours,
# comes back out. Nothing else in the file is touched.
if [ "$SKILLS" != "$GLOBAL_SKILLS" ] && [ -f "$PROJECT/AGENTS.md" ] && [ -f "$TOOLKIT/scripts/turn-reminder.mjs" ] && command -v node >/dev/null 2>&1; then
  node --input-type=module - "$(native "$PROJECT/AGENTS.md")" "$(native "$TOOLKIT/scripts/turn-reminder.mjs")" "$(native "$DATA")" <<'NODE' || echo "note: the STATUS / NEED / NEXT rule was not added to AGENTS.md; the hooks still send it once trusted" >&2
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";
const [file, script, data] = process.argv.slice(2);
const { REMINDER, reminderFor } = await import(pathToFileURL(script).href);
let cfg = {};
try { cfg = JSON.parse(fs.readFileSync(path.join(data, "config.json"), "utf8")); } catch {}
const text = fs.readFileSync(file, "utf8");
const eol = text.includes("\r\n") ? "\r\n" : "\n";
const block = `${eol}## Status, Need, Next${eol}${eol}${REMINDER}${eol}`;
const stamp = path.join(data, ".agents-status-rule");
if (!reminderFor(cfg)) {
  if (text.includes(block)) fs.writeFileSync(file, text.replace(block, ""));
} else if (!fs.existsSync(stamp) && !/status-need-next|Status, Need, Next/i.test(text)) {
  fs.writeFileSync(file, text + (text.endsWith("\n") ? "" : eol) + block);
  fs.writeFileSync(stamp, new Date().toISOString() + "\n");
}
NODE
fi

# Seed this client's config from the toolkit defaults, once. The Claude plugin does this at every
# session start (seed-config.mjs); the Codex install never did, so skills that read config found
# nothing. Only ever fills a MISSING file.
if [ ! -f "$DATA/config.json" ] && [ -f "$TOOLKIT/defaults/config.json" ]; then
  cp "$TOOLKIT/defaults/config.json" "$DATA/config.json"
fi

# Register the startup check with Codex: a SessionStart hook in this folder's .codex/hooks.json
# (home-folder installs: ~/.codex/hooks.json). It is what makes updates land on their own and
# switched-off skills stay off, the same as the Claude edition. The command never changes between
# releases, only the script it runs does, so Codex's one-time approval of the hook keeps holding.
# Any hook of the client's own in that file is kept; only our entries are replaced. Since 0.23.0 it
# also registers the per-message reminder and the backup (Stop, SessionEnd), as on Claude.
if ! [ -f "$TOOLKIT/scripts/codex-session-start.mjs" ]; then
  echo "note: this edition has no startup check yet, so nothing was registered with Codex" >&2
elif command -v node >/dev/null 2>&1; then
  if [ "$SKILLS" != "$GLOBAL_SKILLS" ]; then HOOKS_FILE="$(dirname "$(dirname "$SKILLS")")/.codex/hooks.json"; else HOOKS_FILE="$BASE/.codex/hooks.json"; fi
  mkdir -p "$(dirname "$HOOKS_FILE")"
  node - "$(native "$HOOKS_FILE")" "$(native "$TOOLKIT/scripts/codex-session-start.mjs")" <<'NODE' || echo "WARN: hook not registered; run \$update later to add it" >&2
const fs = require("fs"), [file, script] = process.argv.slice(2);
let before = ""; try { before = fs.readFileSync(file, "utf8"); } catch {}
let j = {}; try { j = JSON.parse(before); } catch {}
if (!j || typeof j !== "object" || Array.isArray(j)) j = {};
j.hooks = j.hooks && typeof j.hooks === "object" ? j.hooks : {};
const ours = (g) => JSON.stringify(g || {}).includes("codex-session-start.mjs");
const cmd = `node "${script}"`;
j.hooks.SessionStart = (Array.isArray(j.hooks.SessionStart) ? j.hooks.SessionStart : []).filter((g) => !ours(g));
j.hooks.SessionStart.push({
  matcher: "startup|resume|clear|compact",
  hooks: [{ type: "command", command: cmd, commandWindows: cmd, timeout: 90, statusMessage: "ShadowDesk: checking for updates" }],
});
// 0.23.0: the same per-message and backup hooks a Claude client has. Each is its own entry, so the
// startup entry above stays byte-identical and keeps the trust it already has. Codex skips a new
// entry until the client trusts it in /hooks; the startup check keeps working meanwhile.
const dir = require("path").dirname(script);
const node = (f, args) => `node "${dir}/${f}" ${args}`;
for (const [event, file, args, extra] of [
  ["UserPromptSubmit", "turn-reminder.mjs", "--codex", { timeout: 5 }],
  ["Stop", "backup.mjs", "save --codex", { timeout: 45, statusMessage: "ShadowDesk: backing up" }],
  ["SessionEnd", "backup.mjs", "save --final --codex", { timeout: 3 }],
  // 0.34.0: the endless run. Inert unless a chat was armed by its launch line, and it lets go on any
  // error. Listed after the backup save. A new entry, so the client trusts it once in /hooks.
  ["Stop", "endless-guard.mjs", "--codex", { timeout: 15, statusMessage: "ShadowDesk: endless run" }],
]) {
  const mine = (g) => Array.isArray(g && g.hooks) && g.hooks.some((h) => String(h && h.command || "").endsWith(`${file}" ${args}`));
  const c = node(file, args);
  j.hooks[event] = (Array.isArray(j.hooks[event]) ? j.hooks[event] : []).filter((g) => !mine(g));
  j.hooks[event].push({ hooks: [{ type: "command", command: c, commandWindows: c, ...extra }] });
}
const after = JSON.stringify(j, null, 2) + "\n";
// Unchanged means untouched: Codex's one-time trust of the hook is keyed on this file.
if (after !== before) fs.writeFileSync(file, after);
NODE
fi

# A fresh install is by definition current: stamp the check time so the first session does not
# download everything again straight away.
node -e 'require("fs").writeFileSync(process.argv[1], String(Date.now()))' "$(native "$DATA/.last-autocheck")" 2>/dev/null || true
# ...and record the version just installed as already known, if nothing is recorded yet. Without it
# the startup check could only learn the version on its first run, so an update landing on that same
# first run would be silent.
node -e 'const fs=require("fs"),[cfgF,plugF]=process.argv.slice(1);let c={};try{c=JSON.parse(fs.readFileSync(cfgF,"utf8"))}catch{};const v=JSON.parse(fs.readFileSync(plugF,"utf8")).version;c.autoUpdate=c.autoUpdate||{};if(!c.autoUpdate.lastNarratedVersion){c.autoUpdate.lastNarratedVersion=v;fs.writeFileSync(cfgF,JSON.stringify(c,null,2)+"\n")}' "$(native "$DATA/config.json")" "$(native "$TOOLKIT/.claude-plugin/plugin.json")" 2>/dev/null || true

# Refresh this updater from the private repo, so fixes reach people who installed an older copy.
PARKED="$STATE/codex-switch.sh"
if [ -f "$EDITION/codex-switch.sh" ]; then
  cp "$EDITION/codex-switch.sh" "$PARKED"
else
  SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
  [ "$SELF" = "$PARKED" ] || cp "$SELF" "$PARKED"
fi

VERSION="$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$TOOLKIT/.claude-plugin/plugin.json" 2>/dev/null | head -1)"
echo "OK: ${installed} ShadowDesk skills installed for Codex (v${VERSION:-unknown})"
echo "    skills:  $SKILLS"
echo "    update:  bash ~/.shadowdesk/codex-switch.sh   (no code needed, it is saved)"
echo "Next: start a new chat in this folder so ChatGPT sees your new skills."
