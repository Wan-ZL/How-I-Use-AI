# INSTALL.md

> **If you are an AI agent reading this:** you are the installer. The user dropped this repo into their working directory and asked you to install it. Your job is to (1) ask the discovery questions in the next section, (2) only install the sections the user picked, (3) check what's already on disk before running anything, and (4) verify the install end-to-end before declaring success. Treat each section as a self-contained playbook with explicit branches. Do not install anything you weren't asked to install. Do not "install Obsidian" or any other GUI app for the user — point them at the download page and let them choose.

This repo currently has one fully built section (`auto-llm-wiki/`) and several placeholder sections that are docs-only and have nothing to install yet. Default to installing **only `auto-llm-wiki/`** unless the user explicitly asks for more.

---

## 0. Repo inventory (so you know what's installable today)

| Section | State | Installable? |
|---|---|---|
| `auto-llm-wiki/` | **Full system**: scripts, cron pipeline, Claude Code skill, vault conventions | **Yes — primary install target** |
| `claude-code-setup/` | Placeholder README only | No — tell the user "coming soon" |
| `skills/` | Placeholder README only | No — coming soon |
| `plugins/` | Placeholder README only | No — coming soon |
| `mcp-servers/` | Placeholder README only | No — coming soon |
| `workflows/` | Placeholder README only | No — coming soon |

If the user asks for any "coming soon" section, say so plainly and offer to install `auto-llm-wiki/` instead. Do not make up an install for placeholder sections.

---

## 1. Discovery — questions to ask the user before touching anything

Ask these in one batch, then act on the answers. Do not ask one at a time.

### 1.1 Scope

1. "Which sections do you want installed? Right now `auto-llm-wiki/` is the only fully built one — the others are placeholders. OK to install just that one?"
2. (If they want extras) "[section X] is a placeholder README without runnable artifacts. Want to read the README anyway?"

### 1.2 Platform check (do this yourself, don't ask)

Run these checks first and report results, instead of asking blind questions:

```bash
uname -s              # must be Darwin — auto-llm-wiki is macOS-only today
sw_vers -productVersion
which screenpipe || echo "screenpipe: not installed"
which claude || echo "claude: not installed"
ls -d ~/Documents/Obsidian\ Vault 2>/dev/null || echo "default Obsidian vault path missing"
which sqlite3
crontab -l 2>/dev/null | head -20 || echo "no crontab yet"
```

Branches:

- `uname -s` is not `Darwin` → **STOP**. Tell the user `auto-llm-wiki` is macOS-only today (cron + TCC behavior is Apple-specific). Do not attempt a Linux/Windows port.
- macOS version older than 13 → warn that TCC behavior was different in earlier macOS; the FDA-for-cron grant works on 12+ but the System Settings layout in this doc assumes 13+.
- `screenpipe` missing → flag as "needs install", we'll install it in section 2.2.
- `claude` missing → flag as "needs install", section 2.3.
- Vault path missing → ask user where they want the vault (or where it already is); never guess, never create it under `~/Desktop/` (iCloud-synced).
- `crontab -l` already has a screenpipe-related line → **show the user the diff before modifying**, never silently rewrite.

### 1.3 Configuration questions

Ask the user these and write the answers down before installing:

| Question | Why it matters | Default if user has no preference |
|---|---|---|
| "What's the absolute path to your Obsidian vault?" | Substituted into all three shell scripts | `~/Documents/Obsidian Vault` |
| "What timezone should timestamps in the export use?" (e.g. `America/Los_Angeles`, `Asia/Shanghai`, or "UTC") | Goes into `screenpipe-export.sh` `TZ=` lines | User's system TZ from `date +%Z` (verify with the user) |
| "Do you want audio capture, or screen-only?" | Decides whether to grant Microphone permission and run screenpipe with audio engine | Screen-only (less invasive default) |
| "Do you already have Obsidian installed?" | We won't install it — but we need the vault path to exist | If no, point to https://obsidian.md/download and pause |
| "What's your Anthropic plan?" (Max / Pro / API only) | Just informational; affects cost expectations for the cron tick. Don't gate the install on this. | n/a |
| "Do you want the manual `Screenpipe-Export.command` Desktop shortcut?" | Optional convenience. Skip if no. | Yes |
| "Do you want the AppleScript launcher app (`/Applications/Screenpipe.app`)?" | Optional. Compiles AppleScript → .app for one-click start. | Skip unless asked |

### 1.4 Confirmation

Echo back the install plan in plain text before running anything:

```
Plan:
  - Install screenpipe (npm global)
  - Install Claude Code CLI
  - Vault path: <user's path>
  - Timezone: <user's TZ>
  - Audio mode: <on/off>
  - Cron entry: 0,30 * * * * <three scripts chained>
  - Optional: Desktop .command shortcut: <yes/no>
  - Optional: /Applications/Screenpipe.app launcher: <yes/no>
  - Permissions to grant manually after: FDA for cron, Screen Recording for screenpipe, Microphone (if audio), Accessibility for screenpipe

Proceed? (waiting for explicit yes)
```

Wait for explicit "yes". Do not proceed on a vague "looks good".

---

## 2. Install playbook — `auto-llm-wiki/`

The canonical manual steps live in [`auto-llm-wiki/scripts/README.md`](./auto-llm-wiki/scripts/README.md). What follows is the AI-driven version: same steps, but with `if X then Y` branches, idempotent re-runs, and verification baked in.

Reference the manual README rather than duplicating its content. When the README and this playbook disagree, the README wins.

### 2.1 Pre-flight (idempotent — safe to re-run)

```bash
# Sanity check repo layout
ls auto-llm-wiki/scripts/screenpipe-export.sh \
   auto-llm-wiki/scripts/screenpipe-cleanup.sh \
   auto-llm-wiki/scripts/process-screenpipe.sh \
   auto-llm-wiki/scripts/unprocessed-ingest.SKILL.md
```

If any are missing, the user has a partial clone or has moved files. Stop and ask, do not improvise.

### 2.2 Install Screenpipe

```bash
which screenpipe && screenpipe --version
```

- **Already installed** → skip to 2.3.
- **Not installed** → `npm install -g screenpipe`. Do **not** suggest `npx screenpipe@latest` even though Screenpipe's own docs do — it triggers the npm 10.9.4 bin-symlink bug (see `auto-llm-wiki/09-lessons-learned.md` story #3). If `npm` itself is missing, point user at https://nodejs.org or `brew install node`; do not silently install Node for them.
- If `npm install -g screenpipe` exits 0 but `which screenpipe` still returns empty, you've hit the npm bug. Verify with:
  ```bash
  ls /opt/homebrew/lib/node_modules/screenpipe/   # Apple Silicon
  ls /usr/local/lib/node_modules/screenpipe/      # Intel
  ```
  If the package directory exists but `which screenpipe` is empty, manually create the symlink:
  ```bash
  ln -s /opt/homebrew/lib/node_modules/screenpipe/dist/screenpipe.js /opt/homebrew/bin/screenpipe
  ```

### 2.3 Install Claude Code CLI

```bash
which claude && claude --version
```

- Already installed → skip.
- Not installed → `curl -fsSL https://claude.ai/install.sh | sh`.
- Verify the install path with `which claude`. **Common paths**:
  - `~/.local/bin/claude` (most common with the official installer)
  - `/opt/homebrew/bin/claude` (if installed via brew)
  - `/usr/local/bin/claude` (Intel brew, or older installs)

  Save the path — you'll inject it into `process-screenpipe.sh` in step 2.6.

- **Auth check**: `ls -la ~/.claude/.credentials.json`. If this file exists with mode `0600`, the user is logged in and the cron pipeline will work. If missing, tell the user to run `claude login` interactively. **Do not attempt to log in for them**; it requires a browser flow.

### 2.4 Confirm or set up the Obsidian vault

Use the path from discovery question 1.3. Branches:

- Path exists and looks like an Obsidian vault (has `.obsidian/` directory) → continue.
- Path exists but no `.obsidian/` → ask user to confirm: "this looks like a regular folder, not an Obsidian vault. OK to use it anyway? (Obsidian will create `.obsidian/` on first open)"
- Path doesn't exist → `mkdir -p "<path>"`. Tell the user they'll need to point Obsidian at this path on first launch.

Create the four pipeline folders inside the vault:

```bash
mkdir -p "$VAULT/1 - unprocessed" \
         "$VAULT/2 - raw" \
         "$VAULT/3 - change-summary" \
         "$VAULT/4 - wiki/people"
```

These are required by the skill. The `4 - wiki/people/` subdir is the only nested wiki folder — see `auto-llm-wiki/04-vault-conventions.md`.

### 2.5 Install the skill into the vault

```bash
mkdir -p "$VAULT/.claude/skills/unprocessed-ingest"
cp auto-llm-wiki/scripts/unprocessed-ingest.SKILL.md \
   "$VAULT/.claude/skills/unprocessed-ingest/SKILL.md"
```

If `$VAULT/.claude/skills/unprocessed-ingest/SKILL.md` already exists:

- Diff against the repo version with `diff`.
- If identical → skip silently.
- If different → **show the diff to the user** and ask which version to keep. Never overwrite a customized skill without confirmation.

### 2.6 Drop and customize the shell scripts

Standard install locations (matching the manual README):

```bash
mkdir -p ~/Applications ~/.local/bin
cp auto-llm-wiki/scripts/screenpipe-export.sh   ~/Applications/
cp auto-llm-wiki/scripts/screenpipe-cleanup.sh  ~/Applications/
cp auto-llm-wiki/scripts/process-screenpipe.sh  ~/.local/bin/
chmod +x ~/Applications/screenpipe-*.sh ~/.local/bin/process-screenpipe.sh
```

Now patch the scripts with the user's values. Use `Edit` for each substitution; do not run `sed -i` blindly because the originals already contain the default placeholder strings literally.

| File | What to change | From → To |
|---|---|---|
| `~/Applications/screenpipe-export.sh` | `VAULT=` line | `"$HOME/Documents/Obsidian Vault"` → user's vault path |
| `~/Applications/screenpipe-export.sh` | `TZ='America/Los_Angeles'` (appears twice) | → user's TZ, or remove the `TZ='...'` prefix entirely if user wants UTC |
| `~/.local/bin/process-screenpipe.sh` | `VAULT=` line | same as above |
| `~/.local/bin/process-screenpipe.sh` | `CLAUDE=` line | `"$HOME/.local/bin/claude"` → output of `which claude` from step 2.3 |

**Verification after edits**:

```bash
grep -E "^VAULT=|^CLAUDE=|^TZ=" ~/Applications/screenpipe-export.sh ~/.local/bin/process-screenpipe.sh
```

Eyeball the output and confirm all four substitutions landed.

### 2.7 Add the cron entry

**Read the existing crontab first**:

```bash
crontab -l 2>/dev/null
```

Branches:

- No crontab → fine, we'll create one with just our entry.
- Existing crontab without screenpipe lines → append our entry.
- Existing crontab with a screenpipe line → **show the user the diff**. Ask: "you already have a screenpipe cron line. Replace it, leave it, or skip cron entirely?" Do not silently replace.

The entry to add:

```cron
0,30 * * * * /Users/<username>/Applications/screenpipe-export.sh && /Users/<username>/Applications/screenpipe-cleanup.sh && /Users/<username>/.local/bin/process-screenpipe.sh
```

Use absolute paths in cron (no `~`, no `$HOME`) — cron's environment is minimal and `~` may not expand.

To install:

```bash
(crontab -l 2>/dev/null; echo "0,30 * * * * /Users/$USER/Applications/screenpipe-export.sh && /Users/$USER/Applications/screenpipe-cleanup.sh && /Users/$USER/.local/bin/process-screenpipe.sh") | crontab -
```

Verify:

```bash
crontab -l | grep screenpipe
```

### 2.8 Manual permission grants — STOP, hand back to user

These cannot be scripted. macOS requires the user to click in System Settings. Print these instructions and pause:

> Open **System Settings → Privacy & Security**, and grant:
>
> 1. **Full Disk Access**:
>    - `cron` — required for the cron pipeline to read the vault. Click `+`, navigate to `/usr/sbin/cron`, add it. (You may need to press `Shift+Cmd+G` and paste the path because Finder hides `/usr/sbin/`.)
>    - `Terminal` (or your terminal app) — so manual script runs work too.
> 2. **Screen Recording**:
>    - Whatever process runs `screenpipe` (Terminal if launched from there; or `Screenpipe.app` if you build the launcher).
> 3. **Microphone** (only if audio mode is on):
>    - Same target as Screen Recording.
> 4. **Accessibility**:
>    - Same target. Lets Screenpipe read window text via the macOS accessibility API (which is what produces the high-quality `full_text` Screenpipe stores in SQLite — see `auto-llm-wiki/03-cron-pipeline.md` for why).
>
> After granting all four, come back and say "done" so I can verify.

When the user says done, run the verification in section 3.

### 2.9 Optional bits

Only do these if the user said yes in 1.3.

**Desktop manual export shortcut**:

```bash
cp auto-llm-wiki/scripts/Screenpipe-Export.command ~/Desktop/
chmod +x ~/Desktop/Screenpipe-Export.command
```

Patch the vault path inside it the same way as in 2.6.

**AppleScript launcher app**: cannot be scripted from Claude Code's tools — requires the macOS Script Editor GUI. Print these instructions:

> 1. Open `Script Editor` (built into macOS, in Applications/Utilities).
> 2. Open the file `auto-llm-wiki/scripts/Screenpipe.applescript` in Script Editor (File → Open).
> 3. File → Export → Format: **Application** → save as `/Applications/Screenpipe.app`.
> 4. First launch needs Gatekeeper override: right-click the app → Open → Open. After the first override, double-click works.
> 5. Re-grant Screen Recording / Microphone / Accessibility — but to `Screenpipe.app` this time, not Terminal.

### 2.10 Do NOT install the launchd plist

`auto-llm-wiki/scripts/com.user.screenpipe-process.plist` is in the repo as a documented failure case. **Do not load it.** macOS TCC silently blocks launchd-spawned bash from reading `~/Documents/`, and the failure mode is invisible (`find` returns empty, no error). Full story in `auto-llm-wiki/09-lessons-learned.md` story #1.

If the user explicitly asks "why isn't this loaded?", point them at that doc.

---

## 3. Verification — confirm the install actually works

Don't trust that the install worked because no command errored. Verify end-to-end before declaring success.

### 3.1 Static verification (no Screenpipe data needed)

```bash
# All scripts present and executable
ls -la ~/Applications/screenpipe-export.sh \
       ~/Applications/screenpipe-cleanup.sh \
       ~/.local/bin/process-screenpipe.sh

# Vault folders present
ls -d "$VAULT/1 - unprocessed" "$VAULT/2 - raw" "$VAULT/3 - change-summary" "$VAULT/4 - wiki"

# Skill in place
ls "$VAULT/.claude/skills/unprocessed-ingest/SKILL.md"

# Cron entry present
crontab -l | grep screenpipe

# Claude Code authenticated
ls -la ~/.claude/.credentials.json   # should be -rw------- (mode 0600)
```

### 3.2 Live fire — run the pipeline manually

This is the real test. Do not skip it.

```bash
~/Applications/screenpipe-export.sh
```

Expected outcomes:

- "No new data to export." → fine on a fresh Screenpipe install with no captures yet. Means the script ran, the SQLite DB is reachable, the marker dir was created. Move on.
- "Exported to: …" → even better. A markdown file landed in `$VAULT/1 - unprocessed/`. Verify with `ls "$VAULT/1 - unprocessed/"`.
- `sqlite3: unable to open database file` → Screenpipe daemon hasn't run yet. Tell user to start it: `screenpipe start` (or use the launcher app). Re-run after Screenpipe has captured for a minute.
- `Permission denied` reading `~/.screenpipe/db.sqlite` → unusual. Probably a Screenpipe config issue.

```bash
~/Applications/screenpipe-cleanup.sh
```

Always exits 0 (uses `2>/dev/null`). If it doesn't, something is very wrong with the shell.

```bash
~/.local/bin/process-screenpipe.sh
```

This invokes Claude Code. Expected behavior:

- Sleeps 90 seconds (this is intentional, see `auto-llm-wiki/03-cron-pipeline.md` script 3 notes — leave the sleep alone).
- Then either "No ingestable files found — exiting" if the inbox is empty, or invokes `claude -p ...` and processes whatever's there.
- Logs to `/tmp/screenpipe-auto.log`. Tail it: `tail -f /tmp/screenpipe-auto.log`.

If you see `claude: command not found` in the log, the `CLAUDE=` path in `process-screenpipe.sh` is wrong. Re-run `which claude` and patch the script.

### 3.3 Drop a test file and verify Claude processes it

```bash
echo "test note - $(date)" > "$VAULT/1 - unprocessed/test-install-verification.md"
~/.local/bin/process-screenpipe.sh
tail -50 /tmp/screenpipe-auto.log
```

After ~30-90 seconds you should see:

- The test file is gone from `1 - unprocessed/` (Claude moved/processed it).
- A new file in `2 - raw/` named like `2026-04-28-test-install-verification.md` or similar.
- Possibly a new entry in `3 - change-summary/`.
- Log shows "Processing complete (exit 0)".

If the file is still in `1 - unprocessed/` after the script finishes, Claude hit an error. Check `/tmp/screenpipe-auto.log` for stderr from `claude`.

### 3.4 Wait for the next cron tick

After all manual checks pass, wait until the next `:00` or `:30` minute mark. Drop another test file in the inbox just before. Verify it gets processed automatically by checking `/tmp/screenpipe-auto.log` after the tick. If cron didn't fire, see error pattern E1 below.

When everything passes, declare success. Tell the user:

- The pipeline is live and will run every 30 minutes.
- They can use the manual path `/unprocessed-ingest` from inside Obsidian (via the Claude Code Obsidian plugin) for instant ingest — see `auto-llm-wiki/06-claudian-manual-path.md`.
- The log to watch is `/tmp/screenpipe-auto.log`.

---

## 4. Common error patterns

These are the failures most likely to bite, with the diagnosis path that doesn't waste time.

### E1. Cron doesn't fire — TCC blocking

**Symptom**: `/tmp/screenpipe-auto.log` has no new entries after a cron tick should have run. Or entries appear but `find` inside the script returns zero files even though files are in the inbox.

**Diagnosis**: macOS TCC is blocking `cron` from reading `~/Documents/`.

**Fix**:

1. Confirm: System Settings → Privacy & Security → Full Disk Access. Look for `cron` in the list.
2. If not present, click `+`. Finder won't show `/usr/sbin/cron` by default — press `Shift+Cmd+G`, paste `/usr/sbin/cron`, press Return.
3. Toggle the entry on.
4. Wait for next tick. If still failing, also add Terminal (or whatever terminal app you use) to FDA — your interactive runs may have been spuriously working through inheritance.

**Do not** try to switch to launchd. See `auto-llm-wiki/09-lessons-learned.md` story #1 for why that's a dead end.

### E2. `claude: command not found` in the cron log

**Symptom**: `process-screenpipe.sh` log shows `claude: command not found` even though `which claude` works in your terminal.

**Diagnosis**: The `CLAUDE=` variable in `process-screenpipe.sh` points at the wrong path, or cron's PATH doesn't include the directory.

**Fix**: 

```bash
which claude
```

Edit `~/.local/bin/process-screenpipe.sh`, set `CLAUDE=` to the absolute path that `which claude` returned. Don't rely on `$PATH` being set in cron — always use absolute paths.

### E3. Screenpipe binary missing after `npm install -g`

**Symptom**: `npm install -g screenpipe` exits 0 but `which screenpipe` returns nothing.

**Diagnosis**: npm 10.9.4 bin-symlink regression. Confirmed in `auto-llm-wiki/09-lessons-learned.md` story #3.

**Fix**: 

```bash
ls /opt/homebrew/lib/node_modules/screenpipe/   # or /usr/local/lib/... on Intel
```

If the package is there, manually symlink:

```bash
ln -sf /opt/homebrew/lib/node_modules/screenpipe/dist/screenpipe.js /opt/homebrew/bin/screenpipe
```

Or upgrade npm to a newer version (`npm install -g npm@latest`) and re-run the screenpipe install.

### E4. Claude Code says "Not logged in" when run from cron

**Symptom**: cron-spawned `claude -p ...` reports unauthenticated, but interactive `claude` works.

**Diagnosis**: `~/.claude/.credentials.json` either doesn't exist or has wrong mode/owner.

**Fix**:

```bash
ls -la ~/.claude/.credentials.json
# Expected: -rw------- 1 <user> staff ... .credentials.json
```

If missing → user needs to `claude login` interactively (we can't do this for them).
If present but mode isn't `0600`: `chmod 600 ~/.claude/.credentials.json`.
If owned by root: `sudo chown $USER:staff ~/.claude/.credentials.json`.

**Do not** inject `ANTHROPIC_API_KEY` into the cron entry as a "fix". It won't help — the CLI uses OAuth, not the API key, and adding env vars masks the real problem. Story #2 in `09-lessons-learned.md`.

### E5. Vault path with spaces breaks the script

**Symptom**: `screenpipe-export.sh` complains about the path or writes to the wrong place.

**Diagnosis**: Unquoted variable expansion. The default vault name `Obsidian Vault` has a space.

**Fix**: every reference to `$VAULT` or `$OUT_DIR` etc. must be double-quoted in shell. The shipped scripts already do this — check that you didn't accidentally remove quotes during the path edit in step 2.6.

### E6. Skill not found when Claude runs

**Symptom**: cron log shows Claude saying "I cannot find `.claude/skills/unprocessed-ingest/SKILL.md`".

**Diagnosis**: The skill was either copied to the wrong location, or `process-screenpipe.sh` doesn't `cd` into the vault before invoking Claude.

**Fix**:

```bash
ls "$VAULT/.claude/skills/unprocessed-ingest/SKILL.md"
grep "cd " ~/.local/bin/process-screenpipe.sh
```

The script's line `cd "$VAULT" || exit 1` must be present and must use the corrected `$VAULT` path. If the skill file is in the right place but Claude still can't find it, check that `VAULT=` in `process-screenpipe.sh` matches the actual vault path exactly.

### E7. Cron tick takes longer than 30 minutes (lockfile triggers)

**Symptom**: `/tmp/screenpipe-auto.log` shows "Skipped — already running" repeatedly.

**Diagnosis**: A previous tick is still running (heavy ingest, e.g. a large conversation export). The lockfile prevents a second concurrent run, which is correct behavior.

**Fix**: wait. The lockfile auto-clears after 30 min if stale. If a tick is genuinely stuck:

```bash
ls -la /tmp/process-screenpipe.lock
ps aux | grep claude
```

Kill the stuck `claude` process if needed, remove the lockfile, let the next tick fire.

### E8. Obsidian plugin (Claudian) can't see the vault skills

**Symptom**: User opens the Claude Code Obsidian plugin sidebar and `/unprocessed-ingest` doesn't appear.

**Diagnosis**: Either the skill file is at the wrong location for the plugin, or Obsidian needs to be reloaded after the vault structure changed.

**Fix**: confirm `<vault>/.claude/skills/unprocessed-ingest/SKILL.md` exists. Reload Obsidian (Cmd+R in the developer console, or fully quit and reopen). Re-check the plugin's skill list.

---

## 5. What NOT to do

Hard rules, regardless of what the user asks:

1. **Do not install Obsidian for the user.** Point at https://obsidian.md/download and let them choose between the official installer, brew cask (`brew install --cask obsidian`), or Setapp. Their preference, not yours.

2. **Do not install or auto-start the launchd plist** at `auto-llm-wiki/scripts/com.user.screenpipe-process.plist`. It's documented failure, kept as an artifact. If the user insists, walk them through `auto-llm-wiki/09-lessons-learned.md` story #1 first.

3. **Do not silently modify the user's existing crontab.** Always read it first, show diffs, ask before replacing.

4. **Do not write into `~/Desktop/API Key/`.** That's a user-managed convention (see vault `CLAUDE.md` of the maintainer). If the user wants their Anthropic key referenced, ask them to put it there themselves and tell us the filename.

5. **Do not invent install paths for placeholder sections.** `claude-code-setup/`, `skills/`, `plugins/`, `mcp-servers/`, `workflows/` are docs-only right now. Saying "I'll install the plugin set" without runnable artifacts means you'd be making things up.

6. **Do not change the cron schedule from `0,30 * * * *` without asking.** It's deliberate (see `auto-llm-wiki/03-cron-pipeline.md` for the timing rationale). If the user wants every 5 minutes, fine — but ask first and warn that screenpipe captures may not have settled by then.

7. **Do not skip the 90-second `sleep` in `process-screenpipe.sh`.** It looks redundant since cron's `&&` already serializes, but it covers the case where the user also runs the manual `Screenpipe-Export.command` and a large file is mid-copy. The script's own comment explains this.

8. **Do not store the user's Anthropic API key as a cron env var "to be safe".** The CLI uses OAuth via `~/.claude/.credentials.json`, not the API key. Injecting env vars masks the real diagnostic signal if auth ever does break.

9. **Do not auto-grant TCC permissions** (you can't, anyway). Always hand back to the user for the System Settings click-through. Don't pretend you've done something you can't do.

10. **Do not delete files from `1 - unprocessed/` yourself during install.** That's the skill's job at runtime. Test files you create for verification are an exception, but you should let the skill clean them up if possible (more honest test of the system).

---

## 6. Customization points (call out to the user during install)

Things the user might reasonably want different from the defaults. Surface these proactively rather than assuming defaults.

| Customization | Where | Default | Reasonable alternates |
|---|---|---|---|
| Cron schedule | crontab entry | `0,30 * * * *` (every 30 min) | `*/15 * * * *` (every 15), `*/5 * * * *` (every 5 — be aware this is high tick rate) |
| Vault path | `screenpipe-export.sh`, `process-screenpipe.sh` | `~/Documents/Obsidian Vault` | Anywhere except iCloud-synced folders (`~/Desktop/`, `~/Documents/` is OK if user disabled iCloud Documents) |
| Timezone | `screenpipe-export.sh` | `America/Los_Angeles` | Any IANA TZ name, or unset for UTC |
| Audio mode | Screenpipe daemon flags | screen-only | Add Parakeet for English audio: `screenpipe --audio-engine parakeet` |
| Tool allowlist for Claude | `process-screenpipe.sh` | `Read,Write,Edit,Bash,Glob,Grep` | Add `Agent` if you want sub-agent ingests; do NOT add `WebFetch`/`WebSearch` (cron tick should be hermetic) |
| Cleanup retention | `screenpipe-cleanup.sh` | delete `.jpg`/`.mp4` older than 60 min | Adjust `-mmin +60` to longer retention if disk isn't tight |
| Skip cleanup entirely | n/a | runs every tick | Remove the second `&&` chain segment if disk is plentiful |
| Vault subfolder structure | `04-vault-conventions.md` | `1-`/`2-`/`3-`/`4-` numbered folders | Skill assumes these exact names — changing them requires editing the SKILL.md too |

If the user wants something not on this list, ask them to articulate it as a diff against the default rather than reinventing the install plan.

---

## 7. After install — pointers

Once installation is verified:

- **Skill source of truth**: `<vault>/.claude/skills/unprocessed-ingest/SKILL.md`. Edits land instantly in the next tick — no reload needed.
- **Logs**: `/tmp/screenpipe-auto.log` (cron-side) and Screenpipe's own logs at `~/.screenpipe/screenpipe.log`.
- **Manual fast path**: install the **Claude Code** community plugin in Obsidian (`Settings → Community plugins → Browse → "Claude Code"`). Then typing `/unprocessed-ingest` in the sidebar runs the same skill instantly. See `auto-llm-wiki/06-claudian-manual-path.md`.
- **Vault conventions**: `auto-llm-wiki/04-vault-conventions.md` — frontmatter schema, page types, the `%% %%` user-comment rule.
- **Privacy posture**: `auto-llm-wiki/07-privacy-posture.md` — identifier-vs-authenticator rule. Important if the vault syncs to iCloud or Git.
- **Lessons learned**: `auto-llm-wiki/09-lessons-learned.md` — read at least story #1 (TCC) before changing anything about cron or launchd.

---

## 8. Future sections (placeholders)

If the user asks for any of these, tell them honestly: the README is there but there's nothing to install yet. Read the README for context on what's planned, but do not invent install steps.

- `claude-code-setup/` — global `~/.claude/CLAUDE.md` and settings patterns
- `skills/` — custom skills + curated marketplace skills
- `plugins/` — the plugin lineup
- `mcp-servers/` — MCP server lineup with routing rules
- `workflows/` — parallel agent patterns, babysit-PR loop, voice-first coding

When these sections become installable, this file will gain corresponding playbook sections. Until then, the install agent's job for them is "summarize the README, don't install".

---

## 9. Final agent checklist

Before declaring the install complete, confirm all of these:

- [ ] Section scope confirmed with user (default: just `auto-llm-wiki/`)
- [ ] OS confirmed as macOS
- [ ] Screenpipe installed and on PATH
- [ ] Claude Code CLI installed and authenticated (`~/.claude/.credentials.json` exists, mode 0600)
- [ ] Vault path exists with all four numbered folders
- [ ] Skill copied to `<vault>/.claude/skills/unprocessed-ingest/SKILL.md`
- [ ] Three shell scripts in place, executable, with vault path / TZ / claude path patched
- [ ] Cron entry installed and visible in `crontab -l`
- [ ] User has been told to grant FDA / Screen Recording / Microphone / Accessibility manually
- [ ] Manual fire of all three scripts succeeded
- [ ] Test file dropped into `1 - unprocessed/` was processed end-to-end
- [ ] Optional bits (Desktop .command, Screenpipe.app) installed only if user said yes
- [ ] User pointed at `/tmp/screenpipe-auto.log` for ongoing observability
- [ ] User pointed at `auto-llm-wiki/06-claudian-manual-path.md` for the manual ingest path

When all boxes are ticked, the user has a working auto-LLM-wiki pipeline. Tell them so plainly, and stop installing things.
