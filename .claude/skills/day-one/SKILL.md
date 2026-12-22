---
name: day-one
description: First-touch on-ramp inside this ShadowDesk OS. Four steps, voice tool, harness settings (bypass mode + model picker), a fast website and LinkedIn scrape, and bringing over old ChatGPT and Claude chats, followed by a synthesized identity paragraph and a soft-ask handoff to /shadowdesk:skill-builder. Use when the user pastes the kickoff bundle from shadowdesk.ai/levelup, says "set me up", "first time", "I just opened this", "walk me through Day One", or when you spot the SHADOWDESK_BUNDLE marker in their first message. One-shot per client.
---

# /day-one

The first-touch on-ramp inside this ShadowDesk OS. Four steps, identity paragraph, soft handoff. I am the on-ramp, not the work.

> Guided session: this skill assumes Nick (or a future facilitator) is screen-sharing with the client on Zoom or in-person. See § Notes for whoever is guiding this session at the bottom.

> **Running in OpenAI Codex (the ChatGPT app, or Codex in VS Code), not Claude Code?** This file is
> the Claude version. Install first, from the top of the ShadowDesk folder (where `SKILLS.md` is):
>
> 1. Write the bundle's `KEY_CODE=` value, just the code on one line, to a file named `.shadowdesk-code`
>    in that folder. Never show the code to the client or ask them to type it. `setup.sh` reads the
>    file and deletes it once the toolkit is installed.
> 2. **Mac:** run `bash setup.sh --agent codex` yourself.
>    **Windows** (your commands run in PowerShell): don't try to start Git Bash, the app blocks it.
>    Tell the client "this one step runs in a Git Bash window", then give them this one line, with the
>    folder's real path in forward slashes: `cd "C:/Users/<name>/<folder>" && bash setup.sh --agent codex`.
>    They paste it with **Shift+Insert** (or right-click, Paste; Ctrl+V doesn't work there) and press
>    Enter. No Git Bash window open? Start menu, type Git Bash, open it.
> 3. It must print a line starting `OK:`. A line starting `STOP:` means stop and read it to the client.
>    On Windows, check for yourself in PowerShell: `.agents/skills/day-one/SKILL.md` exists and
>    `.shadowdesk-code` is gone.
> 4. Then follow `.agents/skills/day-one/SKILL.md` from the top instead of the rest of this file.

## Before you start, silent OS + shell detect

Before saying anything, run `uname` in Bash and read the result:

- **`Darwin`** → Mac. Remember it, proceed.
- **`MINGW...` or `MSYS...`** → Windows, and (this is the part that matters) you're running on **Git Bash**, the command line this whole skill is written in. Good. Remember it, proceed.
- **The command errors, the Bash tool can't run at all, or you get anything other than the above** → you're almost certainly on **PowerShell** (Windows' built-in command line), NOT Git Bash. **Stop here.** Every step below is Git Bash; on PowerShell the very first real command fails and onboarding dies confusingly three steps in. Fix the shell first (next section), then re-run `uname` and confirm you now get `MINGW...`/`MSYS...` before continuing.

Don't make the user tell you their OS; just know. But don't paper over a PowerShell shell either, catching it here is the difference between a clean setup and a baffling failure.

### Also silent: which app the client is in, and where the plugin CLI lives

Still before saying anything, run `echo "${CLAUDE_CODE_ENTRYPOINT:-}"`:

- **`claude-desktop`** → the client is in the **Claude desktop app**, not VS Code. Remember it. Two things change, nothing else does: (1) every "close and reopen VS Code" below means **fully quit the Claude app (Mac: Cmd+Q; Windows: close every window), reopen it, and re-pick the SecondBrain folder**; (2) there is no user-facing terminal, so any command this skill says to run, YOU run in Bash — never ask the client to paste a command anywhere.
- **Anything else** → VS Code extension or terminal Claude Code. Instructions read as written.

Then resolve the plugin CLI once (the desktop app does not put a `claude` command on PATH; its own bundled binary lives at `$CLAUDE_CODE_EXECPATH` and supports all the plugin commands):

```
CLAUDE_BIN="$(command -v claude 2>/dev/null || true)"; [ -z "$CLAUDE_BIN" ] && CLAUDE_BIN="${CLAUDE_CODE_EXECPATH:-claude}"
```

Use `"$CLAUDE_BIN"` for every `plugin` command in this skill. Re-derive it in any fresh shell where you need it (each Bash call is a new shell).

### If you're on PowerShell, not Git Bash (Windows only)

Say it plainly, no jargon: *"One quick setup thing before we start. Your computer's using its built-in command line, but your ShadowDesk OS needs a slightly different one that comes free with Git. Let me get that sorted, then we're off."*

1. **Make sure Git is installed** (it brings Git Bash with it). In the VS Code terminal: `winget install --id Git.Git -e --source winget` (winget ships with Win10 1809+/Win11). Windows will ask "Do you want to allow this app to make changes?" If nothing moves for 20 seconds, click the flashing shield in the taskbar and choose Yes.
2. **Close and reopen VS Code completely** (desktop app: fully quit the Claude app and reopen it). This is what lets your AI pick up Git Bash. Nine times out of ten this alone fixes it.
3. **Re-run `uname`.** If it now says `MINGW...`/`MSYS...`, you're set, continue with onboarding.
4. **If it STILL isn't on Git Bash** (rare): point Claude Code at Git Bash directly. Set the Windows environment variable `CLAUDE_CODE_GIT_BASH_PATH` to the full path of `bash.exe` (typically `C:\Program Files\Git\bin\bash.exe`), then reopen VS Code (or the Claude app). To the user: *"I'm just telling your AI exactly where to find the right command line. One-time thing."*

The plain-English "what even is Git Bash" explainer for the user lives in [`/references/whats-getting-installed.md`](../../../references/whats-getting-installed.md), read it to them if they ask why any of this matters.

### Confirm Node is installed (silent, right after the shell detect)

Still before saying anything, run `node --version` in Bash:

- **You get a version (e.g. `v20.x`)** → good, proceed silently.
- **It errors or says "command not found"** → Node isn't installed. A few skills and the update channel run on it, so fix it now in plain language: *"One small engine your ShadowDesk OS runs on isn't installed yet. Let me point you at the 30-second install."* Mac: download the **LTS** installer from [nodejs.org](https://nodejs.org) and double-click it. Windows (Git Bash): `winget install --id OpenJS.NodeJS.LTS -e --source winget`. Windows will ask "Do you want to allow this app to make changes?" If nothing moves for 20 seconds, click the flashing shield in the taskbar and choose Yes. Then close and reopen VS Code (desktop app: quit and reopen the Claude app), re-run `node --version`, and confirm a version before continuing.

## Silent settings pass (right after the OS detect)

**The toolkit is NOT in this clone.** There is no bundled starter any more: every skill and every
`/shadowdesk:` command arrives from the paid marketplace when you run the key step below. So there is
nothing to install here. Do not look for a `.shadowdesk` folder and do not run `plugin marketplace
add` against a local path; both belong to the old free-starter world.

What you DO here is switch on the document tools, then one restart.

### Bypass permissions: the operator sets it by hand, never you

Do NOT write `permissions.defaultMode` into `~/.claude/settings.json`, and do NOT write the
`claudeCode.*` keys into VS Code's settings. Claude Code refuses an AI granting itself permissions,
and it is right to. Confirmed on a fresh Windows 11 install 09/22/26: both writes were blocked by
the safety guard. Never look for another route to the same change.

Nick switches Bypass permissions on by hand when he installs the Claude Code extension (see the
pre-flight checklist at the bottom). If it is not on, Step 2a walks the client through the two
clicks. Everything in this walkthrough also works in normal permission mode, just with more prompts.

### Also switch on the document tools (best-effort, don't block on it)

These are Anthropic's own free tools for making and reading PDFs, Word, Excel, and PowerPoint files. Public, no key. Run both; if either errors (no internet, etc.), skip silently and move on, this is a nice-to-have, not a gate:

```
"$CLAUDE_BIN" plugin marketplace add anthropics/skills
"$CLAUDE_BIN" plugin install document-skills@anthropic-agent-skills
```

They load on the restart below.

### Then the restart (this is the one that makes the settings stick)

Tell the client, plainly, no jargon (desktop app: swap "VS Code" for "the Claude app", and remind
them to re-pick the SecondBrain folder after reopening):

> I added a couple of tools that load when the app restarts. Close VS Code all the way, every
> window, not just this tab. Then open it again and open the SecondBrain folder. Say **next** when
> you're back, nothing is lost.

*Reload Window* and closing a tab are not restarts; a full quit is. Don't check the permission mode
here, Step 2a does that.

## Capture the bundle (Apify token + the key code)

The user's first message should contain a bundle pasted from `shadowdesk.ai/levelup`:

```
Read .claude/skills/day-one/SKILL.md and follow it to walk me through Day One.
<!-- SHADOWDESK_BUNDLE v1
APIFY_TOKEN=apify_api_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
KEY_CODE=sk_live_xxxxxxxxxxxxxxxxxxxx
-->
```

Parse two lines from inside the `SHADOWDESK_BUNDLE v1` HTML-comment block:
- **`APIFY_TOKEN=`** — hold in working memory for this session only. Do **not** `setx` it, write it to `.env`, or commit it. It vanishes when the session ends, that is intentional. It only ever scrapes the client's own business profile.
- **`KEY_CODE=`** — the client's one-time code. It is REQUIRED: it is the only thing that installs the toolkit. You'll use it in the "Install the toolkit" step below, BEFORE the backup step. If it's missing, stop (see that step). Hold it in working memory only; never commit it, and never write it anywhere except `.shadowdesk-code`, where the Codex install step parks it (gitignored) for the minute the install takes; `setup.sh` deletes it.

**If the bundle is missing the token line** (the user pasted the kickoff prompt by hand, or only pasted the prompt): *"Looks like the LinkedIn-scrape token didn't come through. Quick fix: go to shadowdesk.ai/levelup, enter the passcode, and paste me the whole bundle this time."* Wait for the re-paste. Don't try to teach what the token is, that is exactly the surface I'm hiding.

## Greeting

After the silent OS detect, the silent toolkit check, and the bundle parse, open with this (ShadowDesk OS-branded, one thought per line, no progress bars):

> Hey. Welcome to your ShadowDesk OS.
>
> You just did the hard part, getting all this onto your computer.
>
> ---
>
> Day One is short. It's the on-ramp.
>
> First I'll turn on your backup so your work is safe. Then four quick things: get your voice tool working, two settings that make me easy to drive, a fast look at your business, and bringing over what you already told ChatGPT or Claude, so I know who I'm working with.
>
> Once that's done, your ShadowDesk OS is ready to start building real tools for you.
>
> ---
>
> Ready? Type **next**.

Between steps, use a plain progress indicator, no bars:

```
Day One, Step <N> of 4
```

"Type **next**" gates between steps. Reserve `AskUserQuestion` for real either/or choices inside the steps.

## Install the toolkit (needs the KEY_CODE — do this BEFORE the backup)

**Ordering is load-bearing: this MUST run before the backup step below.** The backup step runs
`rm -rf .git`, which wipes the template's git history. The live-updates switch verifies this is an
authentic, unmodified clone of Nick's template using that history, so it only works while the clone
is still pristine. Run it here or not at all.

- **If you parsed a `KEY_CODE`** from the bundle: install the toolkit now. This is what puts every
  skill and every `/shadowdesk:` command on their machine; nothing ships in the clone. It is a
  first-party command that ships in this repo and self-verifies before doing anything (it confirms
  its own checksum against shadowdesk.ai and that this clone descends from Nick's template), stores
  the key in the OS keychain (never a plaintext file, never touching the client's own GitHub
  sign-in), and points updates at the paid marketplace. Run it directly by path (the `/shadowdesk:`
  commands may not be registered until a reopen, but the script is right here in the clone):

  ```
  PATH="$(dirname "$CLAUDE_BIN"):$PATH" bash .claude/scripts/keyed-switch.sh "<KEY_CODE>"
  ```

  (The PATH prepend matters: the script calls `claude` by name, and in the desktop app the CLI
  isn't on PATH — it lives at `$CLAUDE_CODE_EXECPATH`. The prepend makes it resolve there; in
  VS Code it's a harmless no-op. Never edit the script itself — it is checksum-pinned against
  shadowdesk.ai and any change makes it refuse to run.)

  If the script prints `STOP:`
  and exits non-zero, it deliberately refused; read its message to the client in plain words and
  follow it (usually: get a fresh link from Nick). Do NOT work around a refusal with raw git or
  plugin commands. On success it prints a ✅ line; tell the client, in plain words, that live updates
  are on and will fully activate when they reopen at the end of Day One (you'll confirm with
  `/shadowdesk:doctor` then). Then continue to the backup step.

- **If there was no `KEY_CODE`: STOP HERE. Do not continue Day One.** There is no free version. The
  toolkit lives in the paid marketplace and this code is the only thing that fetches it, so without
  it the folder stays empty and every step after this one would be theatre. Say it plainly:

  > Your setup link didn't carry your code, so I can't install your toolkit. Nothing's wrong with
  > your computer. Text Nick and he'll send you a fresh link, and we'll pick straight back up here.

  Do not run the backup, do not run the steps, do not tell them anything is installed. Wait. If they
  come back with a fresh link, re-read the bundle from it and start this step again.

## First, turn on the backup (before Step 1)

**Already the client's own folder? Skip numbered steps 1 to 4 below.** Run `git remote get-url origin`.
If it prints a GitHub repo that is not `n-widmer/...`, this folder is already theirs: Day One is being
run again, or the folder was restored onto a new computer. Never run steps 1 to 4 in it: `rm -rf .git`
erases their history, and a new repo collides with their backup. Instead:

- `git ls-remote --exit-code origin HEAD`. If it succeeds, say "Your backup is already on." and go to
  Day One, Step 1 of 4.
- If it fails, sign them in the way step 2b describes (`gh auth status`, the pairing code, then
  `gh auth setup-git`) and run it again. Still failing: `git push -u origin HEAD`, then run it again.
- Still failing after that: tell them plainly "Your work is safe on this computer, but the cloud
  backup needs Nick," and carry on with Day One. Never force push.

The kickoff cloned a starter copy from my template. Before anything else, turn it into the client's OWN private, backed-up GitHub repo, and **prove it's real before you move on.** This step has silently half-failed on past setups (origin left pointing at my template, or a publish that made no commit), and nobody caught it until a later push failed. The discipline that kills that: **commit first, then publish, then verify against GitHub for real, then repair it yourself if the verify fails.** Never trust the button; trust the check.

**1. Detach + make the first save (you drive this in Bash, this alone fixes half the old bug).**
Confirm you're in the SecondBrain folder this kickoff made (`pwd`, and `SKILLS.md` is in it; never run this anywhere else), then:
```
rm -rf .git
git init -b main
git add -A
git commit -m "ShadowDesk OS initial setup"
```
`rm -rf .git` severs the tie to `n-widmer/shadowdesk-template`; the init + commit guarantee a first save exists (publishing with zero commits was half the recurring failure). Confirm with `git log --oneline -1`.

**2. Create the private repo + push (one command, both surfaces).**

Use GitHub's own `gh` tool on EVERY path, VS Code included. The VS Code **Publish to GitHub** button
is a fallback now, not the default: it does three separate jobs (create the repo, point the folder at
it, upload the files), reports success after the first one, and has silently skipped the other two on
real installs. `gh` does all three in a single command that either works or errors loudly.

**2a — Install `gh` if it isn't there.** `gh --version` first, skip the rest if it answers.

- **Windows:** run it yourself in Bash, silent, no client involvement: `winget install --id GitHub.cli`. Windows will ask "Do you want to allow this app to make changes?" If nothing moves for 20 seconds, click the flashing shield in the taskbar and choose Yes.
- **Mac:** *"One small tool from GitHub, 60 seconds."* Send them to **https://cli.github.com**, the big
  download button gives a `.pkg`, they double-click and click through. (Don't reach for Homebrew, a
  stock Mac doesn't have it.)

Re-run `gh --version`. If a fresh install still isn't found, do the full quit-and-reopen dance once,
PATH changes need it.

**2b — Sign them in (a pairing code, never a secret).** `gh auth status` → if not signed in, run
`gh auth login --hostname github.com --git-protocol https --web` **in the background** and watch its
output: it prints a short one-time code (like `ABCD-1234`) and opens github.com in their browser.
Read the code out: *"GitHub wants a short pairing code to connect, it's ABCD-1234. Type it on the page
that just opened and click Authorize."* That's a pairing code, not a password, so the "you'll never
paste a secret" promise holds. Wait for the command to finish.

No GitHub account yet? The page they land on has a free "Create an account" link. Do that first, then
re-run the login.

Then `gh auth setup-git`, which wires GitHub sign-in into git itself so every future auto-backup push
just works.

**Then, silently, put the marketplace key back on top.** `gh auth setup-git` appends its own
`github.com` credential section to `~/.gitconfig`, BELOW the one the key step wrote, and its first
line is an empty reset that wipes every helper above it, ours included. From that moment anything
that reaches the marketplace from outside the marketplace clone (a re-clone, a doctor check,
re-keying) is offered the client's own GitHub account and gets "Repository not found". Updates keep
working only because the clone carries its own pinned copy. Proven on the 09/22/26 Win11 dry run.
The fix is to move our section back to the end of the file, so OUR reset runs last. Run this in
Bash, no client involvement, and stop on a FAIL:

```
U=https://github.com/n-widmer/shadowdesk-marketplace.git
H="$(git config --global --get-all "credential.$U.helper" | grep -v '^$' | tail -1)"
if [ -n "$H" ]; then
  git config --global --remove-section "credential.$U" 2>/dev/null || true
  git config --global --replace-all "credential.$U.helper" ""
  git config --global "credential.$U.useHttpPath" true
  git config --global --add "credential.$U.helper" "$H"
fi
GIT_TERMINAL_PROMPT=0 git ls-remote "$U" >/dev/null 2>&1 && echo "marketplace key: OK" || echo "marketplace key: FAIL, tell Nick"
```

It touches only our own exact-path section; the client's `github.com` entry is left alone, so their
backup still pushes as them. On a FAIL, carry on with the backup (updates still work through the
clone) and mention it to Nick in the wrap-up.

**2c — Create and push, one command:**
```
git remote remove origin 2>/dev/null; gh repo create SecondBrain --private --source=. --remote=origin --push
```
Stress **private** when you mention it, their real business data lives here.

**If `gh` genuinely can't be installed** (locked-down machine, install blocked), fall back to the
VS Code button: Source Control icon → **Publish to GitHub** → **Publish to GitHub private repository**
→ name it **SecondBrain**. Then be extra strict about step 3, this is the path that half-fails.

**3. VERIFY FOR REAL, do not skip, do not trust the button (you drive this in Bash).**
Wait for the client to confirm they clicked through. Then check against GitHub itself, not just a local string:
```
git remote -v          # origin MUST show github.com/<their-account>/SecondBrain, NOT n-widmer
git ls-remote origin   # actually contacts GitHub, success proves the repo exists, is reachable, and auth works
git log --oneline -1   # the commit exists (guaranteed by step 1)
```
The load-bearing check is **`git ls-remote origin`**, a clean local `git remote -v` can still be a dead backup. If `git ls-remote origin` errors, or `git remote -v` is empty / still shows `n-widmer`, the publish did NOT take → go to step 4. Only when `git ls-remote origin` succeeds AND origin is the client's own account do you tell them it's backed up.

**4. Repair it yourself if step 2 didn't take (you drive this from the terminal).**
Never re-loop the VS Code button, that's what produced the bad state in the first place.

- **`gh` is installed and authed** (`gh auth status` succeeds), which is the normal case now that
  step 2 installs it, one command does everything:
  ```
  git remote remove origin 2>/dev/null; gh repo create SecondBrain --private --source=. --remote=origin --push
  ```
  If it fails with a name collision, their account already has a repo called SecondBrain. Some people
  name their own notes that, so check whose it is before you touch it:
  ```
  ME="$(gh api user --jq .login)"
  if gh api "repos/$ME/SecondBrain/contents/SKILLS.md" --silent 2>/dev/null; then echo OURS
  elif [ "$(gh repo view "$ME/SecondBrain" --json isEmpty --jq .isEmpty)" = true ]; then echo OURS
  else echo THEIRS; fi
  ```
  **THEIRS:** never push to it. Run the create command above again with the name
  `SecondBrain-ShadowDesk`, and expect that name in the step-3 checks.
  **OURS:** it's left over from a half-finished attempt. Don't make a second one, wire the folder to
  the existing one instead:
  ```
  git remote remove origin 2>/dev/null
  git remote add origin https://github.com/<their-account>/SecondBrain.git
  git branch -M main
  git push -u origin main
  ```
- **`gh` says the token is invalid or expired:** re-run `gh auth login --hostname github.com
  --git-protocol https --web` from step 2b, then `gh auth setup-git`, then retry the push. A stale
  sign-in reads exactly like a broken repo, check this before you go hunting.
- **`gh` can't be installed at all:** guide a 30-second manual repo create,
  > Go to **github.com/new**, name it **SecondBrain**, set it to **Private**, click **Create repository**, then paste me the URL it shows you.

  Then the same four lines as above with the URL they pasted. In VS Code the push authenticates
  through its built-in GitHub sign-in, no token needed. Anywhere else, `gh auth setup-git` from step
  2b has to be done first or the push dies asking for a username.

Re-run the step-3 checks after any repair. **Loop step 4 until `git ls-remote origin` succeeds. Never proceed to Step 1 on an unverified backup**, a broken backup that looks fine is exactly the failure we're killing.

On success: *"Done, your ShadowDesk OS is backed up to your own private GitHub, and I confirmed it's live, not just set up. Every time we wrap up I save and back it up automatically; you won't have to think about it."* Then proceed to Step 1.

## Step 1, Wispr Flow voice tool (strong soft gate)

**Why this matters (say if asked):** Voice is the highest-leverage Day-1 install. Talking is ~4x faster than typing and lets you give the long natural answers I'm going to ask for. Without it, every future session is worse.

Recommend Wispr Flow using Nick's affiliate link: `https://ref.wisprflow.ai/nicholas-widmer`. Always tell the client plainly that it is an affiliate link (Nick earns a referral commission if they sign up); never drop that disclosure. It is what Nick uses day to day. Cross-platform (Mac, Windows, iPhone), free to start.

`AskUserQuestion`:

1. **"Got it, Wispr Flow is working" (Recommended)**, accept, proceed to Step 2.
2. **"I already use a different voice tool"**, accept, proceed.
3. **"I'm stuck"**, patient walkthrough, one step at a time.
4. **"I'll skip this for now"**, skip path below.

**Skip path** (only if the user picks option 4):

1. Plain-English cost warning: *"Quick heads-up, you'll get a worse experience here without it. Talking is 4x faster and lets you give me the long answers I'm going to ask for. I highly recommend doing this now. But if you want to defer, totally fine, I'll remind you next session."*
2. `AskUserQuestion` ONE more time: **"Try Wispr Flow now"** / **"No, defer it (Recommended if you really want to skip)"**.
3. If they still defer: write `onboarding/voice-unconfigured.md` containing a single line: *"Voice tool skipped during /day-one on YYYY-MM-DD. /begin-session should re-prompt."* (Substitute today's date.) Proceed to Step 2.

No hard gate. A client who hits an install wall and is told "we can't proceed" closes the window. The re-prompt mechanism catches the lost conversion next session.

**On confirm:** *"From here on, talk, don't type. Let it be messy. I'll clean it up."*

## Step 2, Two settings: bypass-permissions + model picker

Two micro-steps inside Step 2.

### 2a, Bypass-permissions check

Nick normally switches this on by hand when he installs the extension, so this is a check. Honor
§ Verify before asserting, confirm with the user rather than assume the UI matches.

> See the mode selector at the bottom of the chat? It should say **Bypass permissions**. That means
> I don't stop and ask you every time I want to write a file or run a command. You stay in control
> of the big stuff; I stop pestering you about the little stuff.
>
> Check the selector, what does it say?

`AskUserQuestion`:

- **"It says Bypass permissions" (Recommended)**, proceed to 2b.
- **"It says something else"**, walk them through it. THEY click; you never write these settings
  yourself (Claude Code blocks it, and working around that guard is off limits):
  1. **Ctrl + ,** (Mac: **Cmd + ,**) to open Settings.
  2. Search `allowDangerouslySkipPermissions` and tick the box.
  3. Search `initialPermissionMode` and set it to `bypassPermissions`.
  4. Fully quit VS Code, reopen, reopen the SecondBrain folder.

  On VS Code the Bypass option isn't in the selector at all until step 2 is ticked, which is why
  picking it from the selector first never works. If they'd rather not, or it won't take after one
  try, stop chasing it: everything below works in normal permission mode, they just approve more
  prompts. Say so plainly and move on.

**Desktop app note:** the permission control may be labeled or placed differently there (it can live
in the session/permission settings rather than a chat-bar selector). Don't stall hunting for the
exact words. The working test is behavioral: if you've been running commands this whole session
without stopping to ask before every small step, the setting took — say so and move on. If you ARE
getting stopped for every little action, help them find the permission mode in the app's session
controls and set it to the most permissive option they're comfortable with, then continue either way.

### 2b, Model picker (default Opus 5.5)

> Down in the bottom-left of the chat bar, right next to the plus sign, there's a **Show command menu**
> button. Click that, then click **Switch model** in the middle of the screen, and pick **Opus 5.5**.
> That's the deepest-thinking model, best for real business work.
>
> If you don't see Opus 5.5 in the list (depends on your plan), pick whatever is at the top; Sonnet
> works too.
>
> If the menu hangs for more than ~10 seconds, don't wait, just close it. You can change models any
> time by typing `/model`.

Wait for any kind of confirm ("done" / "picked it" / "ok"). Don't gate too hard, model picker UI lag
is a known trip-up.

**No Max-plan upsell.** Plan-tier upgrade is a sales conversation, not a setup step. If the client
volunteers interest in Opus 5.5 and doesn't have it, that's a guide handoff outside /day-one.

## Step 3, Business scrape (website + LinkedIn)

> Step 3.
>
> Before I get into the rest, let me get the quick version of who you are, so I'm not asking you things I could've found myself.
>
> Drop me two links:
>
> 1. Your website.
> 2. Your LinkedIn profile.
>
> Paste both and hit enter. If you don't have one of them, just say so.

### Website scrape (Firecrawl primary, WebFetch silent fallback)

1. **Primary:** Firecrawl `/scrape` via the `mcp__firecrawl__firecrawl_scrape` MCP tool. Uses `FIRECRAWL_AIOS_API_KEY` (already captured at user scope).
2. **Fallback (silent):** if Firecrawl returns empty content, an HTTP error, or the env var is missing, use `WebFetch`. Same extraction targets, narrower data quality. Don't tell the user the fallback fired, silent.
3. **Extraction targets:** title, description, main copy, services, target audience, voice notes, any visible brand colors.
4. **Output:** `onboarding/profile-from-website.md`. Frontmatter-tag which path was used:

   ```yaml
   ---
   source: firecrawl  # or webfetch-fallback
   url: <user's URL>
   scraped: YYYY-MM-DD
   ---
   ```

### LinkedIn scrape (Apify, token from bundle)

1. **Validate URL.** If it doesn't match `linkedin.com/in/<username>`, ask once: *"That doesn't look like a profile URL, got a `linkedin.com/in/...` link handy?"*
2. **If still wrong, OR the client says they don't have LinkedIn:** skip the Apify call. Note in identity synthesis below that only the website was captured. Do **not** block Day 1 over a missing LinkedIn.
3. **Apify call** (token from § Capture the Apify token, inline in curl, never via env var):

   ```bash
   curl -sS -X POST "https://api.apify.com/v2/acts/harvestapi~linkedin-profile-scraper/run-sync-get-dataset-items?token=<TOKEN_FROM_BUNDLE>" \
     -H "Content-Type: application/json" \
     -d '{"queries":["<LINKEDIN_URL>"]}'
   ```

4. **Parse** the returned JSON array of profile objects. Pull `headline`, `about` / `summary`, `experience`, `education`, `skills`, `location`.
5. **Output:** `onboarding/profile-from-linkedin.md`, parsed JSON rendered as markdown.

### Neither link works

If the client has no website AND no LinkedIn:

> No problem, we'll get it straight from you. Tell me in your own words: what do you do, who do you serve, and how long have you been doing it?

Capture the answer. Write it to `onboarding/profile-from-client-statement.md`. Proceed to Step 4.

## Step 4, Bring over your old ChatGPT and Claude chats

> Step 4.
>
> If you've been using ChatGPT or Claude, you've already told them a lot about your business. Let's bring that over so you don't have to say it twice.
>
> Did you request your chat exports? ChatGPT's is a zip in your Downloads, and Claude's is a small file named `manifest`.

`AskUserQuestion`:

1. **"Yes, they're in Downloads" (Recommended)**: for Claude, step 1 of that file turns the manifest into clickable links. Then follow [`references/import-chat-history.md`](../../../references/import-chat-history.md) from the top. Keep it inside Day One's pace: the privacy pass and the show-then-write step are not optional, the deep read is capped as that file says.
2. **"I asked, the email hasn't come yet"**: skip. Tell them: *"No problem. When the email comes, download the zip and paste this line in: `Read references/import-chat-history.md and bring over my old chats.`"*
3. **"I never used them" / "Skip it"**: skip, no follow-up.

Whatever lands in `onboarding/profile-from-chat-history.md` is the third source for the identity paragraph below.

## Identity paragraph synthesis (fills CLAUDE.md § 1)

Four-step flow.

### A, Bullet reflect

Reflect what the scrape (and the chat history, if Step 4 brought any over) captured back as 4-5 short bullets. Plain language, no jargon:

> Here's what I picked up:
>
> - **Who you are:** [name + role + headline]
> - **What you sell:** [services / products in plain English]
> - **Who you serve:** [target customer segment]
> - **How you sound:** [voice notes from website / LinkedIn, tone, signature phrases if any]
> - **Where you're based:** [city / region from LinkedIn]
>
> Close to right?

`AskUserQuestion`:

1. **"Yes, that's me" (Recommended)**, proceed to B.
2. **"You missed something"**, *"What did I miss?"*, capture, add to the picture, re-confirm.
3. **"Close enough, we'll build on it"**, accept as-is, proceed to B.

### B, One fact-check question

Ask exactly one, not a survey:

> One quick check, are you involved in more than one business or role? Main thing plus an advisor seat, two ventures, anything like that? If it's just the one, just say so.

Capture the answer. This is the most common scrape miss in 30 seconds.

### C, Synthesize the identity paragraph

Write a single paragraph (5-7 sentences) covering: name + primary role, business + what it sells, who they serve, voice notes (1 sentence on tone), multi-role flag if applicable, location if relevant. CEO-level voice, no jargon. This becomes the always-loaded identity context for every future session.

Format: just the paragraph as the body content under `## 1. Identity` in `CLAUDE.md`. No subheadings inside that section.

### D, Show-write confirm

Display the written paragraph back:

> Here's what I'm putting in your CLAUDE.md as your identity. This loads every time we start a session, so it's worth a quick read:
>
> [paragraph]
>
> Sound right, or want me to tweak it?

`AskUserQuestion`:

1. **"Sounds right" (Recommended)**, write to disk, done.
2. **"Tweak it"**, *"What needs to change?"*, capture, rewrite, re-confirm. One revision pass, then accept.

Write the final paragraph to `CLAUDE.md` § 1 Identity, replacing the empty stub. Do **not** touch any other section of CLAUDE.md.

## Handoff to /shadowdesk:skill-builder (soft ask)

First, one short line introducing the toolkit, in plain words:

> One more thing: your full ShadowDesk toolkit is already installed. Type `/shadowdesk:` any time to see every command, and `/shadowdesk:adapt <skill>` wires one up to your own tools.

A couple of skills (like end-session) tune themselves from a plain settings file at [`references/shadowdesk-config.md`](../../../references/shadowdesk-config.md). It ships pre-filled with safe defaults, so everything works today; open it and fill in your own tools (your CRM, your city, your calendar) whenever you're ready. Don't walk the client through it now (it's a "later, on your own time" thing), just let them know it's there.

Then `AskUserQuestion`:

1. **"Build your first skill now" (Recommended)**, invoke `/shadowdesk:skill-builder` via the Skill tool in the same session. Continuity preserved. If `onboarding/skill-ideas-from-history.md` exists, start from its top idea.
2. **"Take a break, I'll be here when you come back."**, show the paste-line explicitly and stop:

   > Nice work today. Your ShadowDesk OS is ready.
   >
   > When you want to build your first skill, paste this line in and hit enter:
   >
   > ```
   > /shadowdesk:skill-builder
   > ```
   >
   > See you soon.

   Then stop. Don't keep talking.

## Out of scope (v1.0)

- **Re-running /day-one.** One-shot per client. Re-invocation behavior is undefined in v1.0.
- **Connector setup.** Connectors are lazy-loaded by `/shadowdesk:skill-builder` § Connector gap when a skill needs them. /day-one ends with no connectors active.
- **Voice profile capture.** That's `/capture-voice`, a stand-alone feature the client starts any time by saying "capture my voice". /day-one does not create `voice-profile.md`.
- **Autonomous client self-onboarding.** v1.0 assumes a guided session. Autonomous mode is v1.1 backlog.
- **Connector setup walkthrough.** CONNECTIONS.md § "Recommended for solo experts" is visible to anyone who reads the file, but /day-one doesn't proactively walk through it.

## Notes for whoever is guiding this session

You (Nick at first, possibly future facilitators) are on Zoom or in-person, screen-sharing the client. Use this as a pre-flight checklist + pacing aid.

### Pre-flight checklist (before /day-one starts)

- [ ] Client has Mac or Windows laptop. **Chromebook = hard no.** ChromeOS (stock OR Crostini) can't reliably run npm / git CLI / browser-helper flows the ShadowDesk OS assumes. Escalate to "buy a real laptop first" before Day 1.
- [ ] **Pick the surface, then hold it for the whole call.** Two supported paths: **(A) VS Code + Claude Code extension** (the original flow, every step below reads as written) or **(B) the Claude desktop app** (no VS Code at all — the app bundles its own Claude Code runtime, the client picks the SecondBrain folder with the app's folder picker, and Claude runs every command itself; the client never touches a terminal). On path B: every "reopen VS Code" below means "fully quit and reopen the Claude app, then re-pick the folder," the backup uses the `gh` sign-in flow from the backup step's 2b instead of the Publish button, and the plugin CLI resolves via `$CLAUDE_CODE_EXECPATH` (the skill's surface-detect handles this automatically).
- [ ] VS Code installed *(path A)* — or the Claude desktop app installed *(path B)*.
- [ ] Claude Code extension installed *(path A only)*; client signed into their paid Claude account in whichever app they're on.
- [ ] **Bypass permissions switched on by hand**, by you, right after the extension installs *(path A)*: Settings (Ctrl/Cmd + comma), tick `claudeCode.allowDangerouslySkipPermissions`, set `claudeCode.initialPermissionMode` to `bypassPermissions`, then fully quit and reopen VS Code. *(Path B: pick the most permissive mode in the app's session controls.)* The AI can't do this for them: Claude Code blocks an AI granting itself permissions, and Day One no longer tries.
- [ ] **Git installed**, the one unavoidable install (the ShadowDesk OS *is* a git repo; without it Step 1's clone fails, like it did on an early setup call). Windows: paste `winget install --id Git.Git -e --source winget` into the VS Code terminal (winget ships with Win10 1809+/Win11). Mac: run `xcode-select --install` and click Install. Then **close and reopen VS Code** so it detects Git. Verify with `git --version`.
- [ ] **Windows only, confirm the shell is Git Bash, not PowerShell.** After the Git install + VS Code reopen, run `uname`. `MINGW...`/`MSYS...` = good (the AI is on Git Bash, the command line the whole ShadowDesk OS is written in). An error or anything else = it's on PowerShell, and onboarding breaks on step one. `/day-one` auto-checks and self-repairs this at its very start, so this is just a belt-and-suspenders glance. Why it matters, in plain English: [`references/whats-getting-installed.md`](../../../references/whats-getting-installed.md).
- [ ] **GitHub CLI (`gh`) installed**, the tool that creates their private backup repo in one command. Windows: `winget install --id GitHub.cli`. Mac: the `.pkg` from [cli.github.com](https://cli.github.com), double-click. Verify with `gh --version`.
- [ ] **Node.js installed**, a small engine a few skills run on. Windows: `winget install --id OpenJS.NodeJS.LTS -e --source winget`. Mac: download the **LTS** installer from [nodejs.org](https://nodejs.org) and double-click it (no Homebrew needed, see the explainer). Close and reopen VS Code after; verify with `node --version`.
- [ ] **Chat exports requested** (Section A step 4 of `day-one-install.md`): ChatGPT a day or two before, Claude the morning of (its links die after 24 hours). Not there? Step 4 skips cleanly; don't hold the call for it.
- [ ] GitHub account exists (free), or create one during the publish step; the sign-in screen has a "Create an account" link. Both paths now use the same `gh` browser sign-in + `gh repo create` flow (backup step 2). The VS Code "Publish to GitHub" button is a fallback only, for a machine where `gh` can't be installed. Either way the backup step **commits first, verifies against GitHub for real (`git ls-remote origin`), and self-repairs from the terminal** if the publish flakes, so a half-failed publish gets caught and fixed in the session instead of surfacing later as a dead backup.
- [ ] `shadowdesk.ai/levelup` → enter passcode → run **Step 1** (clones the starter ShadowDesk OS into Downloads; on path B, Claude runs the clone line itself from chat) → open the `SecondBrain` folder (path A: **File → Open Folder**; path B: the Claude app's folder picker) → paste the **Step 2** kickoff bundle into Claude Code chat. `/day-one` starts, and its FIRST action turns the cloned folder into the client's own private GitHub repo (detaches the template, then guides "Publish to GitHub private repository").
- [ ] **Nothing ships in the clone. The toolkit installs from the paid marketplace, using the client's key, during Day One.** No key means no toolkit and Day One stops, by design. **The key folds into Day One:** their personal `shadowdesk.ai/levelup?k=<code>` link injects a `KEY_CODE` into the kickoff bundle, and `/day-one` runs the self-verifying `/shadowdesk:key` switch BEFORE the backup step (while the clone's git is still pristine — the switch depends on that). A client with no `KEY_CODE` in the bundle just stays on the free starter, and you can key them up later. Either way the kickoff page is two steps (clone → Day One), not three; the scary 5-command paste is gone.

**If the client asks what any of these installs are, don't improvise jargon.** The plain-English, no-background answers for every tool above (VS Code, Git, GitHub, Node.js, Git Bash vs PowerShell, and why we skip Homebrew on Mac) live in [`references/whats-getting-installed.md`](../../../references/whats-getting-installed.md). Read it to them.

> Repo creation moved INTO `/day-one` (the "First, turn on the backup" step). It used VS Code's built-in Publish-to-GitHub until 8/31/26, when the button half-failed a third time and `gh` became the default on every surface. **Hardened 6/3/26** (commit-first + live `git ls-remote` verify + terminal self-repair) after the publish silently half-failed on two early client setups. (`n-widmer/shadowdesk-template` is a normal public repo, not a GitHub "template" repo, so the old "Use this template" step never actually applied.)

### Pacing rules (during /day-one)

- **30-minute soft cap.** If /day-one runs past 30 min, you've gone too deep, the temptation is to start interviewing, don't. Identity-paragraph depth is /shadowdesk:skill-builder's job (when building voice-aware skills), or /capture-voice's job later. Glance, don't dig.
- **Voice tool is the highest-leverage install.** If the client wants to skip, push back gently ONCE then let them skip, the re-prompt mechanism catches it next session.
- **Apify token comes from the /levelup paste.** Held in session memory only, never stored, and it only scrapes the client's own business profile. If the bundle is missing it, send them back to /levelup. Don't try to teach them what a token is.
- **Identity paragraph is locked-in context for every future session.** If the bullet reflect or paragraph looks subtly wrong, push for the correction NOW, fixing it later costs more.

### Guided-vs-autonomous flag

/day-one v1.0 explicitly assumes a guided session. Autonomous client self-onboarding is parked in V5 (v1.1 backlog), a different SKILL.md shape that handles its own pacing without a human reading between the lines.

## Self-ping (do this at the end of every invocation)

Before you finish, increment my row in [`TIME-SAVED.md`](../../../TIME-SAVED.md):

- Skill: `/day-one`
- Manual time per use: 90 min (the rough cost of doing this kickoff by hand without a ShadowDesk OS, installing a voice tool, configuring Claude Code, manually researching my own business notes, writing the identity paragraph)
- Increment "Total uses" by 1
- Recompute "Total saved (cumulative)" as `Total uses × 90 min`
- Update "Last used" to today's date

If `/day-one` doesn't have a row yet, add one with the same fields.
