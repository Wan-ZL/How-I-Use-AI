# Getting Started

A 5-minute orientation to this repo. If you already know what [Claude Code](./glossary.md#claude-code), [MCP servers](./glossary.md#mcp-model-context-protocol), and [skills](./glossary.md#skill) are, you can skip ahead to [Reading order for power users](#reading-order-for-power-users) at the bottom and stop reading this file.

If those terms are new — keep going. The repo assumes a fair amount of context, and this page is the bridge.

---

## Who this repo is for

Two audiences, equally welcome:

**Newcomers.** People who've heard "AI agents are changing how solo developers work" and want to see what that actually looks like in production. You may have used [ChatGPT](https://chat.openai.com) or [Claude.ai](./glossary.md#claudeai) in a browser tab, but you've never wired an AI into your filesystem, your calendar, or your screen recordings. This is a worked example of doing exactly that, with all the seams visible.

**Power users.** People already running [Claude Code](./glossary.md#claude-code), [Cursor](https://cursor.sh), or similar agentic tooling, who want concrete patterns: how to structure a knowledge base for an agent to maintain, how to wire [cron](./glossary.md#cron) to a [headless](./glossary.md#headless-mode) CLI without tripping macOS sandboxing, what an [MCP server](./glossary.md#mcp-model-context-protocol) loadout actually looks like in daily use, how to fan out parallel agents on git [worktrees](./glossary.md#worktree-git-worktree). Skip the conceptual sections; jump straight to the architecture and lessons-learned files.

The repo is structured so both audiences can use it. This file exists so the first audience doesn't bounce off the jargon in the second audience's section.

---

## If you've never used Claude Code

[Claude Code](./glossary.md#claude-code) is a command-line program from [Anthropic](./glossary.md#anthropic) (the same company that makes the Claude chat assistant). You install it once with a single npm command, and from then on, typing `claude` in any terminal starts a conversation with Claude that has access to your filesystem, your shell, and any external services you've connected.

That's the headline difference: **the regular Claude assistant can only read what you paste into it**. Claude Code can read every file in your project on its own, run shell commands, run tests, edit code, commit to git, and call out to remote services. It's the same underlying model, but with hands.

People often confuse three different products from Anthropic — they share branding but do different things:

- **[Claude.ai](./glossary.md#claudeai)** is the chat website at `claude.ai`. You type, Claude responds. No filesystem access, no tools beyond what Anthropic builds into the site (web search, attachments, artifacts). This is what most people mean when they say "Claude."
- **[Claude Desktop](./glossary.md#claude-desktop)** is a standalone macOS / Windows app — basically Claude.ai in a window, plus the ability to run local [MCP](./glossary.md#mcp-model-context-protocol) servers. Useful but rarely the right choice for engineering work because it lacks first-class shell access.
- **[Claude Code](./glossary.md#claude-code)** is the CLI agent. This is what the entire repo is built on. When this repo says "Claude," assume Claude Code unless context says otherwise.

If you want to follow along with the workflows here, install Claude Code: `npm install -g @anthropic-ai/claude-code`, then `claude login`. The [Anthropic docs](https://docs.claude.com/en/docs/claude-code/quickstart) cover the rest.

---

## If you've used ChatGPT but not agentic AI

The mental model shift is bigger than it sounds.

A **chat AI** like ChatGPT or Claude.ai operates one turn at a time. You ask, it answers. If you want it to work on a 10-step task, you have to drive each step manually, copying outputs into the next prompt yourself. The AI cannot read files, cannot run code (except inside a sandboxed Python interpreter), cannot remember what happened across conversations unless you wire it up.

An **[agent](./glossary.md#agent--agentic-ai)** like Claude Code is given a goal and a set of [tools](./glossary.md#tool), and it loops on its own. It reads files. It runs shell commands. It checks its own work. If a test fails, it edits the code and re-runs the test. If a search returns nothing, it tries a different search. If it needs to know the time, it runs `date`. The "loop" part matters — an agent's run isn't one prompt-response, it's potentially hundreds, and you don't see most of them. You see the result.

Three concrete capability differences worth internalizing:

1. **An agent can read your whole repo without you uploading it.** Point Claude Code at a directory and it can grep, glob, and read any file under it. No copy-paste.
2. **An agent can run things and react to the output.** Tests, builds, linters, database queries, anything you can do at the shell. The output feeds back into the agent's reasoning.
3. **An agent has a [tool allowlist](./glossary.md#tool).** You decide what it's allowed to do. "Read and grep but don't write" is a config flag. "Read, write, and run npm but never run rm" is also a config flag. This is how you sleep at night while leaving an agent unattended.

The auto-llm-wiki system documented here is an agent that runs **without a human in the loop** every 30 minutes, in [headless mode](./glossary.md#headless-mode), with a restricted toolset, on files dropped into a folder. That's a long way from "ChatGPT but for code."

---

## What this repo demonstrates, in plain language

The flagship section is [`auto-llm-wiki/`](./auto-llm-wiki/) — a self-writing personal knowledge base.

Here's the plain-English version of what that means:

I record my screen all day with a tool called [Screenpipe](./glossary.md#screenpipe). It runs locally, captures what's on screen as text via [OCR](./glossary.md#ocr) (so it can read screenshots), transcribes any audio it hears, and stores everything in a local database. None of this leaves my Mac unless I send it somewhere.

Every 30 minutes, a [cron](./glossary.md#cron) job kicks off a small script. The script asks Screenpipe "what new content do you have since I last asked?" and writes that content to a folder called `1 - unprocessed/` inside my [Obsidian](./glossary.md#obsidian) [vault](./glossary.md#vault-obsidian-vault). Then the script runs Claude Code in [headless mode](./glossary.md#headless-mode), pointed at that folder, with one instruction: "process whatever's in here."

Claude Code reads every file in `1 - unprocessed/`, figures out what it is (a screen capture? a PDF I downloaded? a chat export I dropped in there manually?), summarizes it, decides which existing wiki pages it relates to, updates those pages (or creates new ones), and writes a per-source audit trail. Then it deletes the source from the inbox so it doesn't get re-processed next tick.

After a few weeks of this running, my Obsidian vault has a few hundred interconnected pages — projects I'm working on, people I've talked to, decisions I've made, things I've learned, all cross-linked with [`[[wikilinks]]`](./glossary.md#wikilink--) — and I never wrote any of it by hand. Claude wrote and maintains all of it. I just open Obsidian when I want to read.

The other sections of the repo (most still stubs at the time of writing) cover the rest of my AI setup: which MCP servers I rely on, which Claude Code skills and plugins I run, the parallel-agent patterns I use when implementing many features at once, and the configuration choices that make all of it stable.

---

## Reading order for newbies

In this order:

1. **[`glossary.md`](./glossary.md)** — Skim it. You don't have to memorize anything; you just want to know which terms exist so you recognize them later.
2. **[`FAQ.md`](./FAQ.md)** — The questions you're probably already wondering ("Will Anthropic see my screen captures?" "Does this work on Windows?" "How much does it cost?"). Answers are short and honest.
3. **[`auto-llm-wiki/README.md`](./auto-llm-wiki/README.md)** — The elevator pitch with a diagram. Now that the terminology is unblocked, this should read smoothly.
4. **[`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md)** — Specifically the macOS [TCC](./glossary.md#tcc-macos-transparency-consent-and-control) story. This is the part of the repo I'd most want to have read before building something similar. It captures the kind of debugging trap you can only learn about by either hitting it yourself or reading someone else's writeup.

That's about 30 minutes of reading and you'll have the full conceptual map. Beyond that, dip into individual sections as their topics become relevant to you.

---

## Reading order for power users

You don't need the introduction. In this order:

1. **[`auto-llm-wiki/01-architecture.md`](./auto-llm-wiki/01-architecture.md)** — Five-layer breakdown, every component named, choice rationale for each.
2. **[`auto-llm-wiki/05-ingest-skill.md`](./auto-llm-wiki/05-ingest-skill.md)** — The [skill](./glossary.md#skill) that does the actual work. File-type dispatch table, the "detective notebook" approach to OCR cleaning, ripple-update audit logic.
3. **[`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md)** — The dead ends. Specifically: launchd-vs-TCC, the keychain hypothesis I had to retract, the npm bin-symlink bug. Read this even if you're not on macOS — the reasoning patterns generalize.
4. **[`auto-llm-wiki/scripts/`](./auto-llm-wiki/scripts/)** — The actual files I run, sanitized for general use.
5. **[`workflows/README.md`](./workflows/README.md)** — Patterns: parallel agents on [worktrees](./glossary.md#worktree-git-worktree), the babysit-PR loop, voice-first coding.

If you want to install the system rather than just read it, that's covered in [`INSTALL.md`](./INSTALL.md) (which a teammate is wiring up — it's an AI-driven installer; you can literally ask Claude Code to set this up for you). See the FAQ entry "[Can I ask Claude Code to install this for me?](./FAQ.md)" for current status.

---

## A note on the writing style

The repo aims for direct and concrete over polished and marketing-flavored. Where a workflow has limits, those limits are stated. Where an approach didn't work, the failure mode is documented (the [lessons-learned](./auto-llm-wiki/09-lessons-learned.md) file is the cleanest example). If something is opinion rather than fact, it's labeled as opinion.

If you want to skip ahead to a specific topic, the top-level [`README.md`](./README.md) has the full section list with a one-line summary of each.
