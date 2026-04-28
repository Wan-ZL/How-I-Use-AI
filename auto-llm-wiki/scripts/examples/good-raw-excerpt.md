---
source_file: screenpipe_2026-04-22_14-30.md
source_type: screenpipe
ingested: 2026-04-22
session_window: 2026-04-22 14:30 – 2026-04-22 15:48
topic: failed Postgres migration on acme-app, debug + handoff to [[Person B]]
---

# Screenpipe Session — 2026-04-22 (acme-app migration rollback)

## Meeting Transcript

(No meeting audio captured this session — solo debugging. Voice memo at 15:12 was a 4-second self-narration: "okay so the index on transactions.user_id never built, that's why the query plan still scans" — kept verbatim, no other speaker present.)

---

## Screen Activity

### Scene 1 — Terminal (iTerm2, "acme-app — bash")
[14:32:08 – 14:33:50] Establishing shot — full content of pane:

```
$ make migrate
==> Running migrations against postgres://localhost:5432/acme_app_dev
==> Applying 20260422143012_add_transactions_index.sql
ERROR:  could not create unique index "transactions_user_id_external_ref_uniq"
DETAIL:  Key (user_id, external_ref)=(8821, "stripe_ch_3PaB...") is duplicated.
make: *** [migrate] Error 1
$ git status
On branch feat/transactions-index
Changes not staged for commit:
  modified:   db/migrations/20260422143012_add_transactions_index.sql
no changes added to commit (use "git add" and/or "git commit -a")
$ cat db/migrations/20260422143012_add_transactions_index.sql
-- Add a uniqueness constraint to prevent duplicate Stripe charge ingestion
CREATE UNIQUE INDEX CONCURRENTLY transactions_user_id_external_ref_uniq
  ON transactions (user_id, external_ref);
$
```

[14:33:50 – 14:35:12] (still viewing, no content change) — dwell ~82 sec, likely re-reading the DETAIL line.

[14:35:12] Typed and ran:
```
$ psql acme_app_dev -c "SELECT user_id, external_ref, COUNT(*) FROM transactions GROUP BY 1,2 HAVING COUNT(*) > 1 LIMIT 10;"
 user_id |    external_ref     | count
---------+---------------------+-------
    8821 | stripe_ch_3PaB...   |     2
    8821 | stripe_ch_3PaC...   |     2
    9043 | stripe_ch_3PbX...   |     3
    1207 | stripe_ch_3PcQ...   |     2
(4 rows)
```

[14:35:55 – 14:38:20] (still viewing, no content change) — dwell ~2.5 min on duplicate-rows output.

### Scene 2 — Browser (Chrome, "Postgres docs — CREATE INDEX CONCURRENTLY")
[14:38:21 – 14:41:02] Establishing shot — viewing the "Building Indexes Concurrently" section. Visible text on screen:

> "If a problem arises while scanning the table, such as a deadlock or a uniqueness violation in a unique index, the CREATE INDEX command will fail but leave behind an 'invalid' index. This index will be ignored for querying purposes because it may be incomplete; however it will still consume update overhead."

[14:41:02] Scrolled — new rows visible: REINDEX section, specifically the line "REINDEX INDEX CONCURRENTLY name; — to drop the invalid index without taking a write lock."

[14:41:30 – 14:42:48] (still viewing, no content change) — dwell ~78 sec on REINDEX paragraph.

### Scene 3 — Terminal (iTerm2, "acme-app — bash")
[14:42:50] Establishing shot:

```
$ psql acme_app_dev -c "\d transactions"
                                  Table "public.transactions"
    Column     |            Type             | Collation | Nullable |              Default
---------------+-----------------------------+-----------+----------+------------------------------------
 id            | bigint                      |           | not null | nextval('transactions_id_seq'::...)
 user_id       | bigint                      |           | not null |
 external_ref  | text                        |           |          |
 amount_cents  | integer                     |           | not null |
 created_at    | timestamp with time zone    |           | not null | now()
Indexes:
    "transactions_pkey" PRIMARY KEY, btree (id)
    "transactions_user_id_idx" btree (user_id)
    "transactions_user_id_external_ref_uniq" UNIQUE, btree (user_id, external_ref) INVALID
```

[14:43:40] Confirmed the invalid index from the doc warning is present. Ran:
```
$ psql acme_app_dev -c "DROP INDEX transactions_user_id_external_ref_uniq;"
DROP INDEX
```

[14:44:10 – 14:46:30] (still viewing, no content change) — dwell ~2.3 min, likely thinking about backfill strategy.

### Scene 4 — VS Code (Cursor, "20260422143012_add_transactions_index.sql — acme-app")
[14:46:32] Establishing shot — file contents before edit:

```sql
-- Add a uniqueness constraint to prevent duplicate Stripe charge ingestion
CREATE UNIQUE INDEX CONCURRENTLY transactions_user_id_external_ref_uniq
  ON transactions (user_id, external_ref);
```

[14:48:11] Edits visible in diff gutter — file contents after edit:

```sql
-- Step 1: dedupe existing rows by keeping the earliest insertion per (user_id, external_ref)
WITH ranked AS (
  SELECT id,
         ROW_NUMBER() OVER (PARTITION BY user_id, external_ref ORDER BY created_at, id) AS rn
  FROM transactions
  WHERE external_ref IS NOT NULL
)
DELETE FROM transactions WHERE id IN (SELECT id FROM ranked WHERE rn > 1);

-- Step 2: now safe to add the uniqueness constraint
CREATE UNIQUE INDEX CONCURRENTLY transactions_user_id_external_ref_uniq
  ON transactions (user_id, external_ref)
  WHERE external_ref IS NOT NULL;
```

[14:49:30 – 14:51:05] (still viewing, no content change) — dwell ~95 sec, hovering near the partial-index `WHERE external_ref IS NOT NULL` clause.

### Scene 5 — Slack (Slack desktop, "acme-app-eng — DM with Person B")
[14:51:08] Establishing shot — DM thread, last 6 messages visible (oldest first):

> [[Person B]] (yesterday, 17:42): hey when you get a chance can you take the transactions dedupe migration? i had a half-finished branch but bounced before finishing
> [[Person A]] (yesterday, 17:48): yep, picking it up tomorrow
> [[Person B]] (yesterday, 17:48): nice. heads up there's some real dupes from the april 8 stripe replay incident, the constraint won't go in clean
> [[Person A]] (yesterday, 17:49): good to know, will dedupe first
> [[Person B]] (yesterday, 17:50): ok cool. lmk if the dedupe count is suspiciously big, that'd mean replay hit more than the 4 customers we thought
> [[Person A]] (today, 14:51): just ran it — only 4 user_ids affected (8821, 9043, 1207, plus one more), 8 rows total. matches the original blast radius from the apr 8 postmortem. proceeding with partial unique index.

[14:52:03] Slack notification badge appeared on sidebar — channel `#acme-incidents` shows unread count "1".

[14:52:40 – 14:55:10] (still viewing, no content change on DM pane) — dwell ~2.5 min, likely composing followup.

[14:55:11] Typed and sent:
> [[Person A]] (today, 14:55): going with `WHERE external_ref IS NOT NULL` partial index instead of full unique. some legacy rows have NULL external_ref from before we wired stripe webhooks. dropping those would lose history.

[14:55:38] [[Person B]] reply visible:
> [[Person B]] (today, 14:55): +1, partial index is the right call. don't backfill external_ref on the old rows, those came from manual CSV import and don't have a stripe id at all.

### Scene 6 — Slack (Slack desktop, "acme-app-eng — #acme-incidents")
[14:55:50] Switched channels. Establishing shot — channel header reads "#acme-incidents | 14 members | Topic: post in here when prod is on fire". Most recent message:

> (anon, likely Person C — bot account `incident-bot`) (today, 14:50): :rotating_light: Sentry alert resolved — `acme-app/api` error rate returned to baseline at 14:48 UTC. Triggered by spike in `MigrationLockError`, duration 6m. No customer-facing impact (errors all on internal `/admin/migrate` endpoint). Owner: [[Person A]].

[14:56:20] Scrolled up — new rows visible (older context for the alert):

> (anon, likely Person C, `incident-bot`) (today, 14:42): :rotating_light: Error rate spike detected on `acme-app/api`. Top error: `MigrationLockError: another migration is already running on this database`. Last 5 min: 47 errors.

[14:57:00 – 14:58:15] (still viewing, no content change) — dwell ~75 sec, presumably confirming the alert was caused by the failed migration attempt holding a lock.

### Scene 7 — Terminal (iTerm2, "acme-app — bash")
[14:58:18] Establishing shot:

```
$ make migrate
==> Running migrations against postgres://localhost:5432/acme_app_dev
==> Applying 20260422143012_add_transactions_index.sql
==> Step 1: dedupe ... DELETE 4
==> Step 2: CREATE INDEX CONCURRENTLY ... done (build time: 11.4s)
==> All migrations applied. Schema version: 20260422143012
$ psql acme_app_dev -c "\d transactions" | grep -A1 uniq
    "transactions_user_id_external_ref_uniq" UNIQUE, btree (user_id, external_ref) WHERE external_ref IS NOT NULL
$
```

[14:59:00 – 15:01:30] (still viewing, no content change) — dwell ~2.5 min, satisfied output.

### Scene 8 — Browser (Chrome, "GitHub — acme/acme-app — Pull Request #2841")
[15:01:35] Establishing shot — PR titled "db: dedupe transactions before adding (user_id, external_ref) unique index". Description field visible:

> Replaces the original CONCURRENTLY-only migration that failed against staging on 2026-04-22 due to leftover dupes from the Apr 8 Stripe replay incident.
>
> Two-step migration:
> 1. Dedupe by `ROW_NUMBER() OVER (PARTITION BY user_id, external_ref ORDER BY created_at, id)` — keep earliest, delete rest. Affects 8 rows across 4 users.
> 2. `CREATE UNIQUE INDEX CONCURRENTLY ... WHERE external_ref IS NOT NULL` — partial index so legacy CSV-imported rows (NULL `external_ref`) aren't dropped.
>
> Tested locally against a snapshot of staging. Index build time ~11s on a table with 1.2M rows.
>
> Reviewer: [[Person B]] — context in DM.

[15:02:50] Clicked "Create Pull Request" button — page transition to PR view.

[15:03:10 – 15:08:42] (still viewing, no content change beyond CI status going from "queued" to "running") — dwell ~5.5 min watching CI.

### Scene 9 — Slack (Slack desktop, "acme-app-eng — DM with Person B")
[15:09:11] Switched back. New messages since Scene 5:

> [[Person B]] (today, 15:08): looking at PR #2841 now
> [[Person B]] (today, 15:09): one nit — can you add a comment in the migration file pointing at the apr 8 postmortem doc? future-us will wonder why this migration is two-step when the obvious version is one-step
> [[Person A]] (today, 15:09): good call, doing it now

[15:10:02] Switched apps (cursor focus changed to VS Code).

### Scene 10 — VS Code (Cursor, "20260422143012_add_transactions_index.sql — acme-app")
[15:10:05] Establishing shot — file is the same as Scene 4 final state. Cursor positioned at the top of file.

[15:11:18] Edit visible — added 4-line header comment:

```sql
-- Two-step because the Apr 8 Stripe replay (see docs/postmortems/2026-04-08-stripe-replay.md)
-- inserted ~8 duplicate (user_id, external_ref) rows, which would have failed a single-step
-- CREATE UNIQUE INDEX. Dedupe first, then add a partial unique index that excludes the
-- legacy NULL-external_ref rows from before the Stripe webhook integration.
```

[15:12:01] Voice memo captured (4 sec): "okay so the index on transactions.user_id never built, that's why the query plan still scans" — note: this comment refers to a *separate* observation about an unrelated query plan, not the migration just shipped. Filed under Conversations Captured for searchability.

[15:12:30] Saved file (Cmd+S visible in title bar — dot indicator cleared).

### Scene 11 — Terminal (iTerm2, "acme-app — bash")
[15:12:45] Establishing shot:

```
$ git add db/migrations/20260422143012_add_transactions_index.sql
$ git commit -m "db: explain two-step migration with postmortem reference"
[feat/transactions-index 4f2a91c] db: explain two-step migration with postmortem reference
 1 file changed, 4 insertions(+)
$ git push
Enumerating objects: 7, done.
...
To github.com:acme/acme-app.git
   1c8b3a0..4f2a91c  feat/transactions-index -> feat/transactions-index
$
```

[15:13:30 – 15:48:00] Idle. (Many frames captured, all identical to above terminal state. Compressed.)

---

## Conversations Captured

### Slack DM with [[Person B]] (acme-app-eng workspace)

> [[Person B]] (2026-04-21 17:42): hey when you get a chance can you take the transactions dedupe migration? i had a half-finished branch but bounced before finishing
> [[Person A]] (2026-04-21 17:48): yep, picking it up tomorrow
> [[Person B]] (2026-04-21 17:48): nice. heads up there's some real dupes from the april 8 stripe replay incident, the constraint won't go in clean
> [[Person A]] (2026-04-21 17:49): good to know, will dedupe first
> [[Person B]] (2026-04-21 17:50): ok cool. lmk if the dedupe count is suspiciously big, that'd mean replay hit more than the 4 customers we thought
> [[Person A]] (2026-04-22 14:51): just ran it — only 4 user_ids affected (8821, 9043, 1207, plus one more), 8 rows total. matches the original blast radius from the apr 8 postmortem. proceeding with partial unique index.
> [[Person A]] (2026-04-22 14:55): going with `WHERE external_ref IS NOT NULL` partial index instead of full unique. some legacy rows have NULL external_ref from before we wired stripe webhooks. dropping those would lose history.
> [[Person B]] (2026-04-22 14:55): +1, partial index is the right call. don't backfill external_ref on the old rows, those came from manual CSV import and don't have a stripe id at all.
> [[Person B]] (2026-04-22 15:08): looking at PR #2841 now
> [[Person B]] (2026-04-22 15:09): one nit — can you add a comment in the migration file pointing at the apr 8 postmortem doc? future-us will wonder why this migration is two-step when the obvious version is one-step
> [[Person A]] (2026-04-22 15:09): good call, doing it now

### Slack #acme-incidents channel (incident-bot alert thread)

> (anon, likely Person C — `incident-bot`) (2026-04-22 14:42): :rotating_light: Error rate spike detected on `acme-app/api`. Top error: `MigrationLockError: another migration is already running on this database`. Last 5 min: 47 errors.
> (anon, likely Person C, `incident-bot`) (2026-04-22 14:50): :rotating_light: Sentry alert resolved — `acme-app/api` error rate returned to baseline at 14:48 UTC. Triggered by spike in `MigrationLockError`, duration 6m. No customer-facing impact (errors all on internal `/admin/migrate` endpoint). Owner: [[Person A]].

### Terminal session (iTerm2, acme-app working directory)

```
$ make migrate
==> Running migrations against postgres://localhost:5432/acme_app_dev
==> Applying 20260422143012_add_transactions_index.sql
ERROR:  could not create unique index "transactions_user_id_external_ref_uniq"
DETAIL:  Key (user_id, external_ref)=(8821, "stripe_ch_3PaB...") is duplicated.
make: *** [migrate] Error 1

$ psql acme_app_dev -c "SELECT user_id, external_ref, COUNT(*) FROM transactions GROUP BY 1,2 HAVING COUNT(*) > 1 LIMIT 10;"
 user_id |    external_ref     | count
---------+---------------------+-------
    8821 | stripe_ch_3PaB...   |     2
    8821 | stripe_ch_3PaC...   |     2
    9043 | stripe_ch_3PbX...   |     3
    1207 | stripe_ch_3PcQ...   |     2
(4 rows)

$ psql acme_app_dev -c "\d transactions"
... (output: invalid index "transactions_user_id_external_ref_uniq" present)

$ psql acme_app_dev -c "DROP INDEX transactions_user_id_external_ref_uniq;"
DROP INDEX

$ make migrate
==> Step 1: dedupe ... DELETE 4
==> Step 2: CREATE INDEX CONCURRENTLY ... done (build time: 11.4s)
==> All migrations applied. Schema version: 20260422143012

$ git commit -m "db: explain two-step migration with postmortem reference"
$ git push
```

### Self voice memo (15:12:01, 4 sec)

> "okay so the index on transactions.user_id never built, that's why the query plan still scans"

(Unrelated to this session's migration work. Likely a thought about a separate query-plan investigation. Captured for searchability — may surface later if a `transactions.user_id` query plan question comes up.)
