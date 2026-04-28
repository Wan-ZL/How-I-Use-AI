# Workflows

**Status: stub. Coming soon.**

The patterns I keep reaching for. Less "AI tool" and more "AI as a coworker who can fan out into parallel work units."

## What this section will cover

Patterns I use weekly:

### Parallel agents on git worktrees

For multi-issue implementation across a single repo: spawn N specialized engineer agents, each in its own git worktree on its own feature branch. Group issues by domain (auth, navigation, payments, etc.). Each agent handles 2–8 related issues and opens one PR per issue.

```
../.worktree/<repo-name>/wt-auth      ← agent 1, branch: feature/auth-fixes
../.worktree/<repo-name>/wt-nav       ← agent 2, branch: feature/nav-fixes
../.worktree/<repo-name>/wt-payments  ← agent 3, branch: feature/payment-fixes
...
```

This is how a single person ships a sprint's worth of small-to-medium fixes in an afternoon. Constraints: rate limits cap CodeRabbit reviewers at ~2 in parallel; design tokens / i18n contexts must be passed to every agent so output stays visually coherent.

### The babysit-PR loop

Once a PR is open, an autonomous loop watches it: every 8 minutes, fetch review-bot comments + check CI status, triage, fix real issues (ignore false positives with reasoning), commit, push, repeat until clean. Caps at 10 rounds. This converts "open PR → answer comments for two days" into "open PR → walk away → come back to a clean PR."

### Voice-first coding

Voice input + streaming output, inspired by Andrej Karpathy's published workflow. The throughput multiplier when you're doing exploratory coding (shorter feedback loops, fewer typos, easier to interrupt mid-thought). Less useful for precise edits; very useful for "describe the system you want."

### Reminder via Calendar event (not local notification)

For "remind me at X" or "remind me when Y happens": create a Google Calendar event via MCP rather than a local notification. Survives Claude Code being closed, pushes to phone, integrates with the rest of the calendar. Pair with a scheduled remote agent for double-coverage on critical reminders.

### TodoWrite for multi-step in-session tracking

The `TodoWrite` tool is underrated. For any task that has 3+ distinct steps, creating a todo list at the start makes the work observable to the user and gives me an explicit "what's next" pointer. Especially valuable in long sessions.

## Why it'll matter

Tools matter; conventions matter more. The same MCP servers and the same plugins produce vastly different output depending on the patterns you build around them. This section is where the patterns get documented as patterns — not as one-off tips, but as reusable shapes that fit on top of any underlying tooling.

The pattern I keep returning to: **when work feels slow, the bottleneck is usually serialization, not raw speed.** Most workflows here are about identifying parallelizable units and assigning them to independent agents.

---

Contributing to this section: see [`../EXTENDING.md`](../EXTENDING.md) and the canonical template at [`../_template/README.md`](../_template/README.md).
