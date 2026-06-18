# Oracle Health Check Troubleshooting Guide

Common problems these health checks surface, what causes them, and how to resolve them.
Each entry maps a symptom to the script that detects it, the likely root cause, and a
proven remediation path. Commands are templates — review and apply them under change
control on your own environment.

> All examples use placeholders (`<TABLESPACE>`, `<sid>`, `your_host`, `/u01/...`).
> Confirm impact with the application owner before any action that kills a session or
> changes storage.

---

## 1. Tablespace approaching full (ORA-01653 / ORA-01654)

**Detected by:** `tablespace_usage.sql` (row flagged `ALERT`).
**Cause:** A tablespace's used space is nearing its autoextend ceiling (`MAXBYTES`),
or autoextend is off and the current datafiles are full.

**Resolve:**
- Add a datafile:
  ```sql
  ALTER TABLESPACE <TABLESPACE>
    ADD DATAFILE '/u01/app/oracle/oradata/<DB>/<TABLESPACE>_NN.dbf'
    SIZE 10G AUTOEXTEND ON NEXT 1G MAXSIZE 32G;
  ```
- Or raise the ceiling on an existing file:
  ```sql
  ALTER DATABASE DATAFILE '/u01/.../<TABLESPACE>_01.dbf' AUTOEXTEND ON MAXSIZE 64G;
  ```
- Then investigate *why* it grew (a load that didn't purge, missing archiving,
  unexpected data volume). Adding space without understanding growth just delays the
  next alert.

---

## 2. Archiver stuck / FRA full (ORA-00257)

**Detected by:** `archive_log_status.sql` (FRA `PCT_USED` near 100, or a destination in
`ERROR`). This can **hang the entire database** — treat as urgent.
**Cause:** The Fast Recovery Area filled with archived logs (often because backups that
normally reclaim them stopped running), or the archive destination is unreachable.

**Resolve:**
- Confirm space and what's consuming it (the script's FRA breakdown section).
- If backups lapsed, the correct fix is to **back up archivelogs to free reclaimable
  space**, e.g. via RMAN, then delete obsolete/backed-up logs:
  ```
  RMAN> BACKUP ARCHIVELOG ALL;
  RMAN> DELETE ARCHIVELOG ALL BACKED UP 1 TIMES TO DISK COMPLETED BEFORE 'SYSDATE-1';
  ```
- As a controlled temporary measure you may increase `DB_RECOVERY_FILE_DEST_SIZE`, but
  only alongside fixing the backup that should have been reclaiming space.
- **Never** simply delete archivelog files at the OS level — that breaks recoverability
  and leaves RMAN metadata inconsistent.

---

## 3. TEMP exhaustion (ORA-01652)

**Detected by:** `temp_usage.sql` (TEMP near full), often also seen as failed jobs in
`failed_jobs.sql`.
**Cause:** A large sort/hash/global-temp operation — frequently a query doing a big
sort because of a missing index or a bad plan — or under-sized TEMP for the workload.

**Resolve:**
- Use the "Top temp consumers" section to find the session and `SQL_ID`.
- Tune the SQL first (the durable fix): check the execution plan for large sorts/hash
  joins and add/adjust indexes or statistics.
- If the workload genuinely needs more, add a tempfile:
  ```sql
  ALTER TABLESPACE TEMP ADD TEMPFILE '/u01/.../temp02.dbf'
    SIZE 8G AUTOEXTEND ON NEXT 1G MAXSIZE 32G;
  ```

---

## 4. Blocking / "the application is hung"

**Detected by:** `blocking_sessions.sql` (a blocker→waiter chain), `top_sessions.sql`
(waits on `enq: TX - row lock contention`).
**Cause:** A session holding a row/table lock without committing — commonly a batch job
that errored mid-transaction, or an application bug leaving a transaction open.

**Resolve:**
- Identify the **root blocker** (blocks others, not itself blocked).
- Contact the session/application owner — the right fix is usually for them to commit or
  roll back.
- If it must be cleared and the owner confirms:
  ```sql
  ALTER SYSTEM KILL SESSION '<sid>,<serial#>,@<inst_id>' IMMEDIATE;
  ```
- Follow up on root cause so it doesn't recur (missing commit, long transaction,
  application not handling errors).

---

## 5. Runaway session / sudden slowness

**Detected by:** `top_sessions.sql` (one session with huge logical I/O), `session_count.sql`.
**Cause:** A query doing a full table scan from a missing index, a Cartesian join, or a
report run without proper filters.

**Resolve:**
- Capture the `SQL_ID` from the script and pull the plan
  (`DBMS_XPLAN.DISPLAY_CURSOR('<sql_id>')`).
- Look for full scans, nested-loop blowups, or stale statistics. Refresh stats, add an
  index, or work with the developer to rewrite the query.
- For an immediate production-protection step, the offending session can be killed (with
  owner confirmation) while the durable tuning fix is prepared.

---

## 6. Invalid objects after a deployment or patch

**Detected by:** `invalid_objects.sql`.
**Cause:** A deployment, DDL change, or patch invalidated dependent
packages/views/triggers. Oracle auto-recompiles on first use, but a backlog hides real
failures.

**Resolve:**
- Recompile the schema and re-check:
  ```sql
  EXEC DBMS_UTILITY.COMPILE_SCHEMA(schema => '<SCHEMA>', compile_all => FALSE);
  ```
- After patching, run `?/rdbms/admin/utlrp.sql` to recompile database-wide.
- Anything **still invalid** after recompiling is a genuine dependency break — check
  `USER_ERRORS`/`ALL_ERRORS` for the compilation error and fix the underlying object.

---

## 7. Connection-pool leak / nearing process limit (ORA-00020)

**Detected by:** `session_count.sql` (utilization creeping toward the limit, climbing
INACTIVE count from one pool).
**Cause:** An application connection pool not releasing connections, or too-small
`PROCESSES`/`SESSIONS` for the real concurrency.

**Resolve:**
- Identify the owning user/program from the script's breakdown and engage the app team —
  a leak is fixed in the application/pool configuration, not the database.
- If concurrency legitimately grew, increase the limits (requires a restart):
  ```sql
  ALTER SYSTEM SET PROCESSES = 800 SCOPE=SPFILE;
  -- bounce the instance during a maintenance window
  ```

---

## 8. Failed scheduler jobs

**Detected by:** `failed_jobs.sql`.
**Cause:** The job's underlying operation failed (space, locks, bad data, a dependency),
or the job was disabled and never re-enabled.

**Resolve:**
- Read the captured `ERROR#`/error text — it usually names the real problem
  (e.g., the ORA-01652 TEMP issue above).
- Fix the root cause, then re-run and re-enable:
  ```sql
  EXEC DBMS_SCHEDULER.RUN_JOB('<OWNER>.<JOB_NAME>');
  EXEC DBMS_SCHEDULER.ENABLE('<OWNER>.<JOB_NAME>');
  ```
- A job left at high `FAILURE_COUNT` will eventually go `BROKEN` and stop entirely —
  clear failures promptly.

---

## General principle

Every script here detects a symptom; the durable fix is almost always addressing the
**root cause** (a query, a backup that lapsed, an application leak) rather than the
quick mitigation (add space, kill a session). Use the mitigation to protect production,
then close the loop on the cause so the same alert doesn't return tomorrow.
