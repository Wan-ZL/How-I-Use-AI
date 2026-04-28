# Cron Pipeline

The cron entry is one line:

```cron
0,30 * * * * ~/Applications/screenpipe-export.sh && ~/Applications/screenpipe-cleanup.sh && ~/.local/bin/process-screenpipe.sh
```

Three scripts, chained with `&&`, fired every 30 minutes (at `:00` and `:30`). If any step fails, the next one doesn't run, and the failure is visible in cron's email (or in the explicit log file written by the third script).

This page walks through what each script does, why it's structured this way, and the few non-obvious decisions.

---

## Why cron, not launchd

Short version: macOS TCC blocks launchd-spawned `/bin/bash` from reading `~/Documents/`, and you can't grant Full Disk Access to `/bin/bash` itself. cron is grandfathered in by Apple. The full debugging story is in [`09-lessons-learned.md`](./09-lessons-learned.md) — it's worth reading even if you're not building this exact system, because the same trap kills a lot of macOS automation projects silently.

---

## Why `&&`, not `;` or three separate cron lines

`&&` enforces strict order: cleanup runs only if export succeeded; process runs only if cleanup succeeded. There's no possibility of "export wrote a partial file and then process tried to ingest it." Failures stay visible.

Three separate cron lines could fire in parallel if the previous one took >30 min. With `&&`, they're serial by construction.

---

## Script 1: `screenpipe-export.sh`

Queries the Screenpipe SQLite DB for new frames + audio since the last export, and writes one timestamped markdown file to the Obsidian inbox.

### What it does, in order

1. Reads two marker files: `~/.screenpipe/export_markers/last_frame_id` and `~/.screenpipe/export_markers/last_audio_id`. Defaults to `0` if missing (first run).
2. Runs two SQL queries against `~/.screenpipe/db.sqlite`:
   - **OCR**: `SELECT timestamp, app_name, window_name, full_text FROM frames WHERE id > $LAST_FRAME AND full_text IS NOT NULL AND length(full_text) > 0 ORDER BY id ASC`
   - **Audio**: `SELECT ac.timestamp, a.transcription, a.device FROM audio_transcriptions a JOIN audio_chunks ac ON a.audio_chunk_id = ac.id WHERE a.id > $LAST_AUDIO ORDER BY a.id ASC`
3. If both queries return empty, prints "No new data to export." and exits 0.
4. Otherwise, writes a single markdown file to `~/Documents/Obsidian Vault/1 - unprocessed/screenpipe_YYYY-MM-DD_HH-MM-SS.md` with two sections:
   - `## Audio Transcriptions` — each entry tagged with timestamp + device
   - `## Screen OCR` — each entry tagged with timestamp + `app — window` label
5. Updates the marker files to the current `MAX(id)` from each table, so the next run starts where this one ended.

### Non-obvious decisions

**Why query `frames.full_text` and not `frames.ocr_text`**: Modern Screenpipe prefers the macOS Accessibility API and skips OCR when accessibility text is available. `full_text` is the merged column. Querying just `ocr_text` misses most frames.

**Why timestamps in `America/Los_Angeles`**: Screenpipe stores UTC. I want the exported markdown to reflect the time *I* experienced events, not server time. The script uses `TZ='America/Los_Angeles' date -j -f ...` to convert. Change this to your timezone, or strip it if you want UTC.

**Why `replace(f.full_text, char(10), ' ')` in the OCR query**: Newlines inside OCR text break the `IFS='|' read` parsing in the bash loop. Replacing with spaces is harmless for downstream consumption.

**Marker files, not last-modified-time on the output**: Cleaner, more explicit, and survives clock changes / filesystem timestamp weirdness.

### Sanitized source

See [`scripts/screenpipe-export.sh`](./scripts/screenpipe-export.sh).

---

## Script 2: `screenpipe-cleanup.sh`

Two `find -delete` lines. That's it.

```bash
#!/bin/bash
find ~/.screenpipe/data -name "*.jpg" -mmin +60 -delete 2>/dev/null
find ~/.screenpipe/data -name "*.mp4" -mmin +60 -delete 2>/dev/null
```

### Why this exists

Screenpipe stores raw video frames and short MP4 clips on disk in addition to the SQLite text. The OCR/transcription pass runs against those raw files — they're staging, not the source of truth. After ~1 hour they're useless to me (the text and audio transcripts are already in the DB), but they accumulate at ~50 MB per hour of active capture.

`--retention-days 1` in the daemon config handles longer-term cleanup, but I want the disk freed sooner. The cleanup script bounds the working set to ~1 hour of raw media.

If you have plenty of disk and don't care about the staging files, you can skip this script entirely.

---

## Script 3: `process-screenpipe.sh`

This is where Claude Code gets invoked. The script handles concurrency control, race-condition mitigation, and the actual CLI call.

### What it does, in order

1. **Lockfile guard**: checks `/tmp/process-screenpipe.lock`. If present and <30 min old, exits silently. If older than 30 min, treats it as stale and removes it. (This was a paranoid early decision; in practice the cron `&&` chain already serializes everything. The lock is belt-and-suspenders for the case where I also have launchd watching the inbox folder.)
2. **Sleeps 90 seconds**. Originally added to mitigate a race condition with launchd-triggered runs (file appearing mid-export). With pure cron + `&&`, this is no longer strictly necessary, but I leave it because (a) it's harmless, (b) it gives any in-flight large file copies time to finish, and (c) historic failure mode prevention.
3. **Scans the inbox**: `find "$VAULT/1 - unprocessed" -type f ! -name '.*'`. Filters out `.DS_Store` and other dotfile noise. If empty, logs "No ingestable files found" and exits.
4. **`cd` to the vault root** so all relative paths in the skill work.
5. **Invokes Claude Code** in headless mode:

```bash
claude -p "Read .claude/skills/unprocessed-ingest/SKILL.md and execute it on all files in 1 - unprocessed/." \
       --allowedTools "Read,Write,Edit,Bash,Glob,Grep" \
       >> /tmp/screenpipe-auto.log 2>&1
```

6. **Logs the exit code** with a timestamp.

### Why these tool restrictions

`--allowedTools "Read,Write,Edit,Bash,Glob,Grep"` is the safety boundary for cron-triggered runs. The skill needs all six to do its job (read inputs, write raw + wiki, edit existing pages, run `find` / `ls`, glob for files, grep for cross-references). It does *not* need:

- WebFetch / WebSearch — unless I'm explicitly invoking a freshness-audit, web access shouldn't happen at 3 AM
- TodoWrite — the skill is autonomous; no need for a todo UI
- Agent / Task — keeps the run flat (no recursive sub-agents) which makes log debugging trivial

If you want sub-agents (the skill can spawn parallel research agents during large ingests), add `Agent` to the allowlist. I don't, because the cron tick is supposed to be quick and predictable.

### Why `claude -p`, not the SDK

Two reasons. First, the skill is ~500 lines of natural-language instructions. Reproducing all of Claude Code's tool wiring (file diffs, parallel tool calls, error recovery) in a Python SDK harness would be ~3,000 lines and a lot of bugs. The CLI gives you all of that for free.

Second, authentication. The CLI on macOS reads OAuth tokens from `~/.claude/.credentials.json` — a plain `0600` file. cron can read that file (same UID owns it). No environment variables to inject, no Keychain shenanigans. (I had to learn this the hard way; see [`09-lessons-learned.md`](./09-lessons-learned.md).)

### Sanitized source

See [`scripts/process-screenpipe.sh`](./scripts/process-screenpipe.sh).

---

## End-to-end timing

A typical no-new-files tick:

```
00:30:00  cron fires
00:30:00  screenpipe-export.sh queries DB, finds nothing, exits 0
00:30:00  screenpipe-cleanup.sh deletes 0–5 stale files, exits 0
00:30:00  process-screenpipe.sh acquires lock, sleeps 90s
00:31:30  scans inbox, finds nothing, exits 0
00:31:30  done
```

A typical "fresh screenpipe dump, no other files" tick:

```
00:30:00  cron fires
00:30:00  screenpipe-export.sh writes a ~100 KB md file, exits 0
00:30:00  screenpipe-cleanup.sh prunes ~30 MB of jpg/mp4, exits 0
00:30:00  process-screenpipe.sh acquires lock, sleeps 90s
00:31:30  scans inbox, finds 1 file
00:31:30  invokes claude -p
00:32:00  Claude reads the skill, dispatches, processes the screenpipe file
00:32:30  Claude writes raw, change-summary, updates relevant wiki pages
00:33:00  Claude appends to log.md, exits
00:33:00  done
```

A heavy "Claude account export landed" tick (rare, manual):

```
00:30:00  cron fires
00:30:00  screenpipe-export.sh writes a small md
00:30:00  cleanup
00:31:30  process-screenpipe.sh starts claude
00:32:00  Claude sees a 100 MB conversations.json + the screenpipe md
00:32:00  Claude spawns 6 parallel sub-agents to process conversation batches
00:45:00  agents finish, main thread aggregates
00:45:00  Claude writes ~30 raw files, ~10 source-summaries, ~25 wiki updates
00:46:00  done
```

The cron tick happily takes 15+ minutes when there's real work. The lockfile prevents the next tick at `00:45` from doubling up.

---

## Deprecated: the launchd plist

Earlier in the project I had a launchd plist watching the inbox folder for changes:

```xml
<key>WatchPaths</key>
<array>
    <string>~/Documents/Obsidian Vault/1 - unprocessed</string>
</array>
<key>ThrottleInterval</key>
<integer>300</integer>
```

This is event-driven instead of time-driven — file appears, launchd fires the script, much lower latency. But it doesn't work because of the TCC sandbox issue. The plist is included in [`scripts/`](./scripts/) for reference, but unloaded on my machine. **Don't use it.** See [`09-lessons-learned.md`](./09-lessons-learned.md) for the full diagnosis.

---

## Files in this section

- [`scripts/screenpipe-export.sh`](./scripts/screenpipe-export.sh) — query SQLite, write inbox md
- [`scripts/screenpipe-cleanup.sh`](./scripts/screenpipe-cleanup.sh) — prune raw media >1 hour old
- [`scripts/process-screenpipe.sh`](./scripts/process-screenpipe.sh) — invoke Claude Code on the inbox
- [`scripts/com.user.screenpipe-process.plist`](./scripts/com.user.screenpipe-process.plist) — deprecated launchd version, kept for reference
