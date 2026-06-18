--------------------------------------------------------------------------------
-- Script:        db_status.sql
-- Purpose:       Report instance status, database role, open mode, and uptime so
--                a DBA can confirm at a glance that the database is up, OPEN, and
--                has not restarted unexpectedly.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). Works on single-instance
--                and RAC (one row per instance via GV$ views).
-- Privileges:    SELECT on V$INSTANCE, V$DATABASE, GV$INSTANCE (or SELECT_CATALOG_ROLE).
--
-- Example execution:
--   sqlplus /nolog
--   SQL> connect <dba_user>@<tns_alias>
--   SQL> @db_status.sql
--
-- Explanation:
--   * Instance section confirms STATUS=OPEN and shows how long the instance has
--     been up. A surprise short uptime is the first sign of an unplanned restart.
--   * Database section confirms DATABASE_ROLE (PRIMARY/PHYSICAL STANDBY),
--     OPEN_MODE (READ WRITE vs READ ONLY), LOG_MODE (ARCHIVELOG is required for
--     online backup/recovery), and FORCE_LOGGING.
--   * The RAC section lists every instance in the cluster; on a single instance it
--     simply returns one row.
--
-- Sanitization:  Contains no hostnames, IPs, SIDs, credentials, or company data.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN host_name        FORMAT A20
COLUMN instance_name    FORMAT A16
COLUMN status           FORMAT A12
COLUMN database_role    FORMAT A18
COLUMN open_mode        FORMAT A12
COLUMN log_mode         FORMAT A14

PROMPT
PROMPT ============================ INSTANCE STATUS ============================
SELECT instance_name,
       status,
       TO_CHAR(startup_time, 'YYYY-MM-DD HH24:MI:SS')          AS startup_time,
       FLOOR(SYSDATE - startup_time)                           AS uptime_days,
       ROUND((SYSDATE - startup_time) * 24, 1)                 AS uptime_hours,
       database_status
FROM   v$instance;

PROMPT
PROMPT ============================ DATABASE STATE =============================
SELECT name                AS db_name,
       database_role,
       open_mode,
       log_mode,
       force_logging,
       protection_mode,
       TO_CHAR(created, 'YYYY-MM-DD')                          AS created
FROM   v$database;

PROMPT
PROMPT ===================== CLUSTER INSTANCES (RAC-AWARE) =====================
SELECT inst_id,
       instance_name,
       host_name,
       status,
       TO_CHAR(startup_time, 'YYYY-MM-DD HH24:MI') AS startup_time
FROM   gv$instance
ORDER  BY inst_id;

PROMPT
SET FEEDBACK ON
