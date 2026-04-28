# Extending This Repo

How to add a new section. For the repo owner, and for any AI agent helping the owner write one.

This repo is structured as a set of **independent sections** — each one a self-contained writeup of a workflow, system, or setup that earns its place in daily use. The first fully-built section is [`auto-llm-wiki/`](./auto-llm-wiki/); it is the shape every future section should converge on.

This guide exists because the placeholder sections (`claude-code-setup/`, `skills/`, `plugins/`, `mcp-servers/`, `workflows/`) drifted out of consistency on the first pass. New sections should not.

---

## Section shape

Every section is a directory at the repo root. The directory contains:

```
<section>/
├── README.md              ← overview, motivation, reading order, "run it yourself" pointer
├── 01-<topic>.md          ← first detail doc (architecture / overview)
├── 02-<topic>.md          ← second detail doc
├── 03-<topic>.md
├── ...
├── scripts/               ← optional — actual runnable files, sanitized
│   ├── README.md          ← per-script summary
│   ├── <script-1>.sh
│   └── <script-2>.py
└── examples/              ← optional — sample outputs / artifacts referenced from docs
    └── <example>.md
```

Required: `README.md` and at least one numbered detail doc.
Optional: `scripts/` (only if there's something to run), `examples/` (only if a doc references a concrete artifact).

Use [`auto-llm-wiki/`](./auto-llm-wiki/) as the reference. If you're unsure how something should look, copy from there.

---

## Filename convention

- **Always kebab-case.** `02-capture-screenpipe.md`, not `02_CaptureScreenpipe.md`.
- **Two-digit number prefix where reading order matters.** `01-`, `02-`, ..., `09-`. Use `10-` and onward only if a section truly needs ten or more docs (most won't).
- **`README.md`** is the navigation entry point. One per directory that needs one.
- **No spaces, no uppercase, no special characters.** Filenames must work on Linux and macOS without quoting.
- **Scripts inside `scripts/`** keep their natural extension (`.sh`, `.py`, `.applescript`, etc.) and use kebab-case names without number prefixes — order isn't reading order for scripts, it's invocation order, which the script README documents.

---

## Per-section README pattern

Every section's `README.md` should hit the same beats in roughly the same order:

1. **Title** — section name as `# Heading`.
2. **One-paragraph elevator pitch** — what the section is, in plain English. No marketing.
3. **One-paragraph "Why I built this"** — the friction or gap that justified the work. Be specific. "I tried X, it broke when Y, so I built Z" beats "I wanted to be more productive."
4. **Quick architecture** — an ASCII or markdown diagram (or a short bullet list if a diagram is overkill). Should fit on one screen.
5. **Read in order** — a markdown table mapping `#` → file → one-line description. This is the table of contents for the numbered detail docs.
6. **Run it yourself** — pointer to `scripts/` and a minimal "what you need to install" checklist. Skip if there's nothing to run.
7. **Status** — `Active`, `Experimental`, or `Deprecated`. Optional, but helpful.

Keep the README short. Detail belongs in the numbered docs, not in the README. The README is a map, not the territory.

The literal template lives at [`_template/README.md`](./_template/README.md). Start there.

---

## Voice and tone

Match the voice of the existing top-level [`README.md`](./README.md) and [`auto-llm-wiki/README.md`](./auto-llm-wiki/README.md). Concretely:

- **Confident, not boastful.** "I built this" is fine. "Revolutionary AI-powered productivity stack" is not.
- **Practical over aspirational.** Document what you actually run, not what you plan to run.
- **Specific over generic.** "30-minute cron tick" beats "scheduled regularly." "macOS TCC blocks launchd-spawned screenpipe from camera access" beats "had some permission issues."
- **No emojis.** Anywhere. Headers, tables, prose, bullets — none.
- **No marketing language.** Skip "powerful," "seamless," "leverage," "synergy," "game-changing," "revolutionary," "next-gen."
- **Lessons learned > features.** The dead ends, the things that broke, the hypothesis you had to retract — those teach more than the happy path. Document them. The `09-lessons-learned.md` style page is one of the most-read parts of `auto-llm-wiki/`; aim to have one for any section that's been through real iteration.
- **First person.** "I" not "we." This is one person's setup, not a corporate playbook.
- **Plain English.** Active voice, short sentences, concrete nouns. If a sentence runs three lines, break it.
- **Code over prose where code is clearer.** Show the actual config snippet, the actual cron line, the actual prompt. Then briefly explain what to look at.

If you're an AI agent drafting a section: read three or four pages from `auto-llm-wiki/` before you start. The voice is consistent there.

---

## PII / sanitization checklist

This repo is **public**. Anything copied from the owner's actual machine must be sanitized before it lands. Run this checklist on every file you write or edit.

### Paths

- Replace `/Users/zelin/...` with `~/...` or `$HOME/...`.
- Replace `/Users/zelin/Documents/Obsidian Vault/` (or any specific vault path) with `~/<vault>/` or just `<vault>/`.
- Replace any other absolute path containing a username with the `$HOME`-relative form.

### People and orgs

- Replace personal collaborator names with `Person A`, `Person B`, `Colleague C` — keep the role visible if it matters ("a backend collaborator on Project X" → "a backend Colleague C on Project X").
- Replace specific employer names that aren't load-bearing with `Employer A` or just "my day job."
- Same rule for client / customer names — `Client A` unless the example genuinely requires the real name (rare).
- The owner's own name is fine to leave in (this is his repo); his work email should be replaced with a generic `you@example.com` or omitted unless it's load-bearing.

### Emails, phones, addresses

- Personal email: replace with `you@example.com` or omit.
- Phone: omit, or replace with `+1-555-0100`.
- Mailing address: omit, or replace with `<city>, <state>` if location is the only relevant detail.
- IPs: replace with `192.0.2.x` (TEST-NET-1) or `203.0.113.x` (TEST-NET-3).

### Secrets

- **Never paste any secret.** API keys, tokens, passwords, OAuth client secrets, recovery codes, JWTs — none. Even "expired" or "rotated" ones.
- For files that legitimately contain credentials at runtime (a `.env`, a JSON config), show a redacted placeholder (`sk-ant-XXXXXXXX...`) and a comment pointing to where the real value lives (e.g., `~/Desktop/API Key/anthropic-api-key.txt`).
- For the owner's local `~/Desktop/API Key/` references in published docs: keep the path concept, but rename the directory to a generic `~/<your-secrets-dir>/` so readers don't think they need to put theirs in `~/Desktop/`.

### Account IDs and customer IDs

- Replace specific Stripe / Plaid / Supabase / etc. account IDs with placeholder forms (`acct_XXXXXXXX`, `cus_XXXXXXXX`).
- Workspace / project IDs from third-party tools (n8n workflow IDs, Linear project IDs, etc.): replace with `<workflow-id>` or similar.

### Internal tools and codenames

- If the owner's day-job has internal tools or project codenames, replace with `Tool B`, `Project X`, `Codename Y` unless the actual name is already public.

### One-pass sanitization is not enough

After you draft a doc, **grep it** for anything sensitive before committing:

```
grep -n -E '/Users/[a-z]+|@(gmail|company\.com)|sk-[a-zA-Z0-9]+|192\.168\.|10\.0\.' <file>
```

If anything pops, scrub it.

---

## Suggested order for adding new sections

Formalize sections in the order they're most standalone-completable — meaning the section can stand on its own without depending on docs that don't exist yet.

Recommended order:

1. **`claude-code-setup/`** — the foundation everything else assumes. Settings, hooks, statusline, the global `CLAUDE.md` pattern. Everything else can reference this.
2. **`mcp-servers/`** — concrete, list-able, easy to document one MCP per detail doc. Per-server install + config + the routing rule that decides when to reach for it.
3. **`skills/`** — once `claude-code-setup/` exists, skills can reference settings/permissions without re-explaining them. Pair custom skills with the marketplace ones in one section.
4. **`plugins/`** — short, mostly a "current lineup + why each earns its slot" doc. Lighter than skills.
5. **`workflows/`** — most cross-cutting. Best written last because each workflow doc references multiple other sections (parallel agents on worktrees → references skills + plugins + setup).

If a section turns out to be too thin to justify its own directory, fold it into a related one rather than publishing a stub. Stubs erode trust in the rest of the repo.

---

## Using the template

```
cp -r _template/ <new-section-name>/
```

Then open `<new-section-name>/README.md` and look for `<!-- REPLACE: ... -->` comments. Each comment marks a placeholder you need to fill in. Delete the comment after you fill its slot.

Add numbered detail docs as you write them: `01-architecture.md` first, then `02-...` and so on. Update the "Read in order" table in the README each time you add a doc.

When the section is in good shape:

1. Run the sanitization grep above.
2. Update the top-level [`README.md`](./README.md) — move the section out of "Coming next" into "What's here" with a 3-line summary mirroring the `auto-llm-wiki/` entry.
3. Set the section's `Status` line to `Active`.
4. Commit.

---

## When in doubt

Read [`auto-llm-wiki/`](./auto-llm-wiki/) end-to-end. Every question this guide doesn't answer is answered there by example.
