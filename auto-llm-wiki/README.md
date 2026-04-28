# Auto LLM Wiki

A self-writing personal knowledge base for one person.

Every 30 minutes, my Mac quietly:
1. Dumps new screen captures and audio transcriptions from the last half-hour into an Obsidian vault inbox
2. Hands the inbox to Claude Code in headless mode
3. Lets Claude clean, dedupe, cross-link, and update wiki pages — fully autonomously
4. Logs what changed

The result is a continuously-updated structured wiki of what I'm working on, who I'm talking to, what decisions I've made, and what I've learned — without ever opening a "let me write a note" UI.

This section documents the whole system: the capture daemon, the cron pipeline, the vault conventions, the Claude Code skill that does the ingest, the manual "right now" path inside Obsidian, and the failed approaches that taught me what works.

---

## Why I built this

I was already capturing my screen with [Screenpipe](https://github.com/mediar-ai/screenpipe) for personal-memory reasons. The dumps are useful but unreadable in raw form — thousands of OCR frames, scattered audio fragments, no structure.

I tried writing daily summary prompts manually. That worked for a week, then I stopped doing it. The friction of "do I open Claude, paste, then file the result somewhere" was enough to break the habit.

So I removed myself from the loop. cron writes to an inbox. Claude Code reads the inbox. The wiki updates. I just open Obsidian when I want to read.

After ~3 weeks of running, the system has produced ~100 wiki pages and ~75 source-summary entries from continuous capture, and I've stopped thinking about it as a system — it's just there.

---

## Quick architecture

```
DEVICE (macOS)
  Screen + audio capture
        │
        ▼
SCREENPIPE DAEMON  (local SQLite, PII-redacted at source, 1-day retention)
        │
        │  cron @ :00 and :30
        ▼
EXPORT  →  CLEANUP  →  PROCESS
  │           │           │
  ▼           ▼           ▼
 inbox     prune .jpg    claude -p "/unprocessed-ingest"
                          (Claude Code in headless mode)
                                    │
              ┌─────────────────────┼─────────────────────┐
              ▼                     ▼                     ▼
          2 - raw/         3 - change-summary/        4 - wiki/
       (immutable          (per-source dedup        (final knowledge,
        sources +          + audit trail)            cross-linked)
        originals)
```

Plus a manual override: typing `/unprocessed-ingest` inside Obsidian (via the Claude Code Obsidian plugin) runs the same skill instantly, no waiting for the next cron tick.

For the full diagram and component breakdown, see [`01-architecture.md`](./01-architecture.md).

---

## Read in order

| # | File | What it covers |
|---|------|----------------|
| 01 | [Architecture](./01-architecture.md) | The big picture, every component, the data flow |
| 02 | [Capture: Screenpipe + Mac launcher](./02-capture-screenpipe.md) | How the daemon runs, the AppleScript app I wrote to start it with one click, the two recording modes |
| 03 | [Cron pipeline](./03-cron-pipeline.md) | The three shell scripts, the `&&` chain, the lockfile, the Claude CLI invocation |
| 04 | [Vault conventions](./04-vault-conventions.md) | The 4-folder structure, frontmatter schema, page types, the `%% %%` comment rule |
| 05 | [Ingest skill](./05-ingest-skill.md) | The `unprocessed-ingest` skill — file dispatch, the "detective notebook" approach to OCR cleaning, ripple-update audit |
| 06 | [Claudian: manual ingest path](./06-claudian-manual-path.md) | Claude Code as an Obsidian plugin — the instant-ingest path for when you can't wait 30 minutes |
| 07 | [Privacy posture](./07-privacy-posture.md) | Identifier vs authenticator — why this rule lets the vault sync to iCloud safely |
| 08 | [Workflows](./08-workflows.md) | Ingest, query, lint — the three operating modes |
| 09 | [Lessons learned](./09-lessons-learned.md) | The macOS TCC trap that killed the launchd version, the keychain hypothesis I had to retract, the npm bin-symlink bug |

## Run it yourself

[`scripts/`](./scripts/) has the actual files I run, sanitized to use generic paths. Pair them with the docs above. The minimum to get a working system:

1. Install Screenpipe (npm global)
2. Install Claude Code CLI and log in
3. Drop the three shell scripts somewhere in your `$PATH`
4. Add the cron entry
5. Copy the skill file into your Obsidian vault's `.claude/skills/unprocessed-ingest/`
6. Create the four folders inside the vault

That's it. The system bootstraps itself on the first ingest tick.
