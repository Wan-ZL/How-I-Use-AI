# Vault Conventions

The whole system rests on a four-folder convention inside an Obsidian vault. Every script, every skill rule, every mental model maps back to this layout. It's worth getting right before you start running anything.

---

## The four folders

```
Obsidian Vault/
├── 1 - unprocessed/      Inbox. Anything dropped here gets ingested.
├── 2 - raw/              Immutable source records. One markdown per session.
├── 3 - change-summary/   Per-source audit trail. Cross-source dedup lives here.
├── 4 - wiki/             Final knowledge. One page per entity / concept.
│   └── people/           People pages — only subdirectory in the wiki.
├── CLAUDE.md             Vault-level instructions for Claude Code.
└── .claude/
    └── skills/
        └── unprocessed-ingest/
            └── SKILL.md  The skill file the pipeline invokes.
```

The numeric prefixes (`1 -`, `2 -`, `3 -`, `4 -`) keep them visually ordered in Obsidian's file explorer. The dash-space format is a convention I copied from a few PARA-method vaults; the numbers matter, the formatting is taste.

---

## Layer-by-layer

### 1 - unprocessed/  (the inbox)

**Purpose**: drop zone. Anything goes here when I want it ingested.

**Lifetime**: transient. Files are deleted after successful processing. The folder should be empty (or contain only skip-types like `.mp3`/`.mp4`) most of the time.

**What goes here**:
- Screenpipe dumps written by the export script: `screenpipe_YYYY-MM-DD_HH-MM-SS.md`
- Claude conversation exports: `conversations.json`, `memories.json`, `projects.json`, `users.json`
- PDFs (papers, contracts, receipts, manuals)
- Images / screenshots
- Pasted notes (`.md`, `.txt`)
- HTML pages, CSV/TSV data, `.eml` emails, `.srt`/`.vtt` subtitles
- Anything else with informational value

**What stays put** (skip-types, the skill ignores them):
- Pure audio (`.mp3`, `.wav`, `.m4a`)
- Pure video (`.mp4`, `.mov`)
- System noise (`.DS_Store`, `.gitkeep`)

If the skip list ever grows a reader (e.g., a Whisper-based audio ingest), those files start getting processed automatically; nothing else changes.

### 2 - raw/  (immutable source layer)

**Purpose**: lossless record of everything that came in. Once written, never modified.

**Layout**: flat directory, no subdirectories. The filename carries the context.

**Naming**: `YYYY-MM-DD-{slug}.md`. For lossy file types, the original binary lives alongside: `YYYY-MM-DD-{slug}.{pdf,docx,heic,etc}`.

**Examples**:
- `2026-04-26-screenpipe-morning-debugging.md`
- `2026-04-26-pdf-lease-agreement.md` + `2026-04-26-lease-agreement.pdf`
- `2026-04-26-claude-export-immigration.md` + `2026-04-26-conversations.json`
- `2026-04-26-image-whiteboard.md` + `2026-04-26-whiteboard.heic`

**Why "preserve originals"**: Markdown extraction is **lossy** for PDFs (signatures, stamps, form layout), Office docs (formulas, track changes, embedded media), images (the actual pixels), large CSVs (you can only sample), emails (DKIM, Message-ID), and binary JSON dumps (re-querying with different fields requires the original). For these types, the extracted markdown is a *summary*; the original is the *source*. Both live side by side.

**No cross-source deduplication.** If the same Slack message appears in two different screenpipe sessions, both raw files contain it in full. Dedup happens at the next layer.

### 3 - change-summary/  (audit trail + cross-source dedup)

**Purpose**: per-source changelog. Every ingest produces one of these, explaining what was in the raw, what wiki pages got updated, and why.

**Naming**: `Source - {description}.md`. Date is implicit in the description (e.g. `Source - 2026-04-26-morning-debugging.md`).

**Frontmatter**:
```yaml
---
type: source-summary
tags: []
sources: [2 - raw/2026-04-26-screenpipe-morning-debugging.md]
created: 2026-04-26
updated: 2026-04-26
---
```

**Body structure**: a flat list of changes, each one trace-able from raw to wiki. Example:

```markdown
- Raw has new Slack message from Person A → [[Person A]] updated
- Raw has link to a fine-tuning doc → [[Tool B]] updated
- Raw has lunch chat with Colleague C → wiki already had it, no update
- Raw has lease renewal details → created [[Apartment Lease]]
- Raw has 1Password unlock content → redacted, not ingested
```

**Why this layer exists**: it's the dedup contract. The raw files are intentionally redundant (each session is standalone). The wiki is intentionally deduplicated (one page per entity). The change-summary is where the *transformation* between those two is recorded — and where overlaps with prior sources get flagged ("Content X overlaps with [[Source - Y]]; net-new: Z").

It's also the audit log. When I look at the wiki six months from now and wonder *why does this page say what it says*, the change-summary points back to the raw file that introduced the claim.

### 4 - wiki/  (curated knowledge)

**Purpose**: single source of truth for entities and concepts. Cross-linked, deduplicated, current.

**Layout**: most pages at root. One subdirectory: `4 - wiki/people/` for person pages.

**Why a flat structure with one exception**: Obsidian resolves `[[Page Name]]` regardless of subfolder. Folders are organizational only. I segregated `people/` because (a) it's the largest category and (b) people pages have a distinct schema. Everything else benefits from being grep-able in one directory.

**Frontmatter** (every page):

```yaml
---
type: project | person | system | decision | concept | learning | synthesis | source-summary
tags: []
sources: []
created: YYYY-MM-DD
updated: YYYY-MM-DD
---
```

**Page types** — what each one means:

| Type | Meaning | Example |
|---|---|---|
| `project` | A side project, initiative, or active investigation | A webapp I'm building |
| `person` | Someone I interact with (collaborator, mentor, contact) | Lives in `people/` |
| `system` | A service, tool, library, or piece of infrastructure | This very system would be `system` |
| `decision` | A technical or product decision with rationale | "Why npm-global instead of brew" |
| `concept` | Technical concept or domain knowledge | A framework, algorithm, or pattern I'm learning |
| `learning` | An insight, lesson, debugging discovery | "How macOS TCC actually works" |
| `synthesis` | Cross-cutting analysis connecting multiple topics | A page that pulls together findings from several sources |
| `source-summary` | One-per-ingest changelog (lives in `3 - change-summary/`, not `4 - wiki/`) | See above |

The `type` field is what makes the wiki greppable by category. `grep -l "type: person"` lists every person.

---

## Cross-references: `[[wikilinks]]`

Every reference to another page uses Obsidian's wiki-link syntax: `[[Page Name]]`. Resolution is by filename, regardless of folder, so `[[Apartment Lease]]` and `[[people/Some Person]]` both work.

The skill aggressively cross-links during ingest: when a new fact about a person mentions a project, both pages get a link to the other. Obsidian's backlinks panel makes the graph navigable from either direction.

---

## User comments: `%% ... %%`

Obsidian supports comments via `%% text here %%`. They render as nothing in preview mode, visible only in source mode.

I use these to leave personal annotations on wiki pages — questions, half-formed thoughts, things I want to revisit. They're often paired with `==highlighted text==` to mark which content the comment refers to.

The skill has a strict rule: **preserve all `%% %%` comments verbatim**. If the surrounding text gets rewritten during a freshness audit, the comment moves to attach to the closest equivalent new text. If the text gets deleted entirely, the comment becomes a single-line `%% [archived] original gist %%` at the end of the section, so the idea isn't lost.

The skill **never adds** `%% %%` comments on its own. Only I write them. This separates *my voice* from *the system's voice* in the same file.

---

## Special files at the wiki root

### `4 - wiki/index.md`

A catalog of every wiki page, organized by `type`, one line per page. The skill updates it whenever a new page is created. The format is:

```markdown
## Project
- [[Project A]] — one-line description
- [[Project B]] — one-line description

## System
- [[Some System]] — one-line description
...
```

I treat this as the table of contents. When I'm not sure where to look for something, the index is the entry point.

### `4 - wiki/log.md`

Append-only operations log. Every ingest, freshness audit, or significant edit appends one line. **≤ 200 characters per line.** Detail lives in the corresponding `3 - change-summary/` entry; the log just points at it.

Format:

```
[YYYY-MM-DD] verb | details
[2026-04-26] screenpipe-process | 1 file → raw + 2 wiki updates ([[Person A]], [[Project B]])
[2026-04-26] freshness-audit | 3 pages updated for stale status
```

This is the time-line view of the system. Greppable. Sortable. Boring on purpose.

---

## Why this layout instead of nested folders or tags-only

**I tried tags-only first.** It works for retrieval (Obsidian's tag pane is good), but it doesn't communicate *lifecycle*. A page in `4 - wiki/` is a curated, current, source-of-truth artifact. A file in `1 - unprocessed/` is an inbox item that hasn't been processed yet. Tagging both with `#screenpipe` collapses that distinction.

**I tried nested folders.** `wiki/projects/`, `wiki/people/`, `wiki/concepts/` etc. The problem: Obsidian wikilinks resolve by filename, not path, so `[[Project A]]` works the same wherever the file lives — but humans browsing the file tree get extra clicks for no benefit. The flat layout with `people/` as the one exception is the minimum nesting that actually pays off.

**The numeric prefixes are taste, not function.** Replace `1 -`, `2 -`, etc. with `inbox/`, `raw/`, `summary/`, `wiki/` if you prefer. The skill reads paths from the vault's `CLAUDE.md`, so it follows whatever you set up.

---

## What this layout buys you

- **Backups are trivial.** Tar the four folders. Done. No DB to dump, no app state to capture.
- **Migration is trivial.** Move the folders to a different vault, a different machine, a different markdown editor entirely. Everything still works.
- **Diffing is trivial.** `git diff` on the wiki shows exactly what changed in human-readable form. Useful when reviewing a week of ingests at once.
- **The system has no privileged knowledge.** Claude Code reads `CLAUDE.md` and the skill file. Both are plain markdown. Anyone (including future-me) can understand the contract by reading two files.

---

## Files in this section

The vault structure isn't really "files in the repo" — it's a convention you replicate inside your own Obsidian vault. The closest artifacts:

- [`scripts/unprocessed-ingest.SKILL.md`](./scripts/unprocessed-ingest.SKILL.md) — the skill that enforces these conventions during ingest

To bootstrap, create the four directories inside your vault, drop the skill into `.claude/skills/unprocessed-ingest/`, and let the first ingest run.
