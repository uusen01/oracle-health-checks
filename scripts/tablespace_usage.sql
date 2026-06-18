--------------------------------------------------------------------------------
-- Script:        tablespace_usage.sql
-- Purpose:       Report permanent tablespace space usage, accounting for autoextend
--                headroom, and flag tablespaces above a warning threshold so space
--                pressure is caught before it causes an ORA-01653/ORA-01654.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). Multitenant-aware: run inside
--                a PDB for that PDB's tablespaces, or in the CDB root for CDB$ROOT.
-- Privileges:    SELECT on DBA_DATA_FILES, DBA_FREE_SPACE, DBA_TABLESPACES.
--
-- Example execution:
--   SQL> @tablespace_usage.sql
--   -- Adjust the warning threshold below (default 85%) to taste.
--
-- Explanation:
--   * "Used" space is derived from allocated bytes minus current free bytes.
--   * "Max" space uses MAXBYTES where autoextend is ON, so PCT_USED_OF_MAX reflects
--     the real ceiling a tablespace can grow to -- not just its current allocation.
--   * Tablespaces at or above the threshold are flagged ALERT; this is the column a
--     DBA scans first each morning.
--   * Only permanent tablespaces are shown here; TEMP is covered by temp_usage.sql.
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data. Tablespace
--                names below are generic Oracle defaults / placeholders.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN tablespace_name   FORMAT A22
COLUMN status_flag       FORMAT A8
COLUMN alloc_gb          FORMAT 999,990.00
COLUMN used_gb           FORMAT 999,990.00
COLUMN free_gb           FORMAT 999,990.00
COLUMN max_gb            FORMAT 999,990.00
COLUMN pct_used_alloc    FORMAT 990.0
COLUMN pct_used_of_max   FORMAT 990.0

DEFINE warn_threshold = 85

PROMPT
PROMPT ===================== PERMANENT TABLESPACE USAGE ========================
WITH files AS (
    SELECT tablespace_name,
           SUM(bytes)                                       AS alloc_bytes,
           SUM(DECODE(autoextensible, 'YES', maxbytes, bytes)) AS max_bytes
    FROM   dba_data_files
    GROUP  BY tablespace_name
),
fre AS (
    SELECT tablespace_name,
           SUM(bytes) AS free_bytes
    FROM   dba_free_space
    GROUP  BY tablespace_name
)
SELECT f.tablespace_name,
       ROUND(f.alloc_bytes              / 1024/1024/1024, 2) AS alloc_gb,
       ROUND((f.alloc_bytes - NVL(fr.free_bytes,0)) / 1024/1024/1024, 2) AS used_gb,
       ROUND(NVL(fr.free_bytes,0)       / 1024/1024/1024, 2) AS free_gb,
       ROUND(f.max_bytes                / 1024/1024/1024, 2) AS max_gb,
       ROUND((f.alloc_bytes - NVL(fr.free_bytes,0)) * 100 / f.alloc_bytes, 1) AS pct_used_alloc,
       ROUND((f.alloc_bytes - NVL(fr.free_bytes,0)) * 100 / f.max_bytes,   1) AS pct_used_of_max,
       CASE WHEN (f.alloc_bytes - NVL(fr.free_bytes,0)) * 100 / f.max_bytes >= &warn_threshold
            THEN 'ALERT' ELSE 'OK' END AS status_flag
FROM   files f
JOIN   fre   fr ON fr.tablespace_name = f.tablespace_name
ORDER  BY pct_used_of_max DESC;

PROMPT
PROMPT (status_flag = ALERT means PCT_USED_OF_MAX >= &warn_threshold%)
PROMPT
SET FEEDBACK ON
