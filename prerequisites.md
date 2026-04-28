# Prerequisites

What you need to have, install, and pay for to run any of the systems in this repo.

This page is the install-side companion to the rest of the docs. The architecture sections explain *what* the systems do; this one tells you what to put on your machine first so the architecture sections actually run.

Currently only the `auto-llm-wiki/` section is fully built out, so most of the specifics below are calibrated to it. Future sections (`claude-code-setup/`, `mcp-servers/`, `workflows/`, etc.) will reuse the same Claude Code + Obsidian baseline and add their own MCP servers and tools on top — those will be flagged in their own READMEs as they land.

---

## 1. Operating system

**Today: macOS only.** Tested on Apple Silicon (M-series) running macOS 14+ (Sonoma and Sequoia). It will almost certainly work on Intel Macs too — the only Intel-specific note is that Homebrew lives at `/usr/local/bin/` instead of `/opt/homebrew/bin/`.

The macOS lock-in lives in three specific places:

| Component | Why it's mac-specific |
|---|---|
| `cron` | Apple grandfathers `cron` into Full Disk Access; the same trick doesn't exist on Linux because it doesn't need to (no TCC sandbox) |
| AppleScript launcher app | Native macOS scripting bridge to start the Screenpipe daemon with a dialog |
| Screenpipe permissions (Screen Recording / Microphone / Accessibility) | macOS TCC prompts and the `tccutil` ecosystem |

**What is *not* mac-specific:** the vault conventions, the four-folder structure, the frontmatter schema, the `unprocessed-ingest` skill, the privacy posture, and the Claude Code invocation pattern. All of that is plain markdown plus a CLI call — it will run on any OS where Claude Code and Obsidian both run.

### Porting notes for Linux / WSL

If you want to recreate the auto-ingest loop on Linux:

- Replace `cron` with `systemd-timer` or plain `cron` (Linux cron has no TCC equivalent — it Just Works).
- Replace the AppleScript launcher with a desktop launcher of your choice (`.desktop` file, a shell alias, a tmux popup, whatever).
- Screenpipe officially supports Linux; the CLI flags are the same, but the data dir may live somewhere other than `~/.screenpipe/`.
- Skip the Full Disk Access section entirely.
- Audio-mode permissions on Linux are PulseAudio / PipeWire-specific, not macOS Microphone TCC.

If you want to recreate it on WSL: same as Linux, except note that Screenpipe inside WSL2 cannot capture the Windows host's screen — you'd need to run Screenpipe on the Windows side and pipe data into WSL, which is more trouble than it's worth.

I haven't personally validated either port. If you do it, file an issue or PR with notes and I'll link from here.

---

## 2. Required tools

These are non-optional for the `auto-llm-wiki/` system.

### Claude Code CLI

The CLI that does all the actual ingest work. Headless mode (`claude -p "..."`) is what the cron pipeline invokes; the same binary powers the interactive sessions and the Obsidian plugin.

Install:

```bash
curl -fsSL https://claude.ai/install.sh | sh
```

Then run `claude` once interactively to walk through the OAuth login flow. This writes `~/.claude/.credentials.json` (mode `0600`), which is what cron-spawned `claude` reads at runtime — no environment variables, no Keychain involvement. (Why this matters: see `auto-llm-wiki/09-lessons-learned.md` §2 — I almost shipped a fix for an auth problem that didn't exist.)

Verify with:

```bash
which claude          # should print a path under ~/.local/bin/ or similar
claude --version
```

If `claude` isn't on your `$PATH` after install, re-source your shell rc (`source ~/.zshrc`) or open a new terminal.

### Obsidian

The reading interface for the vault. Free for personal use.

Download from <https://obsidian.md>. Install the `.dmg`, drag to Applications, open it once, and either create a new vault at `~/Documents/Obsidian Vault/` or point it at an existing folder. The vault path matters for the cron scripts — they hardcode `~/Documents/Obsidian Vault/` in the sanitized scripts; edit them if your vault lives somewhere else.

You don't need Obsidian Sync (the paid product). The system is local-first; if you want to sync the vault you can use iCloud, Syncthing, Git, Dropbox, or anything else that syncs a folder. See §7 below for the privacy implications.

### Screenpipe

The capture daemon — OCR on every visible window, optional audio transcription, local SQLite storage with PII redacted at the source.

Install **globally via npm** (do not use `npx`):

```bash
npm install -g screenpipe
```

Important: there is a known bug in npm 10.9.4 (the version Apple ships with the Node.js around that period) where `npx screenpipe@latest` silently fails to materialize the `bin/` symlink. The package downloads, but `npx` can't find the binary. The full diagnostic is in `auto-llm-wiki/09-lessons-learned.md` §3. Workaround: skip `npx`, use `npm install -g`. The binary lands at `/opt/homebrew/bin/screenpipe` (Apple Silicon) or `/usr/local/bin/screenpipe` (Intel).

Also: don't use `brew install screenpipe`. There is no stable Homebrew formula. The npm global install is the only path that's been stable for me across Node.js upgrades.

Verify with:

```bash
which screenpipe
screenpipe --version
```

### Node.js + npm

Required only because Screenpipe is distributed via npm. Any modern Node (18+) is fine.

Install via Homebrew:

```bash
brew install node
```

Or pick whatever Node manager you already use (`nvm`, `fnm`, `volta` — all work).

If you already have Node installed for other reasons, you don't need to do anything here. The system doesn't depend on a specific Node version after Screenpipe is installed.

### Obsidian community plugin: "Claude Code"

Required only if you want the manual-trigger path (Claudian — running `/unprocessed-ingest` from inside Obsidian instead of waiting for the next cron tick). The cron pipeline alone works without it.

Install:

1. In Obsidian: Settings → Community plugins → Browse
2. Search for "Claude Code"
3. Install and Enable
4. The plugin needs the Claude Code CLI already installed (above) — it shells out to it

This is a third-party plugin; the first run prompts you to confirm running community code. See `auto-llm-wiki/06-claudian-manual-path.md` for what the plugin does and the caveat about it not being the same as Claude Desktop.

---

## 3. Optional tools

You can ignore this whole section and the system still works. These are nice-to-haves.

### AppleScript launcher app

A double-clickable `.app` that pops up a dialog asking "Screen Only / Screen + Audio / Cancel" and launches Screenpipe in the right mode. Saves the friction of remembering which CLI flag combination you want.

What you'd need:

- **Script Editor** — preinstalled on macOS (`/Applications/Utilities/Script Editor.app`)
- **Familiarity with Gatekeeper override** — the first run of an unsigned `.app` from Script Editor prompts "Apple cannot verify..." You right-click → Open to bypass once, then it remembers. If you don't want to go through this, run Screenpipe directly from the CLI.

Source for the launcher is at `auto-llm-wiki/scripts/Screenpipe.applescript`. Build instructions are in `auto-llm-wiki/scripts/README.md` step 7.

### Desktop manual export trigger

A `.command` file you double-click to run `screenpipe-export.sh` on demand instead of waiting for the next cron tick. Useful when you just had a conversation and want it indexed *now*, without the 0-30 minute cron lag.

Source at `auto-llm-wiki/scripts/Screenpipe-Export.command`. Just a one-line shell wrapper; no special tools needed beyond `chmod +x`.

### MCP servers (for future sections)

The `mcp-servers/` section will document the MCP servers I run. None of them are required for `auto-llm-wiki/`. Costs and signup links are in §4 below for planning.

---

## 4. Account / subscription costs

Be honest about what this costs to run. Most of the cost is Claude Code; everything else is free or near-free.

| Service | Required? | Cost | Notes |
|---|---|---|---|
| Anthropic account (Claude Code) | Yes | $20–$200/month | See breakdown below |
| Screenpipe | Yes | Free | Open source, local-first, no account |
| Obsidian | Yes | Free | Free for personal use; commercial licenses exist but you don't need one |
| Obsidian Sync | No | $4–10/month | Skip — use iCloud / Git / Syncthing |
| Mapbox (sk token) | No (future MCP) | Free tier covers personal use | ~100k requests/month free |
| Firecrawl | No (future MCP) | Paid (~$16/month entry) | Only if you want web scraping in workflows |
| Google Maps API | No (future MCP) | Free tier (~$200/mo credit) | Free for typical personal use |
| Google Workspace OAuth | No (future MCP) | Free | Free if you have any Google account |

### Claude Code pricing (as of late 2025 / early 2026)

| Tier | Cost | Fit for this system |
|---|---|---|
| Free | $0 | Insufficient — no headless / API access for cron |
| Pro | $20/month | Workable for low-volume manual use; the every-30-minute cron will hit usage caps fast if you also use Claude interactively |
| Max ($100) | $100/month | Comfortable for cron + interactive usage. ~5x the limits of Pro. |
| Max ($200) | $200/month | What I run. Headroom for big ingests (Claude conversation-export days) plus heavy interactive use without ever hitting a cap |

For a continuously-running cron-driven ingest system that fires 48 times a day, **Max is the recommended tier**. Pro is technically possible but you'll be aware of the cap. The cost difference between Max-$100 and Max-$200 is mostly about how much *interactive* Claude Code coding you do alongside the wiki ingest — if the wiki is your only use, $100 is plenty.

These prices are from the public Anthropic pricing page. Anthropic adjusts them periodically; check <https://www.anthropic.com/pricing> for current numbers before committing.

### Realistic monthly cost

If you run only the auto-llm-wiki system and use Claude Pro: **$20/month**.
If you run the wiki plus moderate interactive coding: **$100/month** (Max).
If you run everything in this repo plus heavy parallel-agent workflows: **$200/month** (Max) plus maybe $20 for Firecrawl if you scrape.

There is no per-token billing for Claude Code on the subscription tiers — your subscription covers a usage allowance, and Claude Code uses it. The cron ticks consume tokens but not dollars-per-token, which is why the per-tick cost is "negligible" in `auto-llm-wiki/01-architecture.md`.

---

## 5. Disk space

The system is light. Numbers below are what I observe after ~3 weeks of continuous run.

| Component | Disk footprint | Notes |
|---|---|---|
| Screenpipe SQLite DB | ~200 MB rolling | Bounded by `--retention-days 1`; pruned automatically |
| Raw `.jpg` / `.mp4` frames in `~/.screenpipe/` | ~500 MB rolling | `screenpipe-cleanup.sh` deletes everything > 1 hour old |
| Obsidian vault (markdown only) | ~12 MB | After 3 weeks of typical use; grows ~4 MB/week |
| Vault including ingested binaries (PDFs, images) | depends on what you ingest | A few hundred MB if you regularly drop PDFs |
| Claude Code install | ~50 MB | One-time |
| Screenpipe install | ~80 MB | One-time |

**Steady state is small.** The two big rolling buffers (Screenpipe DB and raw frames) self-prune. The vault grows linearly but slowly because it's all text. You can run this for a year without thinking about disk.

If you ingest large attachments (full PDFs of textbooks, video transcripts, big csv dumps), the originals stored in `2 - raw/` will dominate vault size — but that's the same disk you'd use for those files anyway.

---

## 6. macOS permissions you'll have to grant

This is where most first-time setups go wrong. All of these are in **System Settings → Privacy & Security**.

| Permission | Grant to | Why |
|---|---|---|
| Screen Recording | Terminal (or whatever spawns `screenpipe`) | OCR needs to see what's on screen |
| Microphone | Same as above | Only if you use audio mode (`-a parakeet`) |
| Accessibility | Same as above | Lets Screenpipe read window titles and accessibility-tree text — fills in OCR gaps |
| Full Disk Access | `cron` | The big one — see below |
| Full Disk Access | Terminal | Optional — only if you want to run scripts manually from Terminal |

### The Full Disk Access gotcha (this is what makes everything work)

`cron` needs Full Disk Access to read your `~/Documents/` (where the vault lives). This is non-obvious because cron is a system binary and doesn't appear in the FDA list by default.

To add it:

1. System Settings → Privacy & Security → Full Disk Access
2. Click `+`
3. Press `Cmd+Shift+G`, type `/usr/sbin/cron`, press Enter
4. Select `cron` and click Open
5. Toggle the new entry on

If you skip this step, your cron job will fire on schedule, the script will run, but the `find` command at the start of `process-screenpipe.sh` will return zero files — silently. No error, no permission prompt. You'll spend hours wondering why the system isn't ingesting anything.

(I learned this the hard way with `launchd`, where the equivalent fix doesn't exist. Full story in `auto-llm-wiki/09-lessons-learned.md` §1. Short version: don't use `launchd` for shell scripts that read user folders.)

If you also want to run any of the shell scripts manually from Terminal, grant FDA to Terminal too (or to iTerm, or whatever you use). Same procedure: `+` → drag the app in → toggle on.

---

## 7. Privacy posture acknowledgment

You should read this section before deciding whether to run the system. It's not a disclaimer — it's a design constraint that affects what you put in the vault and where you sync it.

### What the system captures

- **Your screen**, continuously, while Screenpipe is running. OCR + accessibility text from every visible window. This includes anything you have on screen — emails, code, browser tabs, terminal output, video calls.
- **Your microphone**, if you start Screenpipe in `Screen + Audio` mode. Transcribed via Parakeet (English-only) or Whisper.
- **Anything you drop into `1 - unprocessed/`**: PDFs, images, JSON exports, notes, emails. The skill ingests them all.

### What protects you

Three layers:

1. **Screenpipe redacts at the source.** Before content even reaches the vault, Screenpipe's built-in redaction replaces emails (`[EMAIL]`), IP addresses (`[IP_ADDRESS]`), URLs with credentials (`[URL_WITH_CREDENTIALS]`), likely env-secrets (`[ENV_SECRET]`), and IBANs (`[IBAN]`) with placeholders. This is the first line of defense.
2. **The ingest skill enforces the identifier-vs-authenticator rule.** The skill scrubs API keys, bearer tokens, 2FA codes, password-manager content, and session cookies on a second pass. The full rule and rationale is in `auto-llm-wiki/07-privacy-posture.md`. The one-line version: *identifiers* (says who/which — email, address, account number) go in; *authenticators* (proves you are them — password, API key, token) get redacted. There's an "edge cases" table for things that are both (full bank account number, full credit card, paired access key + secret) — those get stored as last-4 only or referenced by file path, never copied in full.
3. **Your vault stays local by default.** No component of this system uploads anything anywhere. Claude Code makes API calls to Anthropic during ingest, but the *vault files* never leave your machine unless you explicitly sync them.

### If you sync the vault

If you point iCloud / Git / Syncthing / Dropbox at the vault folder, the privacy posture becomes load-bearing. The whole point of the identifier-vs-authenticator rule is that the vault becomes safe-to-sync — but only if you *follow the rule*. If you bypass the skill and hand-write API keys into a wiki page, the sync will faithfully replicate them everywhere.

Two specific recommendations:

- Keep the actual credential files (API keys, OAuth tokens) **outside the vault**. My convention is `~/Desktop/API Key/` — referenced by *path* from wiki pages, never by content. Pick any location that doesn't sync to the same destination as the vault.
- The `2 - raw/` folder contains screenpipe dumps that, while redacted, are the highest-risk part of the vault. If you're nervous, exclude `2 - raw/` from sync (every sync tool supports per-folder ignore rules).

### What you should personally decide before running this

- Are you OK with continuous screen capture on this machine? (I am, on a personal laptop. I would not be on a work machine I don't own.)
- Are you OK with the vault containing personal context — addresses, finances, health log, family conversations? (For a personal vault, yes. For a vault you share with others, no.)
- Where will the vault live, and who has access to that storage? (Local-only is safest. iCloud is fine if you're already trusting iCloud with personal documents. Public Git is *not* fine, even with the privacy posture.)

If any of those answers is "I'm not sure," skip the auto-ingest and run only the manual path (`/unprocessed-ingest` inside Obsidian on files you specifically choose to ingest).

---

## 8. Before you start: sanity checklist

Run through these before kicking off the install. If any are "no," sort it out first — it's faster than diagnosing midway.

- [ ] I have an **Anthropic account with at least Pro tier** (Max recommended for continuous cron-driven ingest).
- [ ] I have **macOS 14+ on a Mac I own** (or am OK with the porting work for Linux/WSL — see §1).
- [ ] I have **~30 minutes** for first-time install: Claude Code login + Obsidian setup + Screenpipe install + cron entry + permissions grants.
- [ ] I'm OK with **continuous screen capture** on this machine, with the redaction layers described in §7.
- [ ] I have a **plan for where credentials live** — not in the vault. (Default: `~/Desktop/API Key/`. Any path outside the vault works.)
- [ ] I've decided **whether the vault will sync** (iCloud / Git / etc.) — and if yes, I've read the privacy posture.
- [ ] I have **`brew` (or another way to install Node.js)** if I don't already have Node 18+.
- [ ] I'm comfortable granting **Full Disk Access to `cron`** in System Settings (the non-obvious step that makes everything work).

If all eight are checked, head to `auto-llm-wiki/scripts/README.md` and follow the setup steps. The first ingest tick will fire on the next `:00` or `:30` of the hour after you add the cron entry. If you want it sooner, double-click `Screenpipe-Export.command` (after you've installed it) or type `/unprocessed-ingest` in Claudian.
