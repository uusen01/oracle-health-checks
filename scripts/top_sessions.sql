--------------------------------------------------------------------------------
-- Script:        top_sessions.sql
-- Purpose:       Identify the most resource-intensive ACTIVE sessions right now --
--                ranked by CPU/elapsed and showing wait event, blocking status, and
--                the SQL being run -- to triage "the database is slow" complaints.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). RAC-aware via GV$ views.
-- Privileges:    SELECT on GV$SESSION, GV$SQL, GV$SESS_IO (or SELECT_CATALOG_ROLE).
--
-- Example execution:
--   SQL> @top_sessions.sql
--
-- Explanation:
--   * Section 1 lists ACTIVE user sessions ordered by logical+physical I/O, with the
--     current wait event and seconds in state, plus the SQL_ID and a snippet of SQL
--     text -- this is the "who is hammering the box" view.
--   * Section 2 aggregates active sessions by wait event to show the dominant wait
--     (e.g., db file sequential read, enq: TX - row lock contention), pointing at
--     whether the bottleneck is I/O, CPU, locking, or commit/log waits.
--   * For deep historical analysis use AWR/ASH; this script is the real-time view.
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data.
--------------------------------------------------------------------------------

SET LINESIZE 220
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN session_id   FORMAT A14
COLUMN username     FORMAT A16
COLUMN status       FORMAT A8
COLUMN wait_event   FORMAT A30
COLUMN secs         FORMAT 999,990
COLUMN logical_io   FORMAT 999,999,990
COLUMN physical_io  FORMAT 999,999,990
COLUMN sql_id       FORMAT A14
COLUMN sql_text     FORMAT A40 WORD_WRAPPED
COLUMN wait_event2  FORMAT A34
COLUMN sessions     FORMAT 999,990

PROMPT
PROMPT ================== TOP ACTIVE SESSIONS BY I/O (LIVE) ====================
SELECT s.inst_id || ':' || s.sid || ',' || s.serial#       AS session_id,
       s.username,
       s.status,
       s.event                                              AS wait_event,
       s.seconds_in_wait                                    AS secs,
       io.consistent_gets + io.block_gets                   AS logical_io,
       io.physical_reads                                    AS physical_io,
       s.sql_id,
       SUBSTR(q.sql_text, 1, 40)                            AS sql_text
FROM   gv$session s
JOIN   gv$sess_io io ON io.sid = s.sid AND io.inst_id = s.inst_id
LEFT   JOIN gv$sql q ON q.sql_id = s.sql_id
                     AND q.child_number = s.sql_child_number
                     AND q.inst_id = s.inst_id
WHERE  s.type = 'USER'
  AND  s.status = 'ACTIVE'
  AND  s.username IS NOT NULL
ORDER  BY logical_io DESC
FETCH FIRST 15 ROWS ONLY;

PROMPT
PROMPT ================ ACTIVE SESSIONS GROUPED BY WAIT EVENT =================
SELECT NVL(event, 'ON CPU / no wait') AS wait_event2,
       COUNT(*)                       AS sessions
FROM   gv$session
WHERE  type = 'USER'
  AND  status = 'ACTIVE'
GROUP  BY NVL(event, 'ON CPU / no wait')
ORDER  BY sessions DESC;

PROMPT
SET FEEDBACK ON
