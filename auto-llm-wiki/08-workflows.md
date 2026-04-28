# Workflows

Three operating modes. They're orthogonal — they don't share state or sequence — but together they cover almost everything you'd ever do with the wiki.

| Workflow | Trigger | What it does |
|---|---|---|
| **Ingest** | New source lands in `1 - unprocessed/` | Process the source into raw + wiki + change-summary |
| **Query** | I ask a question | Answer it, grounded in the wiki, with `[[wikilinks]]` to sources |
| **Lint** | I ask for a health check | Find orphan pages, stale info, missing cross-references, gaps |

---

## Ingest workflow

The full mechanics are in [`05-ingest-skill.md`](./05-ingest-skill.md). At the workflow level:

1. **A source enters the inbox** — pasted text, exported file, screenpipe dump, manual drop
2. **The skill is triggered** — by cron, or by typing `/unprocessed-ingest` in Claudian
3. **Process**:
   - If pasted text: save to `2 - raw/YYYY-MM-DD-slug.md` first, then continue
   - Read the source
   - Write `2 - raw/...` (immutable copy + originals for lossy types)
   - Write `3 - change-summary/Source - X.md` (audit + cross-source dedup notes)
   - Update or create wiki pages in `4 - wiki/` (and `4 - wiki/people/` for persons)
   - **Ripple check**: grep for non-source-summary wiki pages mentioning the same topics. Update if contradicted or materially missing context.
   - Add `[[wikilinks]]` between all related pages
   - Update `4 - wiki/index.md` if new pages were created
   - Append one line to `4 - wiki/log.md` (≤ 200 chars; detail lives in the source-summary)

**Default: always ingest.** When new information arrives, ingest by default. Only skip if explicitly told not to. No confirmation requests.

---

## Query workflow

Asking the wiki a question is the most common interaction by volume, and it's the one that's easiest to do badly. The discipline:

### Always check the wiki first

Before answering *any* question, even ones that seem generic, run at least one Grep or Read against `4 - wiki/`. If nothing else, scan `4 - wiki/index.md` for potentially relevant pages.

The reason: my context — what projects I'm working on, what tools I use, what decisions I've already made — often changes what the right answer is. A generic "how do I deploy a Node app" answer is almost always wrong for me, because I have specific deploy targets and specific patterns recorded. Without checking the wiki, the model defaults to generic best-practice answers that don't fit my actual situation.

The narrow exception: if within the last few messages I already read the directly relevant pages *and* my answer introduces no new claims beyond what was read, I can skip the re-search. When in doubt, search.

### Walk the retrieval chain

If the wiki doesn't have the answer, escalate:

1. **Wiki** (`4 - wiki/`) → Grep / Read
2. **Raw** (`2 - raw/`) → Grep / Read (sometimes the answer is in a raw file that hasn't been promoted to a wiki page yet)
3. **Web** → WebSearch / WebFetch
4. **All exhausted** → tell me clearly that the answer isn't in the system, and suggest where to look

Skipping straight to web search when the wiki has the answer is wasteful. Skipping to "I don't know" without checking the wiki is worse.

### Synthesize with `[[references]]`

Every claim in an answer should be grounded in either a wiki page (cite as `[[Page Name]]`) or a fresh source (cite the URL). This makes every answer auditable and makes the answer itself useful as a future wiki page.

If the answer is *reusable* — multiple steps, useful synthesis across pages — offer to save it as a new wiki page (`type: synthesis`). The wiki grows by capturing answers I'm likely to need again.

### Anti-pattern: don't ask me for things I already wrote down

Before asking me to repeat a fact about myself — zip code, address, phone, current rental, employer, bank, side project name, immigration status, family member, schedule, etc. — Grep the wiki first.

The wiki is the source of truth for my life context. Asking me to repeat what I already wrote down is a process failure. The mental tripwire: *any time you're about to ask the user for a fact about themselves, their property, or their life, stop and Grep first.*

Common categories that *are* in the wiki and should never be asked about cold:

- Address / zip / county
- Employer / office / role / salary
- Banks / cards / accounts
- Vehicle
- Immigration / visa timeline
- Health / medical history
- Side projects
- People in my life (in `4 - wiki/people/`)
- Email addresses (personal vs work)

Only ask if the Grep genuinely returns nothing.

---

## Lint workflow

When I ask for a "health check" or "wiki review," the skill scans for known drift patterns:

### What it looks for

1. **Orphan pages** — pages with no inbound links. Either they should be linked from somewhere, or they're stale and should be archived/deleted.
2. **Stale information** — pages with `updated:` more than 30 days ago that touch active topics. Compare against recent raw entries.
3. **Missing cross-references** — pages that mention an entity by name but don't `[[wiki-link]]` it. The skill upgrades these to links.
4. **Concepts mentioned but lacking their own page** — if multiple raw files reference a tool or person not yet in the wiki, propose creating a page.
5. **Gaps that could be filled with new sources** — wiki pages that hint at related content I haven't ingested. ("This page mentions a contract; do I have the actual document anywhere?")

### What it doesn't do during a lint

- It doesn't bulk-rewrite wiki pages
- It doesn't delete content without a clear redundancy match
- It doesn't change the schema (types, frontmatter)

Lints are *advisory* by default — the report comes back with proposed actions, and I decide which to apply. If I say "go ahead," the skill applies them in a batch with a single change-summary entry capturing the whole pass.

---

## Composite workflow: "I just had a meeting"

Putting all three modes together as a single user-level workflow:

1. The meeting ends. Screenpipe was running with `--enable-audio`, so audio + screen are captured.
2. Double-click `~/Desktop/Screenpipe-Export.command` to land the latest dump in the inbox immediately (don't wait for the next cron tick).
3. Open Obsidian, switch to Claudian, type `/unprocessed-ingest`. (Or just wait — cron will get to it.)
4. The skill processes the dump, writes a raw file, updates whatever wiki pages were touched (people I talked to, projects discussed, decisions made), writes the change-summary.
5. While the wiki is fresh, ask Claudian: "what did we decide about X?" — the **query workflow** kicks in, grounding the answer in the just-ingested raw and any prior wiki context.
6. Optionally ask Claudian to "save this synthesis as a new wiki page" — the **ingest workflow** runs again, this time on a synthetic source.
7. End of week, ask "lint the wiki" — the **lint workflow** flags the new pages for cross-reference cleanup.

The whole loop took maybe five minutes of my attention. The wiki is now up to date with everything from the meeting and ready to answer questions about it indefinitely.

---

## Why three workflows, not one big "do whatever"

Separation lets each one be predictable. When I say "ingest this," I know what behavior I'll get. When I say "what did I decide about X," I know the system will check the wiki first instead of guessing. When I say "review the wiki," I know I'll get an audit, not a rewrite.

A monolithic "AI assistant for the wiki" would have to figure out my intent on each call. Three named workflows let me set expectations explicitly.

---

## Files in this section

These workflows are documented in the vault's `CLAUDE.md` so Claude Code reads them on every invocation, and partially in the skill (the ingest workflow is the skill itself). Nothing additional to install in the repo.
