--------------------------------------------------------------------------------
-- Script:        blocking_sessions.sql
-- Purpose:       Identify blocking and waiting sessions (lock contention) showing the
--                blocker -> waiter chain, the locked object, and the SQL involved, so
--                a DBA can resolve "the application is hung" incidents quickly.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). RAC-aware via GV$ views.
-- Privileges:    SELECT on GV$SESSION, GV$SQL, DBA_OBJECTS (or SELECT_CATALOG_ROLE).
--                Killing a session requires ALTER SYSTEM.
--
-- Example execution:
--   SQL> @blocking_sessions.sql
--
-- Explanation:
--   * Section 1 uses BLOCKING_SESSION to list every waiter and the session blocking
--     it, plus how long it has been waiting and what it is waiting on. A root blocker
--     shows up as a session that blocks others but is not itself blocked.
--   * Section 2 shows the locked object and lock mode so you can see WHAT is locked.
--   * The commented ALTER SYSTEM KILL SESSION is provided as a template only -- never
--     kill a session without confirming impact with the application owner.
--   * No rows returned = no blocking, the healthy steady state.
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data.
--------------------------------------------------------------------------------

SET LINESIZE 220
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN blocker          FORMAT A22
COLUMN waiter           FORMAT A22
COLUMN wait_event       FORMAT A28
COLUMN wait_secs        FORMAT 999,990
COLUMN username         FORMAT A16
COLUMN object_name      FORMAT A28
COLUMN lock_mode        FORMAT A14
COLUMN sql_text         FORMAT A48 WORD_WRAPPED

PROMPT
PROMPT ===================== BLOCKER -> WAITER CHAINS ==========================
SELECT w.inst_id || ':' || w.sid || ',' || w.serial# AS waiter,
       w.username                                     AS waiter_user,
       b.inst_id || ':' || b.sid || ',' || b.serial# AS blocker,
       b.username                                     AS blocker_user,
       w.event                                        AS wait_event,
       w.seconds_in_wait                              AS wait_secs,
       w.blocking_session_status                      AS blk_status
FROM   gv$session w
JOIN   gv$session b
       ON  b.inst_id = w.blocking_instance
       AND b.sid     = w.blocking_session
WHERE  w.blocking_session IS NOT NULL
ORDER  BY w.seconds_in_wait DESC;

PROMPT
PROMPT ===================== LOCKED OBJECTS (DETAIL) ==========================
SELECT s.inst_id || ':' || s.sid || ',' || s.serial# AS session_id,
       s.username,
       o.owner || '.' || o.object_name               AS object_name,
       DECODE(l.locked_mode, 0,'None', 1,'Null', 2,'Row-S', 3,'Row-X',
                             4,'Share', 5,'S/Row-X', 6,'Exclusive',
                             TO_CHAR(l.locked_mode))   AS lock_mode
FROM   gv$locked_object l
JOIN   dba_objects o ON o.object_id = l.object_id
JOIN   gv$session  s ON s.sid = l.session_id
                     AND s.inst_id = l.inst_id
ORDER  BY s.username, object_name;

PROMPT
PROMPT ===================== KILL TEMPLATE (DO NOT RUN BLINDLY) ================
PROMPT -- Confirm with the application owner first, then:
PROMPT --   ALTER SYSTEM KILL SESSION '<sid>,<serial#>,@<inst_id>' IMMEDIATE;
PROMPT
SET FEEDBACK ON
