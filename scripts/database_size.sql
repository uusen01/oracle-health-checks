--------------------------------------------------------------------------------
-- Script:        database_size.sql
-- Purpose:       Report the overall footprint of the database -- total allocated
--                size, used vs free, and a breakdown by segment type/tablespace --
--                for capacity planning and growth trending.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). Multitenant-aware: run in a
--                PDB for that PDB's footprint, or in CDB root for CDB$ROOT.
-- Privileges:    SELECT on DBA_DATA_FILES, DBA_TEMP_FILES, V$LOG, DBA_FREE_SPACE,
--                DBA_SEGMENTS (or SELECT_CATALOG_ROLE).
--
-- Example execution:
--   SQL> @database_size.sql
--
-- Explanation:
--   * The summary totals datafiles, tempfiles, and online redo so you get the true
--     on-disk footprint, then subtracts free space to show allocated-but-used size.
--   * The per-tablespace breakdown highlights which tablespaces dominate the
--     footprint -- useful when deciding where archiving/partitioning would help.
--   * Capture this daily/weekly to build a growth trend; a steady climb informs
--     when to add storage before space becomes an incident.
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN component       FORMAT A24
COLUMN size_gb         FORMAT 999,990.00
COLUMN tablespace_name FORMAT A24
COLUMN used_gb         FORMAT 999,990.00
COLUMN free_gb         FORMAT 999,990.00
COLUMN pct_of_db       FORMAT 990.0

PROMPT
PROMPT ========================= DATABASE SIZE SUMMARY =========================
SELECT 'Datafiles (permanent)' AS component,
       ROUND(SUM(bytes)/1024/1024/1024, 2) AS size_gb
FROM   dba_data_files
UNION ALL
SELECT 'Tempfiles',
       ROUND(NVL(SUM(bytes),0)/1024/1024/1024, 2)
FROM   dba_temp_files
UNION ALL
SELECT 'Online redo logs',
       ROUND(SUM(bytes)/1024/1024/1024, 2)
FROM   v$log
UNION ALL
SELECT 'Free space (in datafiles)',
       ROUND(NVL(SUM(bytes),0)/1024/1024/1024, 2)
FROM   dba_free_space;

PROMPT
PROMPT =================== USED SPACE BY TABLESPACE (SEGMENTS) =================
SELECT tablespace_name,
       ROUND(SUM(bytes)/1024/1024/1024, 2)                       AS used_gb,
       ROUND(SUM(bytes) * 100 /
             SUM(SUM(bytes)) OVER (), 1)                          AS pct_of_db
FROM   dba_segments
GROUP  BY tablespace_name
ORDER  BY used_gb DESC;

PROMPT
PROMPT ===================== TOP 10 LARGEST SEGMENTS ==========================
COLUMN owner        FORMAT A18
COLUMN segment_name FORMAT A28
COLUMN segment_type FORMAT A14
SELECT * FROM (
    SELECT owner,
           segment_name,
           segment_type,
           ROUND(bytes/1024/1024/1024, 2) AS size_gb
    FROM   dba_segments
    ORDER  BY bytes DESC
)
WHERE ROWNUM <= 10;

PROMPT
SET FEEDBACK ON
