## Operational Screenshots (Proof of Work)

The scripts in this repository describe what to check. This section shows them in use — real terminal output from a sanitized demo database (`ORADEMO`), captured the way a DBA actually reads it on a morning pass. Every value is fictional; there are no real hostnames, SIDs, schemas, or company data. What matters here isn't the SQL — it's the **interpretation**: how an experienced operator turns a screen of output into a decision, and catches the one early signal that prevents tomorrow's incident.

The five checks below are sequenced the way a daily health pass runs: confirm the database is **available and recoverable** first, then look for **space pressure**, **contention**, **recoverability risk**, and finally **what's working the database hardest right now**.

---

### 1 · Availability & recoverability first (`db_status.sql`)

![Instance status on ORADEMO showing OPEN, ARCHIVELOG, FORCE_LOGGING, 15-day uptime, and both RAC nodes open](screenshots/db_status.png)

**Problem demonstrated.** The first question of every morning: is the database actually up, in the right role and mode, and is it protected? On a cluster, that question has to be answered for every node, not just the one you happened to connect to.

**What an experienced DBA concludes.** This is a clean, recoverable, highly available primary. The instance is `OPEN`, in `ARCHIVELOG` with `FORCE_LOGGING` on — which together mean online backups and Data Guard are viable, not just hoped for. The 15-day uptime confirms there was no unplanned restart overnight, and both RAC instances (`ORADEMO1`, `ORADEMO2`) report `OPEN`, so the cluster is whole. Nothing to action — but every one of those facts was *verified*, not assumed.

**Troubleshooting takeaway.** Check availability and recoverability before anything else; a fast database that can't be recovered is a liability. On RAC, always read the cluster-wide instance list — a single-instance query can show "all good" while a second node sits down.

---

### 2 · Catching space pressure before it blocks inserts (`tablespace_usage.sql`)

![Tablespace usage on ORADEMO with APP_DATA flagged ALERT at 87% of its autoextend ceiling](screenshots/tablespace_usage.png)

**Problem demonstrated.** Tablespaces growing toward their autoextend ceiling. Left unseen, this ends as `ORA-01653` ("unable to extend") — an application outage that always seems to land mid-business-day.

**What an experienced DBA concludes.** The script's threshold logic has already done the triage: `APP_DATA` is the single `ALERT` at 87% of its **maximum** size — not its current allocation, which is the distinction that catches people out. The other tablespaces are comfortable. The action is clear and unhurried: add a datafile or raise `MAXSIZE` now, on your own schedule, and separately ask *why* `APP_DATA` is growing.

**Troubleshooting takeaway.** Measure against the autoextend ceiling, not current fill — a tablespace at 50% allocated can still be one big insert from the wall. Acting at ~85% on a routine pass turns a potential outage into a two-minute maintenance task.

---

### 3 · Finding the root of a blocking chain (`blocking_sessions.sql`)

![Blocking chain on ORADEMO showing two APP_USER sessions blocked by an uncommitted BATCH_USER session holding an exclusive lock](screenshots/blocking_sessions.png)

**Problem demonstrated.** "The application is hung." Two `APP_USER` sessions have been waiting 12+ minutes on `enq: TX - row lock contention`, and the locked-object detail ties them to a single table, `MAIL_EVENT_FACT`.

**What an experienced DBA concludes.** Both waiters point at the same blocker — session `330,1145` (`BATCH_USER`) — which holds an **Exclusive** lock and is not itself waiting. That makes it the root blocker: a batch job that updated rows and never committed. The script deliberately prints the kill command as a **commented template**, not an action — because the right next step is to confirm with the batch owner first, then commit or kill `330,1145` to release the chain.

**Troubleshooting takeaway.** Always resolve to the *root* blocker before touching anything; killing the visible waiters just moves the pain. And a read-only health check should *surface* the remediation, never auto-execute it — judgment and change control belong between detection and action.

---

### 4 · Recoverability awareness — the FRA early-warning (`archive_log_status.sql`)

![Archive log status on ORADEMO showing ARCHIVELOG on, both destinations VALID with standby shipping, and FRA at 59% with reclaimable space](screenshots/archive_log_status.png)

**Problem demonstrated.** The slow-motion outage that catches teams off guard: the Fast Recovery Area fills, the archiver stalls, and the database hangs with `ORA-00257`. This check exists to see it coming days early.

**What an experienced DBA concludes.** Recoverability is intact: `ARCHIVELOG` is on, and **both** archive destinations are `VALID` — including the standby, which confirms redo is shipping for DR. The FRA is at 59% with 22% reclaimable, so there's real headroom. The 7-day generation trend (~25 GB weekdays, ~10 GB weekends) tracks business load, which is exactly what healthy looks like. The note says the quiet part out loud: if FRA `PCT_USED` ever approaches 100, the archiver stops and the database hangs.

**Troubleshooting takeaway.** Watch FRA percent-used *and* reclaimable together — high usage with high reclaimable is fine; high usage with nothing reclaimable means your archive backups have quietly stopped. Trend archive generation too: a sudden jump is often the first sign of an unexpected workload change.

---

### 5 · Pinpointing the heaviest workload right now (`top_sessions.sql`)

![Top active sessions on ORADEMO showing a BATCH_USER full scan with 48M logical reads as the top consumer, tied to a specific SQL_ID](screenshots/top_sessions.png)

**Problem demonstrated.** "The database feels slow." Without data that's a guess. This check turns it into a ranked, evidence-based answer: which active sessions are consuming the most I/O, on what wait, running which SQL.

**What an experienced DBA concludes.** The top consumer is `BATCH_USER` doing a **full table scan** of `mail_event_fact` — 48 million logical reads on `db file scattered read`, the classic signature of a missing index or a bad `FULL` hint. The wait-event rollup shows most sessions are on CPU (a busy but healthy system), and the two `enq: TX` waits are the *same* row-lock chain seen in check 3 — connecting the dots between the contention and the workload behind it. The output hands you the exact `SQL_ID` (`8gk2yq3m1xr4a`) to tune first.

**Troubleshooting takeaway.** Attribute load to a specific session *and* SQL_ID before tuning — "the database is slow" should always become "this statement is doing 48M reads." Capturing the SQL_ID live is what lets you pull its plan and fix the one thing that matters instead of guessing at ten.

---

> **All screenshots are fully sanitized and fictional.** Names like `ORADEMO`, `APP_DATA`, `BATCH_USER`, and `MAIL_EVENT_FACT`, along with every path, SQL_ID, and value, are illustrative demo data created for this portfolio — no production, employer, or confidential information is shown. Each capture mirrors the annotated output in [`sample_outputs/`](sample_outputs/), where every example ends with a **"Read:"** note explaining what to conclude and do next.
