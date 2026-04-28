#!/bin/bash
# Auto-process any file dropped into the Obsidian vault's 1 - unprocessed/ inbox
# (screenpipe dumps, json exports, md/txt notes, PDFs, images, etc.)
# Triggered by cron every 30 min (chained with screenpipe-export.sh and
# screenpipe-cleanup.sh via &&).
#
# Edit VAULT below to point at your own Obsidian vault.
# Edit the claude path below (search "claude") if your install lives elsewhere.

VAULT="$HOME/Documents/Obsidian Vault"
UNPROCESSED="$VAULT/1 - unprocessed"
LOCKFILE="/tmp/process-screenpipe.lock"
LOGFILE="/tmp/screenpipe-auto.log"
CLAUDE="$HOME/.local/bin/claude"   # adjust if `which claude` returns a different path

# Prevent concurrent runs
if [ -f "$LOCKFILE" ]; then
    # Check if the lock is stale (older than 30 minutes)
    if [ "$(find "$LOCKFILE" -mmin +30 2>/dev/null)" ]; then
        rm -f "$LOCKFILE"
    else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] Skipped — already running" >> "$LOGFILE"
        exit 0
    fi
fi
trap 'rm -f "$LOCKFILE"' EXIT
touch "$LOCKFILE"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Triggered — checking for files..." >> "$LOGFILE"

# Wait for any in-flight writers (screenpipe SQLite-dump, large json copies, etc.) to finish.
# 90s gives the export script ~1.5min to land its file.
sleep 90

# Check for any ingestable file (ignore system noise: .DS_Store, .gitkeep, dotfiles).
# Audio/video files are ingestable in spirit but the skill currently skips them — that's fine,
# they just stay in the inbox until a reader is added.
FILES=$(find "$UNPROCESSED" -type f ! -name '.*' 2>/dev/null)
if [ -z "$FILES" ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] No ingestable files found — exiting" >> "$LOGFILE"
    echo "---" >> "$LOGFILE"
    exit 0
fi

FILE_COUNT=$(echo "$FILES" | wc -l | tr -d ' ')
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Processing triggered — $FILE_COUNT file(s) found" >> "$LOGFILE"

cd "$VAULT" || exit 1

# Invoke the /unprocessed-ingest skill. The skill itself dispatches by file type
# (screenpipe / json export / md / pdf / image / etc.) and is fully autonomous.
"$CLAUDE" -p "Read .claude/skills/unprocessed-ingest/SKILL.md and execute it on all files in 1 - unprocessed/." --allowedTools "Read,Write,Edit,Bash,Glob,Grep" >> "$LOGFILE" 2>&1
EXIT_CODE=$?

if [ $EXIT_CODE -eq 0 ]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Processing complete (exit $EXIT_CODE)" >> "$LOGFILE"
else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Processing failed (exit $EXIT_CODE)" >> "$LOGFILE"
fi

echo "---" >> "$LOGFILE"
