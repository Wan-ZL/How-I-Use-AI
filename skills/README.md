# Skills

**Status: stub. Coming soon.**

Custom Claude Code skills I wrote, plus the marketplace ones I rely on heavily.

## What this section will cover

### Custom skills

- **`unprocessed-ingest`** — already covered in [`auto-llm-wiki/`](../auto-llm-wiki/), since it's the heart of that system
- **Future custom skills as I build them** — narrowly-scoped, autonomous, single-purpose

### Marketplace / built-in skills I use regularly

- **`babysit-pr`** — monitor a PR for review-bot comments and CI failures, fix real issues, repeat until clean. The most autonomous use of Claude Code I've found that still produces clean human-reviewed-quality output.
- **`/loop`** — run any prompt or slash command on a recurring interval. Pairs with `babysit-pr` for unattended PR shepherding.
- **`/schedule`** — create cron-scheduled remote agents for recurring or one-time future tasks. The "remind me to clean up this feature flag in 2 weeks" pattern.
- **`/feature-dev`** — guided 7-phase feature development with explorer, architect, and reviewer sub-agents. For non-trivial features where I want structure imposed on me.
- **`/code-review`** and **`/coderabbit:review`** — two complementary PR review skills, run together for pre-merge quality checks.
- **`/simplify`** — autonomous Opus agent that refines recently modified code. Worth running after any session where I've added code that feels verbose or duplicative.
- **`/playground`** — generates self-contained interactive HTML files for prototyping. Faster than spinning up React for "I just want to see how this widget feels."

## Why it'll matter

Skills are the layer between prompts and tools. Writing a skill is like writing a small natural-language program — declarative, easy to revise, easy to share. The marketplace ecosystem covers most common workflows, but the few custom skills I've written have outsized impact because they encode my specific conventions (vault structure, naming patterns, privacy posture).

The pattern I keep returning to: **when I find myself writing the same prompt for the third time, that prompt should become a skill.** Cuts 90% of the friction the next time.

---

Contributing to this section: see [`../EXTENDING.md`](../EXTENDING.md) and the canonical template at [`../_template/README.md`](../_template/README.md).
