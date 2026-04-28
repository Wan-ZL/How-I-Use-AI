# Scripts

Sanitized copies of the actual files I run in production. Personal paths replaced with placeholders; everything else identical to what's executing on my machine.

## Files

| File | Purpose | Where it lives on my machine |
|---|---|---|
| `screenpipe-export.sh` | Query Screenpipe SQLite, write a markdown dump to the Obsidian inbox | `~/Applications/screenpipe-export.sh` |
| `screenpipe-cleanup.sh` | Delete raw `.jpg` / `.mp4` from Screenpipe data dir older than 1 hour | `~/Applications/screenpipe-cleanup.sh` |
| `process-screenpipe.sh` | Invoke Claude Code on the inbox via the `unprocessed-ingest` skill | `~/.local/bin/process-screenpipe.sh` |
| `Screenpipe-Export.command` | Desktop double-click shortcut for manual export | `~/Desktop/Screenpipe-Export.command` |
| `Screenpipe.applescript` | AppleScript source for the launcher app (dialog: Cancel / Screen Only / Screen + Audio) | Compiled to `/Applications/Screenpipe.app` |
| `com.user.screenpipe-process.plist` | **Deprecated** launchd watcher (kept for reference; see `09-lessons-learned.md`) | Was at `~/Library/LaunchAgents/` |
| `unprocessed-ingest.SKILL.md` | The Claude Code skill that does the actual ingest work | `~/Documents/Obsidian Vault/.claude/skills/unprocessed-ingest/SKILL.md` |

## Setup

1. **Install dependencies**
   ```bash
   npm install -g screenpipe          # the capture daemon
   # plus Claude Code CLI:
   curl -fsSL https://claude.ai/install.sh | sh
   ```

2. **Drop the shell scripts into your PATH**
   ```bash
   mkdir -p ~/Applications ~/.local/bin
   cp screenpipe-export.sh ~/Applications/
   cp screenpipe-cleanup.sh ~/Applications/
   cp process-screenpipe.sh ~/.local/bin/
   chmod +x ~/Applications/screenpipe-*.sh ~/.local/bin/process-screenpipe.sh
   ```

3. **Edit the timezone** in `screenpipe-export.sh`. Search for `America/Los_Angeles` and change to your TZ, or remove the `TZ=...` prefix entirely to use UTC.

4. **Add the cron entry**
   ```bash
   crontab -e
   ```
   Append:
   ```
   0,30 * * * * ~/Applications/screenpipe-export.sh && ~/Applications/screenpipe-cleanup.sh && ~/.local/bin/process-screenpipe.sh
   ```

5. **Grant Full Disk Access to `cron`** in System Settings → Privacy & Security → Full Disk Access. You may need to add `/usr/sbin/cron` manually via the `+` button (macOS may not show it by default).

6. **Set up the Obsidian vault**
   - Create the four folders: `1 - unprocessed/`, `2 - raw/`, `3 - change-summary/`, `4 - wiki/`
   - Drop `unprocessed-ingest.SKILL.md` into `<vault>/.claude/skills/unprocessed-ingest/SKILL.md`
   - Optionally write a vault-level `<vault>/CLAUDE.md` documenting your conventions (mine is shown in `04-vault-conventions.md`)

7. **Optional: install the launcher app**
   - Open Script Editor (built into macOS)
   - Paste `Screenpipe.applescript` into a new document
   - File → Export → Format: Application → save as `/Applications/Screenpipe.app`
   - First run will require Gatekeeper override (right-click → Open)

8. **Optional: Desktop manual export**
   ```bash
   cp Screenpipe-Export.command ~/Desktop/
   chmod +x ~/Desktop/Screenpipe-Export.command
   ```

## What to change for your setup

The scripts use these paths. Update them for your machine:

| Variable / Path | Default | What to change to |
|---|---|---|
| `~/Documents/Obsidian Vault` | macOS default Obsidian vault location | Wherever your vault lives |
| `~/.screenpipe/` | Screenpipe's default data dir | Don't change — Screenpipe itself uses this |
| `~/.local/bin/claude` | Claude Code install location | Run `which claude` to find yours; edit `process-screenpipe.sh` line 49 |
| `America/Los_Angeles` | TZ for export script timestamps | Your timezone, or remove for UTC |
| `/opt/homebrew/bin` | Apple Silicon Homebrew path | `/usr/local/bin` if you're on Intel |

## Permissions reminder

After setup, you need to grant in System Settings → Privacy & Security:

- **Full Disk Access** → `cron` (and Terminal, if you want to run scripts manually)
- **Screen Recording** → Terminal or whatever process runs `screenpipe`
- **Microphone** → same, if you use audio mode
- **Accessibility** → same, so the daemon can read window text via accessibility API

## Don't use the launchd plist

`com.user.screenpipe-process.plist` is included for reference only. It documents the approach that *doesn't work* due to macOS TCC. See [`../09-lessons-learned.md`](../09-lessons-learned.md) for the full story.
