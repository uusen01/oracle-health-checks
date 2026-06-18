--------------------------------------------------------------------------------
-- Script:        session_count.sql
-- Purpose:       Summarize current session counts vs configured limits -- by status,
--                by username, and by machine/program -- and show how close the
--                instance is to its SESSIONS/PROCESSES ceiling, to catch connection
--                leaks and pool misconfiguration before ORA-00018/ORA-00020.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). RAC-aware via GV$ views.
-- Privileges:    SELECT on GV$SESSION, GV$RESOURCE_LIMIT (or SELECT_CATALOG_ROLE).
--
-- Example execution:
--   SQL> @session_count.sql
--
-- Explanation:
--   * Section 1 compares current vs max-utilized vs the hard limit for PROCESSES and
--     SESSIONS. If current is creeping toward the limit, connection growth is a risk.
--   * Section 2 breaks sessions down by status (ACTIVE vs INACTIVE). A large number
--     of long-lived INACTIVE sessions usually means an app/connection-pool leak.
--   * Section 3 attributes sessions to username and program so the owner of a spike
--     is obvious.
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data. Machine and
--                program values come from the live instance at runtime.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN resource_name FORMAT A22
COLUMN current_util  FORMAT 999,990
COLUMN max_util      FORMAT 999,990
COLUMN limit_value   FORMAT A12
COLUMN pct_used      FORMAT 990.0
COLUMN status        FORMAT A12
COLUMN username      FORMAT A20
COLUMN program       FORMAT A30
COLUMN sessions      FORMAT 999,990

PROMPT
PROMPT ============= SESSION / PROCESS LIMITS (HEADROOM CHECK) ================
SELECT resource_name,
       current_utilization AS current_util,
       max_utilization     AS max_util,
       initial_allocation  AS limit_value,
       ROUND(current_utilization * 100 /
             NULLIF(TO_NUMBER(DECODE(initial_allocation,'UNLIMITED',NULL,
                              initial_allocation)),0), 1) AS pct_used
FROM   gv$resource_limit
WHERE  resource_name IN ('processes','sessions')
ORDER  BY inst_id, resource_name;

PROMPT
PROMPT ===================== SESSION COUNT BY STATUS ==========================
SELECT inst_id,
       status,
       COUNT(*) AS sessions
FROM   gv$session
WHERE  type = 'USER'
GROUP  BY inst_id, status
ORDER  BY inst_id, status;

PROMPT
PROMPT ============== TOP SESSION OWNERS (BY USER + PROGRAM) ==================
SELECT username,
       program,
       COUNT(*) AS sessions
FROM   gv$session
WHERE  type = 'USER'
  AND  username IS NOT NULL
GROUP  BY username, program
ORDER  BY sessions DESC
FETCH FIRST 15 ROWS ONLY;

PROMPT
SET FEEDBACK ON
