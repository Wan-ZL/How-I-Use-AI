# Plugins

**Status: stub. Coming soon.**

The Claude Code plugin set I run, organized by what they actually earn their place doing.

## What this section will cover

The current lineup, with one-line "what it does for me":

| Plugin | What it does |
|---|---|
| `feature-dev` | Structured 7-phase feature dev workflow — when I want process imposed |
| `code-review` | Multi-agent PR review with confidence scoring — pre-merge quality gate |
| `coderabbit` | CodeRabbit AI review — second opinion via AST + 40 static analyzers |
| `code-simplifier` | Autonomous refinement pass on recently-changed code |
| `claude-md-management` | Audit / improve / generate CLAUDE.md files for any repo |
| `claude-code-setup` | Analyze a new codebase and recommend tailored automations |
| `frontend-design` | Production-grade frontend with distinctive (non-AI-default) aesthetics |
| `playwright` | Browser automation — debug auth flows, exercise UIs |
| `playground` | Generate self-contained interactive HTML explorers |
| `pyright-lsp` / `typescript-lsp` | Language-server-backed static analysis for the two languages I write most |
| `security-guidance` | Security best practices and vulnerability checks |

## Why it'll matter

Each plugin is a focused capability. Loading too many bloats my model context with unused tool definitions; loading too few means I reinvent workflows. The lineup above is the converged set after a few iterations of trying more and trying fewer.

The decision criterion: a plugin earns its slot if I invoke it at least once a week in the course of normal work. Anything used less than that gets uninstalled to keep the surface clean.

---

Contributing to this section: see [`../EXTENDING.md`](../EXTENDING.md) and the canonical template at [`../_template/README.md`](../_template/README.md).
