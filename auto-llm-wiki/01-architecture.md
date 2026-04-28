# Architecture

The system has five layers, each independently replaceable. The contract between them is "files in a folder" — no APIs, no message queues, no databases shared across layers. That's deliberate. Every step can be inspected, tested, replayed, or rewritten without touching the others.

---

## Topology

```
┌──────────────────────────────────────────────────────────────────────────┐
│  LAYER 1 — CAPTURE                                                       │
│  Screenpipe daemon (local-first, open source)                            │
│  • OCR + accessibility text from every visible window                    │
│  • Audio transcription via Parakeet (English) when enabled               │
│  • PII redacted at the source: [EMAIL], [IP_ADDRESS], [URL_WITH_CREDS]   │
│  • Stored in SQLite at ~/.screenpipe/db.sqlite, 1-day retention          │
│  • Languages: zh-Hans + en (priority order matters for Apple Vision)     │
└─────────────────────────────────────┬────────────────────────────────────┘
                                      │
                                      │  every 30 min via cron
                                      ▼
┌──────────────────────────────────────────────────────────────────────────┐
│  LAYER 2 — EXPORT + CLEANUP                                              │
│  Three shell scripts chained with && (strict serial execution)           │
│                                                                          │
│  screenpipe-export.sh    queries SQLite for new frames + audio           │
│                          since the last export, writes one markdown      │
│                          file to the Obsidian inbox                      │
│  screenpipe-cleanup.sh   deletes raw .jpg / .mp4 older than 1 hour       │
│  process-screenpipe.sh   invokes Claude Code in headless mode against    │
│                          the inbox                                       │
└─────────────────────────────────────┬────────────────────────────────────┘
                                      │
                                      ▼
┌──────────────────────────────────────────────────────────────────────────┐
│  LAYER 3 — INGEST                                                        │
│  Claude Code CLI, headless, with a restricted tool allowlist             │
│                                                                          │
│    claude -p "Read .claude/skills/unprocessed-ingest/SKILL.md and        │
│              execute it on all files in 1 - unprocessed/." \             │
│           --allowedTools "Read,Write,Edit,Bash,Glob,Grep"                │
│                                                                          │
│  The skill itself dispatches by file type (screenpipe / json / pdf /     │
│  image / md / txt / html / eml / csv / srt), cleans, redacts, writes,    │
│  cross-links, and audits.                                                │
└─────────────────────────────────────┬────────────────────────────────────┘
                                      │
                ┌─────────────────────┼─────────────────────┐
                ▼                     ▼                     ▼
┌──────────────────────┐   ┌──────────────────────┐   ┌──────────────────────┐
│  LAYER 4 — STORAGE   │   │  LAYER 4 — STORAGE   │   │  LAYER 4 — STORAGE   │
│  2 - raw/            │   │  3 - change-summary/ │   │  4 - wiki/           │
│  Immutable sources.  │   │  Per-source audit    │   │  Curated knowledge.  │
│  One .md per session │   │  trail.              │   │  One page per        │
│  + originals for     │   │  Cross-source dedup  │   │  entity / concept.   │
│  lossy types (PDF /  │   │  happens here.       │   │  Cross-linked with   │
│  docx / image /      │   │                      │   │  [[wikilinks]].      │
│  large csv / eml).   │   │                      │   │  + people/ subdir.   │
└──────────────────────┘   └──────────────────────┘   └──────────────────────┘
                                                                │
                                                                ▼
                                                  ┌──────────────────────┐
                                                  │  LAYER 5 — READING   │
                                                  │  Obsidian            │
                                                  │  Native graph view,  │
                                                  │  search, backlinks,  │
                                                  │  embedded images,    │
                                                  │  Dataview queries.   │
                                                  └──────────────────────┘
```

Plus a manual fast path: **Claudian** (Claude Code running as an Obsidian plugin) lets you trigger the same skill from inside the vault, instant turnaround. See [`06-claudian-manual-path.md`](./06-claudian-manual-path.md).

---

## Why each layer was chosen

### Capture: Screenpipe (not BetterTouchTool macros, not custom recorder)

- Open source, local-first, fast (Rust core)
- Built-in PII redaction at the source — emails, IPs, credentials, IBANs replaced with placeholders before they hit disk
- SQLite storage means incremental export is cheap (just track the last exported `id`)
- Lets you choose audio engines (Parakeet for English, Whisper, etc.) and OCR languages

### Export: SQL queries (not Screenpipe's built-in export)

Screenpipe has its own export endpoints, but they don't do incremental dedup the way I want, and they output JSON that needs another transform pass. A 50-line bash script with two SQL queries is simpler to read, simpler to debug, and uses zero dependencies beyond `sqlite3` (already on macOS).

### Process: cron + `&&` (not launchd, not Hammerspoon, not a watcher service)

This was the hardest decision and the one I got wrong first. The full story is in [`09-lessons-learned.md`](./09-lessons-learned.md). Short version:

- `launchd` is the macOS-native event-driven scheduler. **Don't use it for shell scripts that read `~/Documents/`.** macOS's TCC sandbox blocks launchd-spawned `/bin/bash` from reading user data dirs, and you can't grant Full Disk Access to `/bin/bash` itself.
- `cron` is grandfathered into FDA by Apple. It works.
- `&&` chaining gives strict serial execution. No race conditions. If export fails, cleanup and process don't run. Failure modes are visible.

### Ingest: Claude Code CLI in headless mode (not a Python script with the Anthropic SDK)

The skill is ~500 lines of natural-language instructions plus a file-type dispatch table. Rewriting it as Python with explicit prompts would 5x the code, lose the autonomy patterns (parallel sub-agents, ripple-update audit), and require me to re-implement Claude Code's tool harness. The CLI gives you all that for free.

The `--allowedTools` flag is the safety boundary. Restricting Claude to `Read, Write, Edit, Bash, Glob, Grep` means cron-triggered runs can't accidentally fire off WebFetches, network calls, or git pushes.

### Storage: four flat folders (not a database, not git, not a nested taxonomy)

- **Folders are universal.** Every editor, every script, every backup tool understands a folder of markdown files. No lock-in.
- **Markdown is grep-able.** When the wiki has a question I want to answer, `grep` is the first tool I reach for, not a custom UI.
- **Flat folders force the names to carry the context.** `2 - raw/2026-04-26-pdf-lease-agreement.md` is self-explanatory; `2 - raw/2026/04/26/lease.md` makes you click around.

### Reading: Obsidian (not VS Code, not a custom web app)

- Backlinks and graph view come for free
- Native wiki-link support: `[[Page Name]]` resolves anywhere
- Local-first; no cloud sync required (but it works with iCloud, Syncthing, Git, or anything)
- The community plugin ecosystem includes Dataview and Claude Code, which together cover 90% of what I'd otherwise build

---

## What stays out of the system on purpose

- **No vector DB.** I tried this. For ~100 wiki pages, grep + reading is faster and more accurate than embedding search, especially when you want exact-string matches (a project name, an error code).
- **No cloud sync of the raw layer.** `2 - raw/` contains potential PII even after redaction. It stays on the local disk; Obsidian sync is optional and per-user.
- **No web UI.** The wiki is read in Obsidian. If I needed mobile read access, I'd point Obsidian's mobile app at the same vault — already supported, no additional code.
- **No "ask the wiki" chatbot.** The query workflow (see [`08-workflows.md`](./08-workflows.md)) is "Claude Code reads the wiki itself when I ask a question, then answers with `[[wikilinks]]` to its sources." That's better than a chatbot because it grounds every claim in a clickable file.

---

## Performance

After ~3 weeks of continuous run:

| Metric | Value |
|---|---|
| Cron tick duration (typical, no new files) | ~3 seconds |
| Cron tick duration (new screenpipe dump, ~100 KB) | 30-90 seconds |
| Cron tick duration (large ingest, e.g. Claude account export) | 5-15 minutes |
| Wiki pages | ~100 |
| Source-summary entries | ~75 |
| Disk footprint (vault, no media) | ~12 MB |
| Disk footprint (Screenpipe DB) | ~200 MB rolling |
| Manual interventions in 3 weeks | 0 (the system has run unattended) |

The Claude Code invocation is the only non-trivial cost; everything else is local file I/O. On a Claude Max plan, the per-tick token cost is negligible — the heaviest ticks are the 5-15 minute ingests of conversation exports, which happen rarely.

---

## What's next in this section

- [`02-capture-screenpipe.md`](./02-capture-screenpipe.md) — the Screenpipe daemon and the AppleScript launcher app
- [`03-cron-pipeline.md`](./03-cron-pipeline.md) — the three shell scripts, fully annotated
- [`04-vault-conventions.md`](./04-vault-conventions.md) — the file-system contract that the whole system rests on
