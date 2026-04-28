# Glossary

Definitions for terms used throughout this repo. Reference, not tutorial — entries are 1-3 sentences. Where a deeper doc exists, it's linked under "See also."

Ordered alphabetically.

---

## Agent / Agentic AI

An AI program that operates in a loop: it's given a goal, picks an action, runs it via a [tool](#tool), reads the result, and decides what to do next — repeating until the goal is met or it gives up. Distinct from a "chat" AI, which only responds one turn at a time and has no tools beyond what's wired in by the host.

See also: [`getting-started.md`](./getting-started.md#if-youve-used-chatgpt-but-not-agentic-ai).

## Anthropic

The AI research and product company that builds Claude (the model), [Claude.ai](#claudeai) (the chat website), [Claude Desktop](#claude-desktop), and [Claude Code](#claude-code) (the CLI). All three "Claude" products are theirs; they share a brand but do different things.

## Claude Code

Anthropic's official command-line [agent](#agent--agentic-ai). You install it via `npm install -g @anthropic-ai/claude-code`, run `claude` in any terminal, and it can read your filesystem, run shell commands, and edit files autonomously inside whatever working directory you launched from. The whole repo is built around it.

See also: [`getting-started.md`](./getting-started.md#if-youve-never-used-claude-code).

## Claude Desktop

Anthropic's standalone desktop app for macOS and Windows. Wraps the Claude.ai chat experience in a native window and adds the ability to run local [MCP servers](#mcp-model-context-protocol). Different from [Claude Code](#claude-code), which is the CLI agent — Claude Desktop is mainly for chat with file attachment and MCP support.

## Claude.ai

The web-based chat product at `claude.ai`. Pure conversational interface — no filesystem access, no shell, only the tools Anthropic builds into the site (web search, artifacts, file uploads). When most non-engineers say "Claude," they mean this.

## cron

A Unix scheduler that runs commands on a fixed schedule. Pre-installed on macOS and Linux. Configured per-user with `crontab -e`. Used in this repo as the trigger for the auto-ingest pipeline because it has historical [Full Disk Access](#full-disk-access) on macOS — see the lessons-learned file for why this matters.

See also: [`auto-llm-wiki/03-cron-pipeline.md`](./auto-llm-wiki/03-cron-pipeline.md), [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md).

## Frontmatter (YAML)

A block of YAML key-value pairs at the very top of a markdown file, fenced by `---` on each side. Tools like Obsidian, Jekyll, and Hugo read it as structured metadata. The auto-llm-wiki uses it to tag every wiki page with its `type`, `tags`, `sources`, `created`, and `updated` fields.

## Full Disk Access

A macOS permission grant that lets an app read user folders like `~/Documents`, `~/Desktop`, and `~/Downloads`. Granted per-app via System Settings → Privacy & Security → Full Disk Access. The trickiest part: you grant it to a binary, not a user — and you can't grant it to system binaries like `/bin/bash`. See [TCC](#tcc-macos-transparency-consent-and-control).

## Headless mode

Running [Claude Code](#claude-code) (or any CLI agent) without an interactive terminal — typically as `claude -p "..."` invoked from a script, with stdin and stdout piped. The agent runs the prompt to completion and exits. The cron pipeline in this repo uses headless mode exclusively because there's no human present to answer prompts at 3 AM.

## Headless / autonomous skill

A [skill](#skill) designed to run end-to-end without prompting the user. The `unprocessed-ingest` skill is autonomous: it dispatches by file type, processes everything, updates the wiki, and exits — no questions asked. Distinct from interactive skills, which expect human input mid-run.

## Hook (Claude Code hook)

A script (often a shell command or small program) configured in [Claude Code](#claude-code)'s settings.json that fires automatically on lifecycle events — before a tool runs, after a session stops, when a file is edited, etc. Useful when you want behavior that happens *every* time, regardless of what Claude decides to do. Memory and CLAUDE.md instructions are advisory; hooks are enforced by the harness.

## Identifier vs authenticator (the privacy rule)

The core privacy rule for the auto-llm-wiki. **Identifiers** (username, email, account ID, IP address) say *who or which* — they're safe to store in a personal vault. **Authenticators** (passwords, API tokens, session cookies, OAuth secrets) prove *you are who you say you are* — they must never sit in plaintext, even in a personal vault, because the vault may sync to iCloud or Git or backups. Edge cases (bank account numbers, card numbers, SSN, paired access keys) are stored only as last-4 or by reference.

See also: [`auto-llm-wiki/07-privacy-posture.md`](./auto-llm-wiki/07-privacy-posture.md).

## launchd

Apple's native daemon and agent manager on macOS — what the system uses for system services and what *should* be the right tool for "run this script when a file appears in this folder." Documented in this repo as the wrong choice for personal automation that touches `~/Documents`, because launchd-spawned processes don't inherit interactive [TCC](#tcc-macos-transparency-consent-and-control) grants and you can't grant Full Disk Access to `/bin/bash`. Use [cron](#cron) instead.

See also: [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md#1-the-launchd-vs-tcc-trap-real-cause-of-two-days-of-debugging).

## LLM

Large Language Model. The class of AI that powers ChatGPT, Claude, Gemini, Llama, and similar systems. In this repo, "the model" or "the LLM" usually refers to whichever Claude version is current; the workflows are model-agnostic in principle but tested on Claude.

## MCP (Model Context Protocol)

An open protocol from Anthropic that lets [LLMs](#llm) talk to external tools through a standard interface. An MCP **server** wraps a service (Gmail, Google Maps, a database, a browser) and exposes its operations as callable tools. An MCP **client** (Claude Code, Claude Desktop, Cursor, etc.) discovers and calls those tools on the model's behalf. The point: write the server once, every MCP-aware client can use it.

See also: [`mcp-servers/`](./mcp-servers/).

## npm / npx / homebrew

The three install paths used in this repo. **npm** is the Node package manager — used to install Claude Code (`npm install -g @anthropic-ai/claude-code`) and Screenpipe. **npx** runs an npm package once without globally installing it (useful for trying tools). **Homebrew** is the macOS package manager (`brew install ...`) — used for system-level dependencies like sqlite, ffmpeg, watchman.

## Obsidian

A free local-first markdown editor. Stores notes as plain `.md` files in a folder you control, supports bidirectional [`[[wikilinks]]`](#wikilink--), graph view, backlinks, and a large plugin ecosystem. Used in this repo as the *reading* interface for the wiki — Claude Code writes the files, Obsidian renders them.

## OCR

Optical Character Recognition. The process of extracting text from images. [Screenpipe](#screenpipe) uses macOS's built-in Vision framework for OCR on every screen capture, which is why screen captures end up as searchable text in the database rather than just images.

## Plugin (Claude Code plugin)

A bundled extension for [Claude Code](#claude-code) that can include [skills](#skill), [hooks](#hook), [MCP servers](#mcp-model-context-protocol), and slash commands as a single installable unit. Installed from a plugin marketplace via `/plugin install`. The repo's `plugins/` section will document the specific plugin set the author runs.

## Ripple update / freshness audit

A pattern in the [`unprocessed-ingest`](#headless--autonomous-skill) skill where, after writing new wiki content from a source, the skill greps the rest of the wiki for pages that mention the same topics and checks whether anything is now contradicted, stale, or missing important new info. If so, those pages get updated too. This keeps the wiki internally consistent without a human having to chase down every cross-reference by hand.

See also: [`auto-llm-wiki/05-ingest-skill.md`](./auto-llm-wiki/05-ingest-skill.md).

## Screenpipe

An open-source local-first screen and audio capture daemon, written in Rust. Runs in the background, captures every visible window via [OCR](#ocr), transcribes audio with a local model, redacts PII at the source, and stores everything in a local SQLite database. The data layer the auto-llm-wiki pipeline reads from. Project: [github.com/mediar-ai/screenpipe](https://github.com/mediar-ai/screenpipe).

See also: [`auto-llm-wiki/02-capture-screenpipe.md`](./auto-llm-wiki/02-capture-screenpipe.md).

## Skill (Claude Code skill)

A file (`SKILL.md` plus optional supporting scripts) that bundles a named, reusable workflow Claude Code can execute on demand. Skills are invoked by name (e.g., `/unprocessed-ingest`) or auto-loaded when their triggers match the current task. Skills are written in natural language with optional code — they're closer to "a small declarative program for an LLM" than to traditional plugins or extensions.

See also: [`skills/`](./skills/), [`auto-llm-wiki/05-ingest-skill.md`](./auto-llm-wiki/05-ingest-skill.md).

## Source-summary

A specific page type in the auto-llm-wiki: a one-per-source summary of what was ingested, including a `net-new vs overlap` breakdown against prior sources. Lives in `3 - change-summary/` inside the vault. Acts as the audit trail and as the cross-source dedup boundary — the raw file stays standalone in `2 - raw/`, while the source-summary records "this overlaps with [[Source - Y]]; net-new content: Z."

See also: [`auto-llm-wiki/04-vault-conventions.md`](./auto-llm-wiki/04-vault-conventions.md).

## TCC (macOS Transparency, Consent, and Control)

The macOS subsystem that controls which apps can access which protected resources — Documents, Desktop, Downloads, camera, microphone, screen recording, etc. Triggers the "X wants to access your Y" prompts. Crucially, TCC grants attach to *binaries*, not users — so a script that works in your terminal may silently fail when [launchd](#launchd) runs it, because the binary path differs.

See also: [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md#1-the-launchd-vs-tcc-trap-real-cause-of-two-days-of-debugging).

## Tool

In Claude Code, a primitive operation the agent can invoke — `Read`, `Write`, `Edit`, `Bash`, `Grep`, `Glob`, `WebFetch`, plus all `mcp__*` tools from connected [MCP servers](#mcp-model-context-protocol). The `--allowedTools` flag (and the `permissions` block in settings.json) controls which tools an agent run can use; this is the safety boundary for unattended automation. The cron pipeline runs Claude Code with only `Read,Write,Edit,Bash,Glob,Grep` — no network calls, no MCP, no git pushes possible.

## Vault (Obsidian vault)

An [Obsidian](#obsidian) vault is just a folder of `.md` files plus a hidden `.obsidian/` config directory. Open the folder in Obsidian, you have a knowledge base; close Obsidian, you still have a folder of `.md` files that any tool can read. Vaults are local; sync (iCloud, Syncthing, Git, Obsidian Sync) is optional and per-user.

## Wikilink / `[[...]]`

A reference to another page using its filename, syntax `[[Page Name]]`. Originated in MediaWiki / wiki engines; adopted by Obsidian. Resolves anywhere in the vault regardless of subfolder location, which is why this repo's wiki can have a flat structure with one `people/` subdirectory and not lose any cross-reference fidelity. When Claude Code writes wiki pages, it embeds `[[wikilinks]]` to every related entity it knows about.

## Worktree (git worktree)

A git feature that lets you check out multiple branches of the same repo into separate filesystem directories simultaneously. Pattern used in this repo: spawn N parallel agents, each in its own worktree on its own feature branch, each working on a different domain area (auth, navigation, payments). No file conflicts, full parallel throughput, one PR per agent.

See also: [`workflows/README.md`](./workflows/README.md#parallel-agents-on-git-worktrees).
