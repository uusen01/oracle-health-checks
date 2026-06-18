# How to Use These Scripts

This guide covers prerequisites, connecting, running the scripts (individually or as a
set), reading the output, and adapting them to your environment. Every script is
read-only SQL\*Plus, written for Oracle 19c and 21c.

---

## Prerequisites

- **Oracle client / SQL\*Plus** (or SQLcl — these scripts run unchanged in SQLcl).
- **A database account** with `SELECT_CATALOG_ROLE`, or explicit `SELECT` on the
  V$/GV$/DBA views each script references. A read-only monitoring account is ideal;
  do not run routine health checks as `SYS`.
- **Network access** to the target database (a configured TNS alias or an EZConnect
  string).

No objects are created and no data is modified. Action steps (recompile, kill session,
extend tablespace) are printed as commented templates only — they never execute.

---

## Connecting

Using a TNS alias:

```
sqlplus monitor_user@DEMO_TNS
```

Using EZConnect (no tnsnames entry required):

```
sqlplus monitor_user@//your_host:1521/your_service
```

For a pluggable database, connect directly to the PDB service so the DBA views resolve
to that PDB's objects. To check `CDB$ROOT`, connect to the root service instead.

---

## Running a single script

From a SQL\*Plus session, run any script with `@` and the path:

```
SQL> @scripts/db_status.sql
SQL> @scripts/tablespace_usage.sql
```

Or from the shell in one shot:

```
sqlplus -s monitor_user@DEMO_TNS @scripts/archive_log_status.sql
```

## Running the whole set

Create a small driver file (not included, since paths are environment-specific) that
calls each script and spools the combined output:

```
SET ECHO OFF
SPOOL healthcheck_&&_DATE..log
@scripts/db_status.sql
@scripts/archive_log_status.sql
@scripts/tablespace_usage.sql
@scripts/temp_usage.sql
@scripts/database_size.sql
@scripts/invalid_objects.sql
@scripts/failed_jobs.sql
@scripts/session_count.sql
@scripts/blocking_sessions.sql
@scripts/top_sessions.sql
SPOOL OFF
```

Run it with `sqlplus -s monitor_user@DEMO_TNS @run_all.sql`, then review the spooled
log. On Linux/Unix you can schedule this with cron; on Windows, with Task Scheduler.

---

## Tunable parameters

A few scripts expose a `DEFINE` near the top so you can adjust thresholds without
editing the query:

| Script | Parameter | Default | Meaning |
|---|---|---|---|
| `tablespace_usage.sql` | `warn_threshold` | `85` | % of max size that flags `ALERT` |
| `failed_jobs.sql` | `lookback_days` | `7` | How far back to scan job-run history |

Edit the `DEFINE` line, or set the value at the session level before running, to match
your environment's SLAs.

---

## Reading the output

Each script's formatting is set with `COLUMN`/`SET LINESIZE` so columns line up in a
fixed-width terminal or log file. The `sample_outputs/` folder contains a sanitized,
fictional example for every script, each annotated with a short "Read:" note explaining
what a DBA should conclude from it. Start there to learn what good and bad look like
before running against a real database.

---

## RAC and multitenant notes

- **RAC:** scripts that examine sessions, temp, locking, and workload use `GV$` views,
  so they return one row per instance across the cluster. `db_status.sql` includes a
  cluster-wide instance list.
- **Multitenant (CDB/PDB):** `DBA_*`-based scripts (tablespace, size, invalid objects,
  jobs) report on whichever container you are connected to. Connect to a PDB service for
  that PDB; connect to the root for `CDB$ROOT`.

---

## Safety

- All scripts are **read-only**. Nothing is created, altered, or dropped.
- The only "write" operations are **commented templates** (recompile, kill session,
  extend space). Review and run those manually, with change control, after confirming
  impact with the application owner.
- Output contains live object/user/program names from your environment — treat spooled
  logs as you would any operational artifact and store them appropriately.
