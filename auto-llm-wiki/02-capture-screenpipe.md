# Capture Layer: Screenpipe + Mac Launcher

This is the data source for the entire pipeline. Everything downstream is "what do we do with what Screenpipe captured?"

---

## What Screenpipe is

[Screenpipe](https://github.com/mediar-ai/screenpipe) is an open-source local-first daemon that records your screen and (optionally) microphone audio, runs OCR + speech-to-text, and writes the result to a local SQLite database. It's built in Rust, distributed via npm, and runs entirely on your machine — nothing leaves the device.

Why this and not a cloud-based alternative:

- **Local capture means local control.** The raw frames and the SQLite DB are mine. If I want to rerun OCR with a different model, I can.
- **PII is redacted at the source.** Screenpipe has built-in regex/heuristic redaction that replaces emails, IPs, credentials-in-URLs, IBANs, and likely env-vars with placeholders before they're persisted. This is the first line of defense in the privacy posture (see [`07-privacy-posture.md`](./07-privacy-posture.md)).
- **SQLite makes incremental export trivial.** The export script just tracks `MAX(id)` from the last run.

---

## How I install it

I use the **global npm install**, not `brew`, not `npx`-on-each-launch:

```bash
npm install -g screenpipe
```

This puts the binary at `/opt/homebrew/bin/screenpipe` (Apple Silicon) or `/usr/local/bin/screenpipe` (Intel).

The decision rationale and the tradeoffs are in [`09-lessons-learned.md`](./09-lessons-learned.md). Short version: `brew` doesn't have a stable formula, `npx` hits an `npm` bin-symlink bug on first run, and global install gives you one stable PATH entry that you can update on your own schedule.

---

## How I run it

I built a small AppleScript launcher app: `/Applications/Screenpipe.app`. Double-clicking it pops up a native macOS dialog:

```
┌─ Screenpipe ─────────────────────────────────────┐
│  Choose recording mode:                          │
│                                                  │
│  [Cancel]  [Screen Only]  [Screen + Audio]       │
└──────────────────────────────────────────────────┘
```

Either button kills any existing `screenpipe record` process, waits one second, and starts a new daemon in Terminal with the appropriate flags. When I hit Ctrl+C in Terminal, the daemon stops and the Terminal window auto-closes (via the trailing `osascript`).

### The two modes

**Screen Only** (default; what I use 95% of the time):

```bash
screenpipe record --disable-audio -l chinese -l english --retention-days 1
```

**Screen + Audio** (for meetings I want a transcript of):

```bash
screenpipe record -a parakeet -l chinese -l english --retention-days 1
```

Notes on the flags:

- `-l chinese -l english` — OCR languages, **priority-ordered**. Apple Vision uses `recognitionLanguages` as a priority list; if you put English first, it actively *ignores* Han characters. Putting Chinese first makes Vision recognize both, because the zh-Hans model handles Latin characters fine.
- `-a parakeet` — Parakeet is an English-only audio transcription engine. It's small and fast. `-l chinese` doesn't affect transcription (Parakeet ignores it), only OCR.
- `--retention-days 1` — Screenpipe auto-prunes its own DB after 24h. Anything I want to keep gets exported to the wiki within the first 30 minutes anyway.

### Why not a CLI alias

I tried that first. The friction wasn't typing the command — it was remembering which mode I wanted *before* the daemon started. With the dialog, I make the choice in the moment. With a CLI alias, I'd type `spipe`, then have to Ctrl+C and rerun if I picked the wrong mode.

The AppleScript app is ~30 lines and does exactly this one thing. See [`scripts/Screenpipe.applescript`](./scripts/Screenpipe.applescript) for the source.

---

## Manual export trigger

There's a `.command` file on my Desktop: `Screenpipe-Export.command`. Double-clicking it runs the export script and prints "Done. Press any key to close." This exists for one situation: I just had an important conversation and I want to **see it in the wiki right now**, not 30 minutes from now.

The script is the same one cron runs (`screenpipe-export.sh`). All it does is land a fresh dump in the Obsidian inbox. The actual ingest still happens — but now the inbox has the file, and either (a) the next cron tick will process it, or (b) I open Obsidian, type `/unprocessed-ingest` in Claudian (the Claude Code Obsidian plugin), and the ingest happens immediately. See [`06-claudian-manual-path.md`](./06-claudian-manual-path.md).

```bash
#!/bin/bash
export PATH="/opt/homebrew/bin:$PATH"
echo "Exporting screenpipe data to Obsidian..."
~/Applications/screenpipe-export.sh
echo ""
echo "Done. Press any key to close."
read -n 1
osascript -e 'tell application "Terminal" to close (every window whose frontmost is true)' &
exit 0
```

`.command` files are macOS executable text scripts — Finder treats them as launchable. First-run requires a Gatekeeper override (right-click → Open the first time).

---

## What the SQLite DB looks like

Three tables matter for the export:

- `frames` — one row per captured frame. The `full_text` column is the merged accessibility text + OCR text. Querying `ocr_text` directly misses most frames because modern Screenpipe prefers the macOS Accessibility API and skips OCR when accessibility is available.
- `audio_chunks` — raw audio chunks with timestamps and device metadata.
- `audio_transcriptions` — one row per transcribed chunk (joined to `audio_chunks` via `audio_chunk_id`).

The export script queries both `frames` and `audio_transcriptions`, joins audio to the chunk table for timestamps, and writes a single markdown file. See [`03-cron-pipeline.md`](./03-cron-pipeline.md) for the full SQL.

---

## What this layer does NOT do

- **It doesn't filter content for relevance.** That's downstream. Screenpipe captures everything; the ingest skill decides what's noise.
- **It doesn't redact secrets beyond the built-in placeholders.** Tokens, API keys, etc. that slip through Screenpipe's regex get a second pass during ingest (see [`07-privacy-posture.md`](./07-privacy-posture.md)).
- **It doesn't summarize.** Substantive text — Slack DMs, terminal output, code, error messages — is preserved verbatim. Summarization happens later, only for screen-OCR noise (sidebar chrome, etc.).

---

## Permissions checklist (macOS)

To get Screenpipe working you need to grant, in System Settings → Privacy & Security:

- **Screen Recording** to whatever process is running `screenpipe` (Terminal if you launch from a shell, or the launcher app if you use it)
- **Microphone** for the audio mode
- **Accessibility** for the daemon to read window text via the accessibility API

The launcher app I built isn't code-signed, so the first launch requires going to System Settings and clicking "Open Anyway." This is a one-time setup cost. If you wanted to ship this to other people, you'd need an Apple Developer account and a notarized build — out of scope for a personal tool.

---

## Files in this section

- [`scripts/Screenpipe.applescript`](./scripts/Screenpipe.applescript) — the AppleScript source for the launcher app
- [`scripts/Screenpipe-Export.command`](./scripts/Screenpipe-Export.command) — the Desktop double-click export trigger
- [`scripts/screenpipe-export.sh`](./scripts/screenpipe-export.sh) — the underlying export script, run by both cron and the .command file
