# How I Use AI

A living collection of how I integrate AI — primarily Claude — into my daily work as a single person trying to operate at team-scale productivity. Less "prompts I copy-paste" and more "systems I built that run themselves."

The point of this repo: **share what actually works in production**. Each section here is a real workflow I depend on, not a thought experiment.

---

## What's here

### [`auto-llm-wiki/`](./auto-llm-wiki/) — A self-writing personal knowledge base
A pipeline that watches my screen, transcribes audio, ingests files, and continuously builds a structured wiki of my work — without me curating anything by hand. Built on Screenpipe, Obsidian, cron, and Claude Code in headless mode.
- 30-minute auto-ingest cycle, plus a manual "right now" path inside Obsidian
- File-type-aware: handles screenpipe dumps, conversation exports, PDFs, images, notes, emails, subtitles
- Privacy designed in: a strict identifier-vs-authenticator rule keeps secrets out of plaintext
- Includes the actual scripts, the launchd/cron wiring, and the Claude Code skill that does the ingest

### Coming next

- [`claude-code-setup/`](./claude-code-setup/) — How I configure Claude Code (settings, hooks, permissions, statusline)
- [`skills/`](./skills/) — Custom skills I wrote and the marketplace ones I rely on
- [`plugins/`](./plugins/) — The Claude Code plugin set I run, and why
- [`mcp-servers/`](./mcp-servers/) — Which MCP servers earn their slot, organized by purpose (workspace / maps / web / browser)
- [`workflows/`](./workflows/) — Patterns: parallel agents on git worktrees, the babysit-PR loop, voice-first coding, etc.

Each section is an independent unit. Read whichever maps to a problem you're trying to solve.

---

## Install it for yourself

This repo is **AI-installable**. Clone it, open Claude Code (or Codex) in the directory, and ask the agent to install it. It will read [`INSTALL.md`](./INSTALL.md), discover what's already on your machine, ask which sections you want, and walk through the setup with the right customizations for your environment. Skip the parts you don't need; ask the agent to adapt the parts you do.

Prefer to install by hand? Every section has its own scripts and a step-by-step README. Start with [`prerequisites.md`](./prerequisites.md) for what you'll need, then [`auto-llm-wiki/scripts/README.md`](./auto-llm-wiki/scripts/README.md) for the only currently-built section.

---

## Why publish this

Two reasons:

1. **The 2026 productivity gap is real.** A single person with the right AI scaffolding can do work that previously required a small team. The hard part isn't the model — it's the wiring. I want to share the wiring.
2. **Almost nothing in this space is documented end-to-end.** Tutorials show one tool. Twitter threads show snippets. Almost no one publishes the full system: the scripts, the permissions, the failure modes, the things that got tried and abandoned. I'm publishing all of it.

If any of this saves you a weekend of debugging, it was worth writing up.

---

## Reading order

If you only have ten minutes:

1. [`auto-llm-wiki/README.md`](./auto-llm-wiki/README.md) — the elevator pitch with a diagram
2. [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md) — the dead ends, especially the macOS TCC one. This is the part most posts skip.

If you're already fluent in Claude Code and want the non-obvious bits:

1. [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md) — the macOS TCC trap. If you write any automation that reads from `~/Documents`, `~/Desktop`, or `~/Downloads` and reach for `launchd`, read this first. It will save you a weekend.
2. [`auto-llm-wiki/05-ingest-skill.md`](./auto-llm-wiki/05-ingest-skill.md) — the "detective notebook" pattern for cleaning screen-OCR streams. Turns 100 KB of near-duplicate frames into a 10 KB scene-by-scene narrative without losing dialogue.
3. [`auto-llm-wiki/07-privacy-posture.md`](./auto-llm-wiki/07-privacy-posture.md) — the identifier-vs-authenticator rule. A specific, mechanical framework for deciding what an AI assistant should and shouldn't be allowed to know.
4. [`auto-llm-wiki/scripts/unprocessed-ingest.SKILL.md`](./auto-llm-wiki/scripts/unprocessed-ingest.SKILL.md) — the actual skill. ~500 lines of declarative natural-language program that runs fully autonomously every 30 minutes.

If you want to actually run this:

1. [`auto-llm-wiki/01-architecture.md`](./auto-llm-wiki/01-architecture.md) → understand the components
2. [`auto-llm-wiki/scripts/`](./auto-llm-wiki/scripts/) → grab the scripts, sanitized for general use
3. [`auto-llm-wiki/05-ingest-skill.md`](./auto-llm-wiki/05-ingest-skill.md) → the heart of the system

---

## Reference docs

Top-level supporting docs, sorted by who they're for:

| File | For | Purpose |
|---|---|---|
| [`getting-started.md`](./getting-started.md) | Newcomers to agentic AI | Conceptual orientation; the dual newcomer/power-user reading paths |
| [`glossary.md`](./glossary.md) | Anyone | One-line definitions for every term used here (Claude Code, MCP, skill, hook, TCC, etc.) |
| [`FAQ.md`](./FAQ.md) | Anyone | Honest answers to the common questions, including the limits |
| [`prerequisites.md`](./prerequisites.md) | Anyone planning to install | OS, tools, monthly cost, permissions, privacy posture acknowledgment |
| [`INSTALL.md`](./INSTALL.md) | An AI agent installing this | AI-readable runbook with discovery questions, branches, verification, error patterns |
| [`EXTENDING.md`](./EXTENDING.md) | Future me / contributors | How new sections should be shaped; pairs with [`_template/`](./_template/) |

---

## License

MIT. Use anything here however you want. Attribution appreciated but not required.

## Status

Active. New sections land as I formalize workflows that have proven themselves over weeks of use. If a section's still a stub, that workflow is either too new to share or too personal to generalize cleanly — both will improve over time.

---

## About the author

I'm Zelin Wan, an AI/ML engineer. I build systems for myself first, then publish the ones that survive a few weeks of daily use. Most of what's here started as a problem I had — the wiki captures my own working memory, the skill runs on my own laptop, the scripts handle my own files. If a workflow only earns its place once it's proven useful for one person, the bar to publish it is whether it might be useful for one more.

GitHub: [https://github.com/<username>](https://github.com/<username>)
