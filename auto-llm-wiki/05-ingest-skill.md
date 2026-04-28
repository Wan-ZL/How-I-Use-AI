# The Ingest Skill (`unprocessed-ingest`)

This is the brain of the system. Every other component just shuttles files around; this is where the actual *work* happens — reading sources, dispatching by file type, cleaning, redacting, writing raw + change-summary + wiki updates, and running the post-ingest freshness audit.

The skill is a single ~500-line markdown file: `.claude/skills/unprocessed-ingest/SKILL.md` inside the vault. Claude Code loads it on every invocation. The full sanitized source is at [`scripts/unprocessed-ingest.SKILL.md`](./scripts/unprocessed-ingest.SKILL.md). This page explains how it's structured and why each piece exists.

---

## The contract

When invoked (either by cron or by typing `/unprocessed-ingest` in Obsidian), the skill:

1. Scans `1 - unprocessed/` for ingestable files
2. Dispatches each by extension/pattern
3. Reads, cleans, redacts content
4. Writes raw markdown to `2 - raw/` (and copies originals for lossy types)
5. Deletes the source from `1 - unprocessed/` (only after verifying the raw copy)
6. Updates relevant `4 - wiki/` pages and creates new ones
7. Writes a `3 - change-summary/Source - X.md` audit entry
8. Runs a freshness audit across the wiki
9. Appends one line to `4 - wiki/log.md`
10. Returns a short status to the caller

**The whole thing is fully autonomous.** No prompts, no `⚠️ should I...?` questions, no confirmation requests. Every fork is decided in the moment, with the rationale recorded in the change-summary so I can audit later.

---

## File-type dispatch

The first decision the skill makes: what kind of file is this? The dispatch table is the entry point. Excerpted:

| Pattern | Source type | Special handling | Preserve original? |
|---|---|---|---|
| `screenpipe_*.md` | Screenpipe dump | Steps 3–5 (audio clean, speaker attr, OCR detective) | No (text source) |
| `conversations.json` | Claude Web/Desktop export | Parse, split per conversation, drop metadata noise | **Yes** (re-querying needs original) |
| `memories.json`, `projects.json`, `users.json` | Claude account dumps | Group by topic, drop UUIDs/timestamps | **Yes** |
| Other `*.json` | Structured data | Identify schema, extract semantically | **Yes** |
| `*.md`, `*.txt` | Notes, articles, pasted text | Strip boilerplate, preserve structure | No |
| `*.pdf` | Papers, contracts, receipts | Extract text, page-segment if >10 pages, describe figures | **Yes — critical** (signatures, stamps) |
| `*.docx`, `*.xlsx`, `*.pptx` | Office documents | Extract body + tables; flag formulas, track-changes | **Yes — critical** |
| Image files (.png, .jpg, .heic, etc.) | Screenshots, photos, diagrams | Vision describes content, OCR if text present, embed in raw | **Yes** |
| `*.epub`, `*.mobi` | eBooks | Extract body + chapter structure | **Yes** |
| `*.html`, `*.htm` | Webpage saves | Strip nav/sidebar/ads, keep body | No |
| `*.csv`, `*.tsv` | Data tables | <50 rows: full data. ≥50 rows: header + sample + count | **Yes if ≥50 rows** |
| `*.eml` | Email exports | Parse headers + body, drop quote chains | **Yes — critical** (DKIM, signatures) |
| `*.srt`, `*.vtt` | Subtitles, transcripts | Preserve timestamps, optionally merge 30s segments | No (timestamps preserved = original) |
| `*.mp3`, `*.wav`, `*.m4a` | Audio | **Skip** — no reader yet; leave in inbox | — |
| `*.mp4`, `*.mov` | Video | **Skip** — no reader yet; leave in inbox | — |
| `.DS_Store`, `.gitkeep` | System noise | **Skip silently** | — |

**Default rule**: if you can't identify the type, treat it as text and ingest. Better to write a useless raw file than to lose information.

---

## Why "preserve originals" matters

For lossy types, the skill writes **two outputs**:

```
2 - raw/2026-04-26-pdf-lease-agreement.md       # extracted text + structure
2 - raw/2026-04-26-lease-agreement.pdf          # the actual PDF, unchanged
```

The markdown frontmatter has `original: 2 - raw/2026-04-26-lease-agreement.pdf` linking back.

This rule emerged from a real failure: I had two lease PDFs sitting in `1 - unprocessed/`, and during an early ingest the skill (correctly) extracted text and (incorrectly) deleted the originals. Markdown extraction can't preserve signatures, stamps, page geometry, or embedded form fields. When I needed the actual signed PDF for a payment dispute, it was gone.

The fix is the rule + a safety check: copy the original to `2 - raw/` first, verify the byte count matches, *then* delete from `1 - unprocessed/`. If the copy fails, leave the original in the inbox and log the error. **Better to retry next tick than to lose the file.**

---

## Screenpipe-specific cleaning (Steps 3–5)

For screenpipe dumps, three specialized steps run between "read" and "redact." This is where the system earns its keep — raw screenpipe output is unreadable.

### Step 3: Clean audio

- Sort chronologically
- Merge consecutive 30-second chunks into coherent paragraphs
- Split on >5 minute time gaps (signals a new session)
- Drop garbled text and OCR-in-audio bleed

### Step 4: Speaker attribution

- Identify by name mention, role context, voice pattern
- Tag as `[[Name]]` if confident
- `(anon)` if unknown
- `(anon, likely Name)` if guessing

### Step 5: Clean screen OCR — the "detective notebook" approach

This is the most distinctive part of the skill. Screenpipe OCR captures every few seconds. When the screen isn't moving, you get hundreds of nearly-identical frames. When the screen *does* move a little, the change might be important (a new Slack message) or noise (a notification badge).

The skill processes screen OCR like a detective reviewing surveillance footage:

**Scene detection**: group consecutive frames by `(app, window_title)`. One scene = one unbroken stretch in one app/window.

**First frame = establishing shot**: extract complete cleaned content from the first frame of each scene. Preserve all readable text — conversations, tables, code, UI state.

**Unchanged frames → time range**: collapse identical frames into a single line:
```
[18:00:26 – 18:02:30] (still viewing, no content change)
```

**Small changes → flag delta**: scroll, badge, popup? Note it explicitly:
```
[18:01:15] Slack notification badge appeared on sidebar
[18:02:10] Scrolled — new rows visible: <quote>
```

**Substantive text → verbatim**: conversations, terminal output, error messages, code, form input — clean OCR artifacts but **never summarize**. The whole point of capturing dialogue is to keep the actual words.

**Pure noise → discard**: Activity Monitor process lists, sidebar chrome, garbled OCR with no meaning.

**Dwell time = behavioral signal**: how long was I in each scene matters. `[18:00 – 18:05] 5 min on Spec Evals page` and `[18:03:57] 2 sec glance at Slack` tell different stories.

This approach turns a 100 KB stream of nearly-duplicate OCR text into a 10 KB scene-by-scene narrative that's actually readable.

---

## Security redaction (Step 6)

This is where the second pass of secret-scrubbing happens (the first pass is Screenpipe's built-in PII redaction at capture time). The full rule set is in [`07-privacy-posture.md`](./07-privacy-posture.md). Summary:

- **Identifiers** (says *who*: usernames, emails, IPs, addresses) → store
- **Authenticators** (proves *you are them*: passwords, API tokens, OAuth secrets, 2FA codes, anything from a password manager unlock) → redact
- **Edge cases** (bank account, credit card, SSN, paired API keys) → store partial form only

Personal life context (finances, health, family, rental, schedules) is intentionally captured. The vault is private and locally controlled; the skill treats personal context as valuable knowledge, not as something to scrub.

---

## Ingest into the wiki (Step 9)

Once raw files are written, the skill compares them against existing wiki pages and updates as needed. The process:

1. **Extract topics** from the raw — people, projects, systems, decisions, status changes
2. **Grep `4 - wiki/`** for existing pages on each topic (including `4 - wiki/people/`)
3. **Compare**: what's new? What's already known? What contradicts?
4. **Update**:
   - New person mentioned with name + role → create a person page (minimum 2 lines is fine)
   - Existing page missing a new fact → add it, bump `updated` date
   - Existing page contradicts new source → update, preserving any `%% %%` user comments
   - Personal life content → add normally to topic pages (`Apartment Lease.md`, `Health Log.md`, etc.)
5. **Write the change-summary** with explicit before-and-after notes
6. **Update `4 - wiki/index.md`** if new pages were created
7. **Append one line to `4 - wiki/log.md`**

The skill writes everything itself — no diff review, no "let me check with you first." The change-summary is the audit trail; if the skill made a wrong call, I read the change-summary and revert.

---

## Freshness audit (Step 10)

After all ingests complete, the skill runs a wiki-wide staleness check:

1. **Collect topics** from this session's ingests
2. **Reverse lookup**: grep `4 - wiki/` for non-source-summary pages mentioning these topics
3. **Date check**: pages not updated in 7+ days that touch the new topics are candidates
4. **Content check**: read each candidate, compare to the new source — look for contradictions, missing context, stale timelines, status drift
5. **Update autonomously**: clear changes go in directly. Ambiguous changes also go in directly (with reasoning in the change-summary). The skill never punts to me.
6. **Report**: list updated pages in the change-summary, append a one-line summary to `log.md`

The audit is what keeps the wiki from drifting. Without it, new sources only update the pages they directly touch — older pages slowly become stale. With it, ripple effects propagate automatically.

---

## What the skill explicitly doesn't do

From the rules in `SKILL.md`:

1. **Never asks the user.** Fully autonomous from scan to log. The only exception: a file is physically unreadable (corrupt, permission denied) — log the error and skip the file.
2. **Doesn't summarize conversations.** Substantive text from screenpipe (Slack, terminal, code, errors, forms) is always verbatim, OCR-cleaned but never condensed.
3. **Doesn't create subdirectories in `2 - raw/`.** Flat structure. Filename carries context.
4. **Doesn't modify raw files.** Once written, immutable.
5. **Doesn't dedup within raw.** If a snippet appears in two sources, both raw files keep it. Dedup happens in change-summary and wiki layers.
6. **Doesn't redact personal life context.** Address, phone, email, health, finance, family, rental — store normally. Only secrets are redacted.
7. **Doesn't skip unknown file types.** Default to text ingest. Better to capture noise than miss information.
8. **Doesn't add `%% %%` comments on its own behalf.** Only the user writes those.
9. **Doesn't lose original files.** For lossy types: copy first, verify, then delete the source.

---

## Why a skill, not a Python script

I considered writing this as a Python pipeline that calls the Anthropic API directly. The skill version turned out much smaller and more maintainable for these reasons:

- **The dispatch table is declarative.** It's a markdown table. Adding a new file type means adding a row. No code changes, no tests, no deploy.
- **Claude Code's tool harness is already there.** File diffs, parallel tool calls, error recovery, allowlist enforcement — all free.
- **Sub-agent spawning is one line.** When a 100 MB conversation export lands, the skill can spawn parallel research agents for chunks of it. In Python you'd build that orchestration yourself.
- **Updates ship instantly.** I edit the markdown, save it; next invocation picks up the new behavior. No build step.

The downside: it's not deterministic. The skill is run by an LLM, which means the same input might produce slightly different raw formatting on two runs. For my use case (personal wiki, not legal record), that variance is acceptable. For a system where bit-perfect reproducibility matters, I'd write Python.

---

## Files in this section

- [`scripts/unprocessed-ingest.SKILL.md`](./scripts/unprocessed-ingest.SKILL.md) — the full skill, sanitized for general use
