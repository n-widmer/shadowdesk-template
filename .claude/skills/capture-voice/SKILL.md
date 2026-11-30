---
name: capture-voice
description: Learns how the user writes from their real sent emails (Gmail or Outlook) and saves a short voice profile that the email skill and every draft skill read before writing as them. Use when the user says "capture my voice", "build my voice profile", "refresh my voice", "learn how I write", "make my drafts sound like me", types /capture-voice, or when `/shadowdesk:skill-builder` or the coach sends them here, even if they don't say capture-voice.
---

# /capture-voice

Builds [`/onboarding/voice-profile.md`](../../../onboarding/voice-profile.md) from the user's real sent emails. The email skill and every draft skill read that file before writing as the user.

It is a stand-alone feature, not part of Day One. The user starts it whenever they want by saying "capture my voice" (or typing `/capture-voice`), and re-runs it the same way to refresh.

## Before you start

- **Gmail OR Outlook is connected** via claude.ai → Settings → Connectors. Step 2 checks.
- No new API keys needed. The Gmail / Outlook MCP runs through the user's claude.ai OAuth, so there's no setup beyond connecting.
- **Read only.** This skill reads sent mail. It never sends, replies, forwards, moves, labels or deletes anything, and it never makes a draft in their mailbox.
- Raw emails stay in this chat. The only email text written to disk is the 5 examples the user approves in Step 6.

## Workflow

One pass, in order. If a hard gate fires, stop and resolve it before continuing.

### 1. Detect-existing gate

Check whether [`/onboarding/voice-profile.md`](../../../onboarding/voice-profile.md) already exists. If it does, `AskUserQuestion`:

1. **"Refresh from my latest emails (Recommended — how you write changes, and a fresh capture stays accurate)"** — proceed to Step 2 with overwrite intent (keep the original `created:` line, add or update an `updated:` line per [`CLAUDE.md`](../../../CLAUDE.md) § Timestamps). Before overwriting, note every ban under § Banned patterns that the user added by hand: carry those into the new profile.
2. **"Show me what's there first, then decide"** — open the existing file, show it, re-ask the question.
3. **"Cancel — keep current"** — exit cleanly. No files written. No commit.

If the file does not exist, skip the question and proceed to Step 2.

### 2. Mailbox check (HARD GATE)

Honor § Verify before asserting in [`CLAUDE.md`](../../../CLAUDE.md): check the tools you actually have in this session, not what a file says is connected.

- **Gmail:** a tool that searches threads with Gmail search syntax (usually `search_threads`) and one that reads a thread (usually `get_thread`).
- **Outlook / Microsoft 365:** a tool that searches email by folder (usually `outlook_email_search`) and one that reads a message by its URI (usually `read_resource`).

Names vary between apps; go by what the tool does. If both are connected, `AskUserQuestion`: which mailbox holds the email they write to customers and clients (that's the voice that matters; a personal Gmail often holds mostly non-work mail). If only one is, use it without asking.

If neither is present: **stop.** `AskUserQuestion`:

1. **"Connect Gmail or Outlook first (Recommended)"** — tell them, in plain words:

   > "Before I can capture your voice, I need to read your real sent emails. Go to claude.ai → Settings → Connectors → Gmail, or Microsoft 365 for Outlook, click Connect, sign in. Then come back here and say 'capture my voice' again."

   Don't walk through sign-in screens for them; they do that themselves. Wait for them to come back.
2. **"Paste some emails instead"** — ask for 8-10 typical emails they wrote themselves, pasted here, then skip to Step 5 with those as the sample (the small-sample note in Step 4 applies).

### 3. Pull the sample

No API key: the connector is authorized through claude.ai OAuth. Work in two passes: **list** sent mail cheaply, then **read** emails one at a time until you have about 40 usable ones (read at most 60). Each read is one tool call, so don't read hundreds.

**First, learn the user's own addresses:** the sender on their sent messages (Gmail: the `sender` of any message labeled `SENT`; Outlook: the `sender` on any Sent Items hit, or `get_me` if that tool exists). Include `+tag` variants of the same address (`pat+orders@…` is still Pat) and any other address the user has told you is theirs.

**Gmail.**
- **List:** search threads with `in:sent` plus a date window, `pageSize` 50. The real connector usually returns no next-page token, so walk back in windows instead of paging: `in:sent newer_than:3m`, then `in:sent older_than:3m newer_than:6m`, then `older_than:6m newer_than:9m`, then `older_than:9m newer_than:1y`, until you've listed about 150 threads. If a response does include `nextPageToken`, pass it as `pageToken`. If a window comes back with exactly 50 and no token, it was cut off: split that window into 1-month windows (`older_than:6m newer_than:7m` and so on). An empty `{}` reply means no matches, not an error.
- **The list is thin.** A thread in the list shows at most 5 of its messages, often without dates or snippets, and its message count can be wrong. Judge it by subject and recipients only, and expect some reads to turn up nothing usable.
- **Read:** `get_thread` with `messageFormat: "PLAIN_TEXT"` (the default; never `FULL_CONTENT`). Use only messages whose `labelIds` include `SENT`, and only their `plaintextBody` (a message with no `plaintextBody` was an attachment-only send: skip it). One thread can hold several of the user's messages; each counts on its own.
- **`SENT` means it left their account, not that they typed it.** Automations, apps and Gmail itself send from their address too. Step 3's skip list catches those.

**Outlook.**
- **List:** search email with `folderName: "Sent Items"` and `afterDateTime` set to the date 12 months ago as `YYYY-MM-DD` (get today with `date +%Y-%m-%d`), `limit` 25, `offset` 0. Send no `query` or `recipient`: the tool refuses them together with a folder and a date.
- **Paging:** the last item in each response is not an email. If it has `nextOffset`, call again with that `offset`. If it has `nextCursor` instead, call again with only `cursor` (no `offset`, nothing else). Stop at about 150 listed or when there's no next item.
- Each hit has a subject, recipients and usually a `summary` (the first ~250 characters of the body, sometimes empty). Use the summary to skip the obvious ones before reading.
- **Read:** open each picked email with the read tool on the hit's `uri`. The body is HTML and carries the whole earlier thread below the user's part, which can be very long: read only down to the first quote marker (Step 3, cleaning).

**Other mail apps** (tool names differ): do the same thing. List the Sent folder for the last 12 months, newest first, then open individual emails.

**Fewer than 30 usable after reading?** Widen once to 24 months and keep reading, within the 60-read cap (Gmail: keep adding 3-month windows back to `older_than:21m newer_than:2y`; Outlook: `afterDateTime` 24 months back, skipping hits you already listed).

**Pick what to read.** Spread the picks across different people (no more than 3 with the same person in **To**; cc's don't count), and favor customers, clients and vendors over the user's own colleagues. Mix replies (`Re:`) and fresh emails. **Skip these** from the list when the subject or summary shows it, or after reading when it doesn't:

- auto-replies, out-of-office notes and read receipts
- calendar items: subjects starting `Accepted:`, `Declined:`, `Tentative:`, `Canceled:`, and meeting invites the user sent (a body that is mostly Zoom, Teams or Meet join details)
- reactions ("reacted to your message", "reacted via Gmail") and Gmail's own unsubscribe notes ("automatically generated by Gmail")
- forwards with no note of their own above the forwarded part
- emails where every recipient is one of the user's own addresses
- bulk sends to more than 10 recipients (newsletters, announcements)
- machine-written mail sent from their account: error alerts, run reports, test sends, signup or sale notifications, and anything with no greeting or sign-off that reads like a system report
- anything signed by someone else (an assistant or a colleague writing from their address)
- pasted documents rather than messages: a prompt, spec, report or long instructions with no greeting or sign-off
- a draft written for a colleague to send ("can you send this to…" followed by a full email): it isn't how the user writes to that person
- copies: if the same body went out more than once (only the name changed), keep one. Emails on the same topic with different details (another job, price or day) are different emails: keep them

**Clean each email to only what the user wrote.**
- Cut everything from the first quote marker down. Markers:
  - Gmail: `On <date> … <name> <address>` … `wrote:`. It often wraps across two or three lines, sometimes breaking inside `<address>`; treat the whole run from the line starting `On ` through `wrote:` as the marker.
  - Gmail forwards: `---------- Forwarded message ---------` and the `From:` / `Date:` / `Subject:` / `To:` lines after it.
  - Outlook: a header block of `From:`, then `Sent:` or `Date:`, then `To:`, maybe `Cc:`, then `Subject:`. In the HTML it sits after an `<hr>` inside `divRplyFwdMsg`, often right after `appendonsend`. Newer Outlook and Outlook for Mac use `mail-editor-reference-message-container`.
  - Any of: lines starting with `>`, `gmail_quote` or `gmail_attr`, `-----Original Message-----`, a long `______` line, `Get Outlook for iOS` (or Android).
- Cut the signature block from the line that is just `--` (or the name, title, phone and website lines at the bottom). Keep the sign-off itself (`Thanks,` / `Best,` and their name): it is part of the voice. In Outlook the sign-off can sit inside the signature's wrapper, so cut at the `--` line, not at the wrapper.
- If nothing is left but a link, an attachment note or system text, drop the email.
- **Substance:** an email counts toward the sample only if the user wrote at least 8 words of their own besides the greeting and sign-off. Keep up to 3 shorter ones aside for the "one-line reply" example; they don't count toward the total.

### 4. Threshold check

Count the usable cleaned emails (substance rule applied). Three bands:

- **Fewer than 15** → hard stop. Tell the user: *"I only found N emails you wrote yourself in the last <the window you searched>, not enough to capture your voice well. Two options: (1) try again after you've sent more real emails, or (2) paste 8-10 typical emails you wrote here, and I'll combine them with the N I found."* `AskUserQuestion` between those two options. The paste-in path runs Steps 5-11 with the pasted emails plus the usable ones you found.
- **15 to 29** (or any sample that includes pasted emails) → proceed, and put one line in the profile right under `created:`: *"Built from N emails. Say 'refresh my voice' in 3 months for a stronger profile."*
- **30 or more** → normal path, no warning.

### 5. Analyze the sample (single pass)

Take all cleaned emails as one block and produce four things in one pass:

- 5 candidate examples (the diversity selection — see Step 6 for dimensions).
- 5-8 candidate bans (what's notably absent or rare across the sample).
- 10-20 candidate signature words / phrases (vocabulary habits, bridge words, typical transitions).
- 10 candidate voice rules (tone, formality, opener pattern, sign-off, sentence length, paragraph rhythm).

Hold these in working memory for Steps 6-8. Don't write the profile yet.

### 6. Example confirm gate (freeform, NOT AskUserQuestion)

Show the 5 candidate examples, cleaned as in Step 3. For each, a 1-line context note and a 1-line reason:

> **Example 1 — Customer follow-up after no response**
> *Picked because it shows your follow-up voice — direct, no preamble.*
>
> [the email body, exactly as they wrote it]
>
> *…4 more…*

The 5 picks should span: length (1-line reply ↔ several paragraphs), formality (casual ↔ formal), intent (reply / initiate / follow-up / decline / proposal), recipient type (client / vendor / peer / cold) and mood (transactional / warm / direct / explanatory).

These five get saved in their folder and backed up, so:
- skip any email with a password, an account or card number, or someone else's health, family or legal details;
- replace another person's phone number, email address or street address with `[phone]`, `[email]` or `[address]`. Prices and quotes are fine to keep: they're everyday business.

Ask in plain chat: *"Good to save these, or want to swap any out? You can say 'good' or 'swap 3 for something else' or 'swap 1 and 4'."* Freeform, not `AskUserQuestion`, because swap requests don't fit 4 options.

If they ask to swap, pick replacements from the rest of the sample that fill the same dimension (read a few more from the list if needed). Up to **2 swap rounds**, then proceed.

### 7. Bans confirm gate (freeform, NOT AskUserQuestion)

Show the 5-8 candidate bans as a plain list:

> Things I notice you never (or almost never) do:
>
> - You never use em dashes. Lock as banned?
> - You never open with "Hope this finds you well." Lock as banned?
> - Your sign-off is always "Thanks," (never "Best regards" / "Cheers"). Lock the convention?
> - …

Ask in plain chat: *"All good? Or edit, drop or add any? You might want to add things like 'don't call clients guys' or 'don't use the word leverage' that wouldn't show up in your email but you know you want banned."*

Freeform reply, because they might add, drop or edit. Aim for **8-12** bans in the end, plus any hand-added ones carried over from Step 1.

### 8. Write voice-profile.md (~150 line cap)

Write [`/onboarding/voice-profile.md`](../../../onboarding/voice-profile.md) (create `onboarding/` if it doesn't exist) in exactly this shape, no other sections:

```markdown
# Voice Profile
created: <output of `date '+%m/%d/%y - %H:%M %Z'`>
<the "Built from N emails" line from Step 4, only if it applies>

## How to use this

Before drafting anything I'll send as myself (emails, social posts, SMS, replies), read this top-to-bottom and match the patterns in the examples at the bottom. The examples are the gold standard; the rules cover cases the examples don't.

## Voice rules

- <about 10 short bullets from Step 5>

## Banned patterns

- <the 8-12 confirmed bans from Step 7, one line each; a short why only when it isn't obvious>

## Signature words/phrases

- <phrase> — <typical use>   (10-20 items from Step 5; trim to the top 12 if the file runs past 150 lines)

## Example emails

### <1-line context note, e.g. "Customer follow-up after no response">

<the email body exactly as written: cleaned of quotes and signature, other people's contact details masked, nothing else changed>

### <next context note>

<…5 examples in all>
```

On re-runs, `created:` stays original; add or refresh an `updated:` line below it.

- **No YAML `voice_parameters` block.** Models ignore 0-1 sliders in favor of prose and examples.
- **No per-platform sections** (LinkedIn vs SMS vs cold email). One merged profile.
- No confirm gate on signature words: people usually don't know their own habits.

### 9. Test draft (fixed prompt, 1-5 rating)

After the file is written, run a fixed test draft.

**Fixed test prompt** (use this verbatim, do not let it drift):

> Draft a 4-sentence follow-up email to a prospect who went quiet after a discovery call last week. They expressed interest in your services but haven't replied to your initial proposal.

Read the new `voice-profile.md` top to bottom, draft the test email in that voice and show it in chat. Show it only: don't create a draft in their mailbox.

Ask the user: *"Does this sound like you? Rate 1-5."*

- **4 or 5** → proceed to Step 11.
- **3 or lower** → Step 10.

### 10. Fix loop — 2 cycles, then ship or scrap

**Each cycle**, ask ONE question:

> "Was the issue (a) the examples didn't cover this kind of email, (b) something you never say snuck in, or (c) the rules missed something?"

- **(a)** → re-pick examples (one swap round) → rewrite the profile.
- **(b)** → add the missing ban to § Banned patterns.
- **(c)** → add or refine 1-2 rules in § Voice rules.

Then write a new test draft and ask *"Does this sound like you? Rate 1-5"* again. **4 or 5 goes straight to Step 11.** Up to 2 cycles.

**After Cycle 2**, `AskUserQuestion`:

1. **"Keep it as is — I'll edit voice-profile.md myself if I need to (Recommended if it's 80% there)"** — proceed to Step 11.
2. **"Scrap it and start over"** — on a first run, delete `voice-profile.md`. On a refresh, put the previous version back (`git checkout -- onboarding/voice-profile.md`) so their drafts keep working. Exit. They can run it again later with a different mailbox or pasted emails.
3. **"Save it but don't commit, so I can edit it first"** — leave the file, exit without committing.

More fix rounds won't help if two didn't; the sample is the problem. Say so instead of patching further.

### 11. Commit

Stage and commit only what this skill touched:

- `onboarding/voice-profile.md`
- [`SKILLS.md`](../../../SKILLS.md), only if it has no `/capture-voice` entry yet: add the entry from § SKILLS.md entry below and stage it too.

**Do NOT add a TIME-SAVED.md row** (see § Self-ping exemption).

Commit message:

```
aios(voice): capture voice from <N>-email sample

<2-3 lines: how many emails, which mailbox, what the 5 examples cover,
and the small-sample note if it applied>
```

No `--no-verify`. No amends. No `git add .` — stage by path.

### 12. Hand back

**If `/shadowdesk:skill-builder` or the coach sent them here**, say the profile is saved and go straight back to where that skill left off. Don't offer an email.

**Otherwise:**

> "Your voice profile is saved. From now on `/shadowdesk:email` writes in your voice. Want to try it? Tell me who to email and what about."

If they say yes, invoke `/shadowdesk:email` via the Skill tool.

## SKILLS.md entry

```markdown
## `/capture-voice` — learn how I write

**Status:** `[live]`

**Purpose.** Reads my real sent emails (Gmail or Outlook) and saves a short voice profile in `onboarding/voice-profile.md`, so every draft sounds like me. Read only; it never sends anything. Run it again any time to refresh.

**Invoke when I say:**
- "capture my voice"
- "build my voice profile"
- "refresh my voice"
```

## Re-runs

Same as Steps 1-12, except:

- Step 1 finds the existing profile, offers refresh / show first / cancel, and carries hand-added bans forward.
- Step 3 pulls the last 12 months from today, not from the first capture.
- Step 8 keeps the original `created:` line and adds or updates `updated:`.
- Step 10's scrap option restores the previous profile instead of deleting it.
- Step 11 commit message: `aios(voice): refresh voice from <N>-email sample (was: <prev created date>)`.

Git history keeps earlier profiles.

## Out of scope

- **Resuming a half-finished run.** If it's interrupted, start over.
- **Several profiles** (one for cold outreach, one for clients). One merged profile.
- **Per-platform tuning** (LinkedIn, SMS). `/shadowdesk:skill-builder` handles that once there are draft skills to tune.
- **Sources other than email** (LinkedIn posts, blog drafts).

## Self-ping exemption (deliberate — do not add a self-ping block)

This skill has **no** self-ping section and adds **no** row to [`TIME-SAVED.md`](../../../TIME-SAVED.md). It's a setup tool, not a repeat-use one. Its value shows up downstream: every draft skill that reads the profile saves about 5 minutes per use, so `/shadowdesk:skill-builder` should suggest `5` as the `manual_time_minutes` baseline for draft skills.
