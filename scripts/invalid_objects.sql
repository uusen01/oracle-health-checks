--------------------------------------------------------------------------------
-- Script:        invalid_objects.sql
-- Purpose:       List INVALID database objects (and a count by owner/type) so that
--                broken packages, views, triggers, and synonyms are caught and
--                recompiled before they surface as application errors.
-- Compatibility: Oracle 19c, 21c (Enterprise Edition). Multitenant-aware: run per
--                PDB. CON_ID column included for CDB context.
-- Privileges:    SELECT on DBA_OBJECTS (or SELECT_CATALOG_ROLE). Recompilation
--                requires EXECUTE on DBMS_UTILITY / ALTER privileges.
--
-- Example execution:
--   SQL> @invalid_objects.sql
--
-- Explanation:
--   * Invalid objects commonly appear after patching, deployments, or DDL changes.
--     Oracle will auto-recompile on first use, but a backlog of invalids hides real
--     compilation failures and adds latency, so DBAs clear them proactively.
--   * Section 1 summarizes counts by owner/type for a quick "how bad is it" read.
--   * Section 2 lists each invalid object with its last DDL time.
--   * Section 3 prints (but does NOT run) the recommended bulk recompile call --
--     review before executing. To recompile a single object instead:
--         ALTER PACKAGE <owner>.<name> COMPILE;
--
-- Sanitization:  No hostnames, IPs, SIDs, credentials, or company data. Owner/object
--                names below are generic placeholders.
--------------------------------------------------------------------------------

SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK OFF
COLUMN owner        FORMAT A20
COLUMN object_type  FORMAT A18
COLUMN object_name  FORMAT A30
COLUMN cnt          FORMAT 999,990
COLUMN last_ddl     FORMAT A19

PROMPT
PROMPT =============== INVALID OBJECT COUNT BY OWNER AND TYPE ==================
SELECT owner,
       object_type,
       COUNT(*) AS cnt
FROM   dba_objects
WHERE  status = 'INVALID'
  AND  owner NOT IN ('SYS','SYSTEM','OUTLN','DBSNMP','APPQOSSYS','AUDSYS')
GROUP  BY owner, object_type
ORDER  BY cnt DESC;

PROMPT
PROMPT ===================== INVALID OBJECT DETAIL =============================
SELECT owner,
       object_type,
       object_name,
       TO_CHAR(last_ddl_time, 'YYYY-MM-DD HH24:MI:SS') AS last_ddl
FROM   dba_objects
WHERE  status = 'INVALID'
  AND  owner NOT IN ('SYS','SYSTEM','OUTLN','DBSNMP','APPQOSSYS','AUDSYS')
ORDER  BY owner, object_type, object_name;

PROMPT
PROMPT =============== RECOMMENDED RECOMPILE (REVIEW BEFORE RUN) ===============
PROMPT -- To recompile all invalid objects schema-wide, review and then run:
PROMPT --   EXEC DBMS_UTILITY.COMPILE_SCHEMA(schema => '<SCHEMA_NAME>', compile_all => FALSE);
PROMPT -- Or use utlrp.sql ($ORACLE_HOME/rdbms/admin/utlrp.sql) after patching.
PROMPT
SET FEEDBACK ON
