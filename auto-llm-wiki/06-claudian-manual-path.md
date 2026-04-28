# Claudian — The Manual Ingest Path

The cron pipeline is fine for the steady-state. But there are moments when waiting up to 30 minutes for the next tick is unacceptable: I just had an important conversation, I dropped a PDF I want indexed *now*, or I'm sitting in front of Obsidian and the friction of switching to Terminal to trigger the export is just enough to break flow.

For those moments, there's the manual path: typing `/unprocessed-ingest` directly inside Obsidian, in the Claude Code sidebar, and watching the same skill execute against the same inbox in real time.

I call this combo **Claudian** — it's not a separate product, it's the pattern of running Claude Code as a vault-aware companion inside Obsidian.

---

## What Claudian is, exactly

There's an Obsidian community plugin that embeds Claude Code as a sidebar chat panel. The plugin gives Claude:

- A chat UI inside Obsidian's right sidebar
- Access to the vault's filesystem (read, write, edit notes)
- Awareness of the currently-open note (passed as `<current_note>` context)
- Awareness of any text selection (passed as `<editor_selection>` context)
- The vault's `.claude/skills/` directory, so vault-defined skills like `/unprocessed-ingest` work

The plugin name in Obsidian's community marketplace is **Claude Code**. I call my setup *Claudian* (Claude + Obsidian) because the *experience* of Claude embedded in the vault is meaningfully different from running Claude Code from Terminal — it's its own thing.

> **Not the same as Claude Desktop.** Claude Desktop is a standalone macOS app. The Obsidian plugin runs Claude Code, the same engine cron uses. Same skills, same tools, same allowlist semantics — just with the Obsidian UI bolted on and `<current_note>` / `<editor_selection>` automatically wired in.

---

## The instant-ingest workflow

Three steps:

1. Drop a file into `1 - unprocessed/` (could be a PDF I just downloaded, a screenshot I just took, or a note I just pasted)
2. Open Obsidian, open Claudian
3. Type `/unprocessed-ingest`

Claude reads the skill file, dispatches by type, processes the file, writes raw + change-summary + wiki updates, runs the freshness audit, and gives me a summary in chat — all in the same panel I'm reading the wiki from. Total time: usually 30–90 seconds for a single file.

The key insight: **the cron pipeline and the manual path execute exactly the same skill against exactly the same inbox.** They're not different code paths — they're different triggers for the same code path. Whichever fires first processes the file; the other one finds an empty inbox and exits.

---

## When I use which

| Scenario | Path |
|---|---|
| Background screenpipe captures during normal work | Cron (every 30 min) |
| I just got off a meeting, want the transcript indexed before I forget | Manual (Desktop `.command` to export, then Claudian to ingest) |
| I just downloaded a PDF I want to reference in the wiki right now | Manual (drop file → Claudian) |
| I'm working in Obsidian and want a wiki page updated based on what I'm reading | Manual, but with extra context: type the question in Claudian — it has `<current_note>` already, so it knows what I'm looking at |
| I paused the screenpipe daemon (e.g., during a private call) and want a manual note saved | Paste into Claudian, ask it to file as a raw entry |

The Desktop `Screenpipe-Export.command` is the pre-step for the manual path: it lands the latest screenpipe data in the inbox without waiting for cron. After that, Claudian picks it up.

---

## Why Claudian over a separate Claude Desktop window

- **The vault context is automatic.** Claudian knows what folder I'm in, what note is open, what I just selected. Claude Desktop doesn't.
- **Wiki-link rendering works.** When Claude responds with `[[Apartment Lease]]`, it's a clickable link that opens the actual page. Claude Desktop just shows it as plain text.
- **The skills are vault-local.** `.claude/skills/unprocessed-ingest/SKILL.md` is a vault file, edited like any other note. When I update the skill, the next Claudian invocation picks up the change instantly. No separate skill installation.
- **MCP server scoping is per-vault.** I can register vault-specific MCP servers in `.claude/mcp.json` that don't leak into other Claude Code projects.

---

## Configuration: vault-level vs. user-level

Claude Code reads configuration from two places, in order of precedence:

1. `.claude/` inside the current project (vault, repo, etc.) — overrides user-level
2. `~/.claude/` — user-level defaults

For Claudian I keep almost everything user-level (skills, plugins, MCP servers) so the same setup follows me into every project. The vault has just two things in its `.claude/`:

- `skills/unprocessed-ingest/SKILL.md` — vault-specific because it depends on the four-folder structure
- `settings.json` — minimal, just the permission allowlist for the few destructive operations the skill needs to perform without prompting

This means: when I open Obsidian and Claudian loads, it sees the user-level skill set (babysit-pr, claude-md improver, etc.) plus the vault-specific `/unprocessed-ingest`. Best of both worlds.

---

## A subtle thing about MCP servers in Claudian

The Obsidian plugin reads MCP server config from the *vault's* `.claude/mcp.json` only — not from `~/.claude.json`. This caught me once. I had registered a Xiaohongshu MCP server at the user level, expected it to be visible inside Obsidian, and it wasn't.

The fix is to either (a) duplicate the MCP entry in the vault's `.claude/mcp.json`, or (b) promote it to user level via the Claude Code CLI command, which writes to `~/.claude.json`. I went with (b) for almost everything, since it gives me the broadest reach. The vault `.claude/mcp.json` exists but is empty in my setup.

If you don't intend to use MCP servers from within Obsidian, you don't need to think about this at all.

---

## Permissions setup

Claudian needs the same permissions Claude Code does, plus Obsidian's plugin permission system:

- Obsidian → Settings → Community plugins → enable "Claude Code"
- Plugin settings → log in to your Anthropic account (uses the same OAuth as the CLI)
- The plugin will request permission to read/write files in the vault — grant it

If you're already running Claude Code from Terminal with `~/.claude/.credentials.json` populated, the plugin shares those credentials. No second login needed.

---

## The combined system

Putting it all together:

```
                  ┌─────────────────────────┐
                  │  1 - unprocessed/       │
                  │  (the inbox)            │
                  └────────┬────────────────┘
                           │
            ┌──────────────┴──────────────┐
            │                             │
            ▼                             ▼
   cron @ :00 and :30           /unprocessed-ingest
   (claude -p ... headless)     (Claudian, in Obsidian)
            │                             │
            └──────────────┬──────────────┘
                           │
                           ▼
              .claude/skills/unprocessed-ingest/SKILL.md
                           │
                           ▼
                 raw + change-summary + wiki updates
```

Both paths converge on the same skill, the same vault, the same outputs. The only difference is *when* and *who triggered it*.

---

## Files in this section

There's nothing to install for this section beyond the Obsidian plugin (Community plugins → Claude Code) and the skill from [`scripts/unprocessed-ingest.SKILL.md`](./scripts/unprocessed-ingest.SKILL.md), which lives in the vault, not in this repo's filesystem.
