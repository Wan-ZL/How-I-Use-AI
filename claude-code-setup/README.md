# Claude Code Setup

**Status: stub. Coming soon.**

How I configure Claude Code for daily use — settings, hooks, permissions, statusline, and the global `CLAUDE.md` that follows me into every project.

## What this section will cover

- **Global `~/.claude/CLAUDE.md`** — the persistent rules that apply across every project (language preferences, code-style defaults, file-output destinations, git workflow, the Plugin Usage Guide that prompts me to suggest the right tool at the right moment)
- **`settings.json` patterns** — permission allowlists scoped to vault/project/user, env vars, hook configurations
- **Hooks** — the harness-level automations that fire on UserPromptSubmit, SessionStart, etc.
- **Statusline customization** — the script that shows current model, plan, token usage in the prompt
- **Permission strategy** — which tools I allow at which scope, why I allow them, and how I structure projects to minimize permission prompts (via the `/fewer-permission-prompts` skill)
- **Plan mode and EnterPlanMode triggers** — when to spend a turn planning vs. acting

## Why it'll matter

Out of the box, Claude Code is a generic CLI. After ~6 weeks of daily use, mine has accumulated enough convention to feel like *my* tool — it knows my git habits, my downloads convention, my preferred plugins, when to suggest which workflow. Most of that lives in two files (`~/.claude/CLAUDE.md` and `~/.claude/settings.json`); the rest is hooks and a single statusline script.

Worth documenting because the defaults aren't quite right for serious daily use, and the right tweaks aren't obvious until you've hit the wall a few times.

---

Contributing to this section: see [`../EXTENDING.md`](../EXTENDING.md) and the canonical template at [`../_template/README.md`](../_template/README.md).
