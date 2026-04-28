<!--
  This is the canonical template for a new section in this repo.

  How to use:
    1. Copy this whole directory: `cp -r _template/ <new-section-name>/`
    2. Open the copy and search for `REPLACE:` — every placeholder is marked.
    3. Fill each one in. Delete the `<!-- REPLACE: ... -->` comment after.
    4. Add numbered detail docs (`01-...md`, `02-...md`) as you write them and
       update the "Read in order" table below.

  See `EXTENDING.md` at the repo root for voice, naming, and PII rules.
-->

# <!-- REPLACE: Section Name -->

<!-- REPLACE: One-paragraph elevator pitch.
     What is this section, in plain English? Match the tone of
     auto-llm-wiki/README.md — direct, specific, no marketing.
     2–4 sentences. Example:
       "A self-writing personal knowledge base for one person. Every 30
       minutes, my Mac dumps screen captures and audio transcriptions into
       an Obsidian vault, hands them to Claude Code in headless mode, and
       lets Claude clean, dedupe, and cross-link them — fully autonomously." -->

---

## Why I built this

<!-- REPLACE: One paragraph on the friction that justified building this.
     Be specific about what you tried first and why it failed. The
     "I tried X, it broke when Y, so I built Z" shape is good.
     Avoid "I wanted to be more productive." Everyone wants that. -->

---

## Quick architecture

<!-- REPLACE: An ASCII diagram OR a short markdown bullet list of
     components and how they connect. Should fit on one screen.
     Example shape:

     ```
     INPUT
       │
       ▼
     COMPONENT A  →  COMPONENT B  →  COMPONENT C
       │              │              │
       ▼              ▼              ▼
     output 1       output 2       output 3
     ```

     If a diagram is overkill, a 4–6 bullet list of components works:

     - Component A — what it does, where it runs
     - Component B — what it does
     - ...

     For the full diagram, link to `01-architecture.md`. -->

For the full diagram and component breakdown, see [`01-architecture.md`](./01-architecture.md).

---

## Read in order

<!-- REPLACE: A markdown table mapping numbered files to one-line
     descriptions. Keep descriptions tight; the docs themselves go deep.
     Add rows as you write each detail doc. -->

| # | File | What it covers |
|---|------|----------------|
| 01 | [Architecture](./01-architecture.md) | <!-- REPLACE: one line --> |
| 02 | [<!-- REPLACE: topic -->](./02-<!-- REPLACE -->.md) | <!-- REPLACE: one line --> |
| 03 | [<!-- REPLACE: topic -->](./03-<!-- REPLACE -->.md) | <!-- REPLACE: one line --> |

<!-- Add more rows as you add docs. Two-digit prefix throughout. -->

---

## Run it yourself

<!-- REPLACE: If this section has runnable artifacts, point at scripts/
     and list the minimal install steps. If there's nothing to run,
     delete this whole section.

     Template:

       [`scripts/`](./scripts/) has the actual files I run, sanitized to
       use generic paths. Pair them with the docs above. The minimum to
       get a working system:

       1. Install <prereq A>
       2. Install <prereq B>
       3. Drop the scripts somewhere in your `$PATH`
       4. Add the cron entry / launchd plist / hook / etc.
       5. <any final wiring step>
-->

---

## Status

<!-- REPLACE: One word — `Active`, `Experimental`, or `Deprecated`.
     Optional one-line elaboration after.
     Example: `Active. Running daily since <month>.` -->
