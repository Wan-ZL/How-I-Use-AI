# MCP Servers

**Status: stub. Coming soon.**

Which MCP servers I run, organized by category, with the routing rules that decide which one handles a given task.

## What this section will cover

The current lineup:

### Workspace

- **`google-workspace`** — Gmail, Calendar, Drive, Docs, Sheets, Tasks, Forms, Chat, Slides, Contacts. The single most-used MCP in my setup. Calendar event creation for reminders is the killer use case — survives Claude Code being closed, pushes to phone, real-time.

### Maps & geo

- **`mapbox`** — default for routing, geocoding, distance, isochrones. Paid `sk` token, fewer quota worries.
- **`google-maps`** — fallback for when Place reviews / Street View / Google-specific POI details matter.

### Web

- **`firecrawl`** — general web scraping, structured extraction, autonomous research agent
- **`deepwiki`** — GitHub repo Q&A without cloning. Quickly understand third-party code.
- Built-in `WebFetch` / `WebSearch` for one-off page reads

### Browser

- **`playwright`** — headless browser automation, visible debugging, network inspection
- **`claude-in-chrome`** — interactive Chrome control for things I'm watching live

### Workflow

- **`n8n`** — only loaded when I'm actively working on n8n workflows

### Account routing rule

There's a per-task rule for which Google account to use:

- **Personal Gmail** → personal life topics (finances, lease, apartment search, health, family)
- **Work email** → work-specific projects only

The default is personal unless the use case is unambiguously work. The decision is made by topic, not by asking — Claude Code reads the routing rule from the project `CLAUDE.md` on every invocation.

## Why it'll matter

MCP servers extend Claude Code's reach into the real services I use. Each one is a contract: "if you give me a Calendar event, I'll create it; if you give me a place query, I'll geocode it." The right set of MCPs collapses what would otherwise be 5 tab-switches and 3 copy-pastes into a single sentence.

The slot economics matter — every loaded MCP server adds tool definitions to the context budget. The lineup above is the converged set after pruning ones that sounded useful but never got reached for.

---

Contributing to this section: see [`../EXTENDING.md`](../EXTENDING.md) and the canonical template at [`../_template/README.md`](../_template/README.md).
