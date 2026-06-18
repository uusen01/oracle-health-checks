--------------------------------------------------------------------------------
-- Script:        failed_jobs.sql
-- Purpose:       Report failed and broken scheduler jobs (DBMS_SCHEDULER) plus any
--                legacy DBMS_JOB failures, so automated maintenance (stats gathering,
--                backups, ETL, purges) that silently stopped working is surfaced.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). Covers both the modern
--                Scheduler and the deprecated DBMS_JOB interface.
-- Privileges:    SELECT on DBA_SCHEDULER_JOB_RUN_DETAILS, DBA_SCHEDULER_JOBS,
--                DBA_JOBS (or SELECT_CATALOG_ROLE).
--
-- Example execution:
--   SQL> @failed_jobs.sql
--   -- Default lookback is 7 days; change &lookback_days below if needed.
--
-- Explanation:
--   * Section 1 lists Scheduler job runs that ended in FAILED/ERROR within the
--     lookback window, with the actual error number/text -- the fastest way to see
--     "the stats job has been failing for three nights."
--   * Section 2 lists jobs currently in a DISABLED or BROKEN state, which will not
--     run at all until re-enabled.
--   * Section 3 covers legacy DBMS_JOB entries with a non-zero failure count.
--   * A clean run returns no rows in all three sections.
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data. Job names
--                shown are generic placeholders.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN owner        FORMAT A18
COLUMN job_name     FORMAT A30
COLUMN status       FORMAT A10
COLUMN run_time     FORMAT A20
COLUMN error#       FORMAT 999999
COLUMN error_text   FORMAT A50 WORD_WRAPPED
COLUMN state        FORMAT A12

DEFINE lookback_days = 7

PROMPT
PROMPT =========== FAILED SCHEDULER JOB RUNS (LAST &lookback_days DAYS) ============
SELECT owner,
       job_name,
       status,
       TO_CHAR(actual_start_date, 'YYYY-MM-DD HH24:MI:SS') AS run_time,
       error#,
       SUBSTR(additional_info, 1, 200) AS error_text
FROM   dba_scheduler_job_run_details
WHERE  status IN ('FAILED','ERROR')
  AND  actual_start_date >= SYSTIMESTAMP - &lookback_days
ORDER  BY actual_start_date DESC;

PROMPT
PROMPT ============== DISABLED / BROKEN SCHEDULER JOBS =========================
SELECT owner,
       job_name,
       enabled,
       state,
       failure_count,
       TO_CHAR(last_start_date, 'YYYY-MM-DD HH24:MI') AS last_start
FROM   dba_scheduler_jobs
WHERE  enabled = 'FALSE'
   OR  state IN ('BROKEN','FAILED')
   OR  failure_count > 0
ORDER  BY failure_count DESC, owner, job_name;

PROMPT
PROMPT ============== LEGACY DBMS_JOB FAILURES (IF ANY) =======================
COLUMN job FORMAT 999999
COLUMN what FORMAT A40 WORD_WRAPPED
SELECT job,
       log_user        AS owner,
       failures,
       broken,
       TO_CHAR(last_date, 'YYYY-MM-DD HH24:MI') AS last_run,
       SUBSTR(what, 1, 40) AS what
FROM   dba_jobs
WHERE  failures > 0
   OR  broken = 'Y'
ORDER  BY failures DESC;

PROMPT
SET FEEDBACK ON
