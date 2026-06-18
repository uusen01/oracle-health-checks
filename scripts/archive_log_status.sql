--------------------------------------------------------------------------------
-- Script:        archive_log_status.sql
-- Purpose:       Verify archiving health -- ARCHIVELOG mode, archive destination
--                status, Fast Recovery Area (FRA) usage, and recent archive
--                generation -- to prevent the classic "archiver stuck / FRA full"
--                outage (ORA-00257) that halts a database.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). RAC-aware where noted.
-- Privileges:    SELECT on V$DATABASE, V$ARCHIVE_DEST, V$ARCHIVE_DEST_STATUS,
--                V$RECOVERY_FILE_DEST, V$FLASH_RECOVERY_AREA_USAGE, V$ARCHIVED_LOG
--                (or SELECT_CATALOG_ROLE).
--
-- Example execution:
--   SQL> @archive_log_status.sql
--
-- Explanation:
--   * Section 1 confirms the database is in ARCHIVELOG mode -- a prerequisite for
--     online backups, point-in-time recovery, and Data Guard.
--   * Section 2 shows each enabled archive destination and its status; a destination
--     in ERROR is the leading cause of a stuck archiver.
--   * Section 3 reports FRA usage. When PERCENT_SPACE_USED nears 100, archiving
--     stalls and the database can hang -- this is the number to watch daily.
--   * Section 4 shows archive log volume per day so you can size the FRA / backup
--     window against real generation rates.
--
-- Sanitization:  Destination paths are returned by the live instance; this script
--                hard-codes no hostnames, IPs, SIDs, credentials, or company data.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN log_mode        FORMAT A14
COLUMN dest_id         FORMAT 9990
COLUMN destination     FORMAT A40
COLUMN status          FORMAT A12
COLUMN target          FORMAT A10
COLUMN name            FORMAT A40
COLUMN pct_used        FORMAT 990.0
COLUMN files           FORMAT 999,990
COLUMN day             FORMAT A12
COLUMN logs            FORMAT 999,990
COLUMN gb              FORMAT 999,990.00

PROMPT
PROMPT ========================= ARCHIVELOG MODE ==============================
SELECT log_mode,
       force_logging,
       TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS checked_at
FROM   v$database;

PROMPT
PROMPT ===================== ARCHIVE DESTINATION STATUS =======================
SELECT dest_id,
       target,
       status,
       SUBSTR(destination, 1, 40) AS destination,
       error
FROM   v$archive_dest_status
WHERE  status <> 'INACTIVE'
ORDER  BY dest_id;

PROMPT
PROMPT ================= FAST RECOVERY AREA (FRA) USAGE =======================
SELECT name,
       ROUND(space_limit/1024/1024/1024, 2)                          AS limit_gb,
       ROUND(space_used /1024/1024/1024, 2)                          AS used_gb,
       ROUND(space_used * 100 / NULLIF(space_limit,0), 1)            AS pct_used
FROM   v$recovery_file_dest;

PROMPT
PROMPT -- FRA breakdown by file type:
SELECT file_type,
       percent_space_used   AS pct_used,
       percent_space_reclaimable AS pct_reclaimable,
       number_of_files      AS files
FROM   v$flash_recovery_area_usage
WHERE  number_of_files > 0
ORDER  BY percent_space_used DESC;

PROMPT
PROMPT ============= ARCHIVE LOG GENERATION (LAST 7 DAYS) ====================
SELECT TO_CHAR(completion_time, 'YYYY-MM-DD')              AS day,
       COUNT(*)                                            AS logs,
       ROUND(SUM(blocks * block_size)/1024/1024/1024, 2)   AS gb
FROM   v$archived_log
WHERE  completion_time >= TRUNC(SYSDATE) - 7
  AND  dest_id = 1
GROUP  BY TO_CHAR(completion_time, 'YYYY-MM-DD')
ORDER  BY day DESC;

PROMPT
SET FEEDBACK ON
