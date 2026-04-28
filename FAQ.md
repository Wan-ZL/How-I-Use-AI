# FAQ

Common questions about the workflows in this repo. Answers are short and honest — if the right answer is "no" or "it depends," that's what you'll read.

For terminology, see [`glossary.md`](./glossary.md). For the conceptual map, see [`getting-started.md`](./getting-started.md).

---

## Is this only for macOS?

Mostly, yes — for the auto-llm-wiki specifically. The pipeline depends on [Screenpipe](./glossary.md#screenpipe) (cross-platform but most polished on macOS), [cron](./glossary.md#cron) (Linux/macOS, not Windows), and macOS-specific permission grants ([Full Disk Access](./glossary.md#full-disk-access), screen recording consent). On Linux you could run a similar setup but you'd swap Screenpipe for something else or build your own capture layer. On Windows you'd be rebuilding most of the plumbing from scratch.

The non-pipeline sections — [Claude Code](./glossary.md#claude-code) configuration, [MCP](./glossary.md#mcp-model-context-protocol) server picks, [skills](./glossary.md#skill), workflow patterns like parallel-agents-on-[worktrees](./glossary.md#worktree-git-worktree) — are platform-agnostic and work identically on Windows and Linux.

---

## Will Anthropic see my screen captures?

Indirectly, when an ingest tick runs — yes. Here's the precise picture:

[Screenpipe](./glossary.md#screenpipe) captures and stores everything locally; nothing leaves your Mac at the capture stage. When [Claude Code](./glossary.md#claude-code) runs the ingest skill in [headless mode](./glossary.md#headless-mode), it reads files from `1 - unprocessed/` and sends those file contents to Anthropic's API as part of the conversation. So Anthropic's model sees the raw [OCR](./glossary.md#ocr) text and audio transcriptions for the half-hour window being ingested, processes them, and returns the structured wiki updates. The screen captures themselves (`.jpg` frames) are pruned and never uploaded — just the extracted text.

Anthropic's published API policy is that API traffic is not used to train models by default, and is retained for ~30 days for trust-and-safety review only. Whether that's good enough for your data is your call. If it's not, the [Claude Max plan](https://www.anthropic.com/pricing) doesn't change this — it's a question of API terms, not subscription tier.

---

## How much does it cost to run?

Depends on plan. The auto-llm-wiki ingest typically runs in 30-90 seconds per tick (for normal screenpipe dumps) and 5-15 minutes for large bulk ingests like a Claude account export. On a [Claude Max](https://www.anthropic.com/pricing) subscription the per-tick cost is bundled into the flat fee and effectively negligible for this workload. On pay-as-you-go API pricing, a typical day of continuous ingest is small dollars, not tens of dollars — but estimate for your own data volume.

[Screenpipe](./glossary.md#screenpipe), [Obsidian](./glossary.md#obsidian) (for personal use), [cron](./glossary.md#cron), and the rest of the pipeline are free. The only paid component is the Claude Code invocation.

---

## What happens if I close my laptop overnight?

Nothing breaks. [cron](./glossary.md#cron) ticks that fire while the machine is asleep are just skipped — there's no backlog and no catch-up logic, by design. The next tick after wake will export whatever new content [Screenpipe](./glossary.md#screenpipe) has captured since the last successful export, ingest it, and move on. If Screenpipe wasn't capturing while the laptop was closed (which is the default — it stops when the lid closes), then there's no new data and nothing to do.

---

## Can I run this without Obsidian?

Yes. The pipeline writes plain markdown files into a folder structure; [Obsidian](./glossary.md#obsidian) is just the *reading* interface. You could open the same folder in VS Code, Vim, Emacs, Logseq, or any markdown viewer. You'd lose [Obsidian](./glossary.md#obsidian)'s graph view, backlinks panel, and `[[wikilinks]]` rendering — `[[Page Name]]` would show up as literal text — but the data is yours and portable.

That said: if you don't have a strong reason to avoid Obsidian, just use it. The combination of free for personal use, local-first, and zero lock-in (it's just markdown files) is hard to beat for this workflow.

---

## Why not just use Notion AI / similar?

Three reasons:

1. **Notion AI doesn't run unattended.** It's a chat-and-summarize feature inside Notion's UI. There's no headless cron-driven path where it ingests a folder of files every 30 minutes without human input.
2. **Your data lives in Notion's cloud.** Personal notes — including the screen captures and audio transcriptions this pipeline ingests — are intentionally kept local in this design. Sending them to a SaaS knowledge base wasn't on the table.
3. **You can't substitute the model.** With Claude Code you choose the model, the [tool allowlist](./glossary.md#tool), the [skill](./glossary.md#skill), and the surrounding scripts. With Notion AI you take what you're given.

Notion AI is a great product for a different problem. It's not the right shape for this one.

---

## What if I don't trust an AI to autonomously update my notes?

Reasonable concern, and there are mitigations baked into the system. (1) Every ingest writes a [source-summary](./glossary.md#source-summary) audit trail — you can reconstruct exactly what changed and why for any tick. (2) The whole vault is a git repo if you want it to be; commits per ingest let you revert anything. (3) The wiki preserves `%% comments %%` you write in pages — Claude has explicit rules to leave your annotations alone or paraphrase them when surrounding content changes. (4) The [tool allowlist](./glossary.md#tool) restricts what Claude can do — no network calls, no `git push`, no `rm -rf`.

If you still don't trust it after the safeguards, the right answer is: don't run the autonomous mode. Use just the manual `/unprocessed-ingest` path inside Obsidian (see [`auto-llm-wiki/06-claudian-manual-path.md`](./auto-llm-wiki/06-claudian-manual-path.md)) — same skill, same outcome, but you trigger it explicitly when you want to and review the diff before saving.

---

## Can I undo a bad ingest?

Yes, with one caveat. If you have your vault in git (recommended), each ingest can be committed automatically and you `git reset --hard HEAD~1` to revert. The caveat: the ingest *deletes* the source file from `1 - unprocessed/` after processing, so reverting the wiki changes won't restore the inbox file. To get the inbox file back, restore it from git too, or — for [Screenpipe](./glossary.md#screenpipe) dumps — re-export from the SQLite database (which retains 1 day of data).

If you're not using git, the [source-summary](./glossary.md#source-summary) page tells you exactly which wiki pages were touched, so manual undo is at least possible. Using git is strongly recommended.

---

## Does this work on Windows? Linux?

Linux: most of it works, with substitutions. [cron](./glossary.md#cron) is native. [Screenpipe](./glossary.md#screenpipe) has Linux builds but I haven't tested them in this pipeline. The [TCC](./glossary.md#tcc-macos-transparency-consent-and-control) issues from [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md) don't apply to you — you're free to use systemd timers, inotify watchers, or anything else.

Windows: harder. No native cron (Task Scheduler is the analog but more cumbersome). [Screenpipe](./glossary.md#screenpipe) has Windows support but is less mature there. WSL2 is the practical path if you want to run something close to the macOS pipeline — but at that point you're effectively running Linux.

The non-pipeline parts of the repo (Claude Code, MCP servers, skills, workflow patterns) work identically on Windows and Linux.

---

## How do I handle private/sensitive screen content I don't want captured?

Three layers, increasing strength:

1. **Pause [Screenpipe](./glossary.md#screenpipe) when you're about to do something sensitive.** It has a tray icon with a pause toggle. Resumes capture when you un-pause.
2. **The [identifier vs authenticator rule](./glossary.md#identifier-vs-authenticator-the-privacy-rule).** Even if a password manager opens on screen, the ingest skill explicitly redacts authenticators. See [`auto-llm-wiki/07-privacy-posture.md`](./auto-llm-wiki/07-privacy-posture.md). This is the second line, not the first.
3. **For browser-based sensitive flows** (banking, medical portals, etc.), use a separate browser profile or incognito window — Screenpipe captures everything visible, but your daily browser flow stops there.

If "I don't want any of this captured" is the answer for your use case, this whole pipeline isn't for you and that's fine — the workflows in `workflows/` and the Claude Code setup in `claude-code-setup/` are still useful without the auto-ingest layer.

---

## What if the cron pipeline fails silently?

It shouldn't, but if it does, here's where to look. The cron command chains export, cleanup, and process with `&&`, so a failure at any step stops the rest. Each shell script writes to its own log under `~/.local/var/log/` — check the most recent log for the failing step. The Claude Code invocation also writes to its own session log; the `--allowedTools` restriction means failures there are bounded and visible.

If you want active alerting (email, push, etc.) on failure, that's not built in. The pattern I'd add: a wrapper script that captures non-zero exit status from the chain and pipes it to a `mcp__google-workspace__send_message` call or a [Pushover](https://pushover.net) curl. Open issue if you want this; it's not in the repo yet.

---

## How do I add my own skill / change the ingest behavior?

The ingest skill is a single file: `.claude/skills/unprocessed-ingest/SKILL.md` inside your vault. It's natural-language instructions plus a file-type dispatch table — no compiled code. Edit it. Save it. The next cron tick uses the new version. No reload, no rebuild.

To add a *new* skill (separate from ingest), drop a new directory under `.claude/skills/your-skill-name/SKILL.md` and reference it via `/your-skill-name` in any Claude Code session. See the `skills/` section of this repo (still a stub at time of writing) for the conventions I follow.

---

## Is the bilingual SKILL.md a problem if I don't read Chinese?

The skill source files in this repo are sometimes bilingual (English + Chinese) because the author thinks in both. If you're cloning the repo and you don't read Chinese, you have two options: (1) ignore the Chinese parts — every section has its English-language counterpart, and the dispatch logic / instructions Claude actually executes are intelligible in either language alone; (2) ask Claude Code to translate the file in place: `claude -p "translate the Chinese parts of this SKILL.md to English, preserve all logic"`. That's a 30-second one-time fix.

The English half alone is sufficient — nothing critical lives only in the Chinese half.

---

## Can I ask Claude Code to install this for me?

Yes. There's an `INSTALL.md` (being written by another teammate) that contains a structured prompt you copy-paste into Claude Code. It walks Claude through cloning the repo, installing prerequisites, copying scripts to the right paths, registering the cron entry, requesting the right permission grants, and verifying the first tick succeeds. The whole installation becomes "open Claude Code, paste this prompt, answer yes/no a few times."

This is the recommended path if you want to actually run the system rather than just read the docs. If `INSTALL.md` doesn't exist yet at the time you're reading this, it's coming — until then, [`auto-llm-wiki/README.md`](./auto-llm-wiki/README.md) has the manual install steps.

---

## Anything else I should know before diving in?

Two things:

- **Read [`auto-llm-wiki/09-lessons-learned.md`](./auto-llm-wiki/09-lessons-learned.md) before you build.** Specifically the [launchd vs TCC](./auto-llm-wiki/09-lessons-learned.md) story. If you're going to build any macOS automation that touches `~/Documents/`, `~/Desktop/`, or `~/Downloads/`, that single section will save you a multi-day debugging trap. It's the most useful page in the entire repo for anyone *building* something similar.
- **Don't expect this to work the same in 6 months.** Claude Code, Screenpipe, and MCP are all moving targets. The core patterns (file-system contracts, [headless](./glossary.md#headless-mode) ingestion, [tool allowlists](./glossary.md#tool), [identifier vs authenticator](./glossary.md#identifier-vs-authenticator-the-privacy-rule)) are stable. The specific commands, flags, and APIs will drift. The repo aims to keep up but if something doesn't run cleanly, check the dates on the relevant doc and the upstream tool's current docs.
