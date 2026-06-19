<p align="center">
  <img src="screenshots/oracle-health-checks-banner.png" width="100%">
</p>

# Oracle Health Checks

A curated set of **read-only SQL\*Plus scripts** for the daily operational health
checking of Oracle databases — availability, recoverability, space, and performance —
built and used by a Senior Oracle DBA supporting production enterprise systems.

The scripts are deliberately dependency-free: plain SQL\*Plus (or SQLcl), no installed
objects, no third-party tooling. Drop them on any host with an Oracle client and a
read-only monitoring account and you have a consistent morning health-check routine in
minutes.

---

## Purpose

Most production incidents announce themselves hours in advance — a tablespace nearing
its ceiling, a Fast Recovery Area filling up, a batch job quietly failing, a session
holding a lock. This repository turns those early signals into a **repeatable 10–15
minute daily pass** so problems are caught and fixed before users or applications feel
them.

Each script answers one operational question, prints clean fixed-width output suitable
for spooling, and (where an action might be needed) includes the remediation as a
**commented template** rather than executing anything. The companion docs turn the
scripts into a documented procedure with troubleshooting playbooks.

---

## Supported versions

| Oracle version | Status |
|---|---|
| Oracle Database **19c** Enterprise Edition | ✅ Supported |
| Oracle Database **21c** Enterprise Edition | ✅ Supported |

The scripts use V$/GV$ and DBA data-dictionary views that are stable across 19c and 21c,
and are **RAC-aware** (GV$ views return one row per instance) and **multitenant-aware**
(run inside a PDB for that PDB, or in `CDB$ROOT` for the root container). They will
generally run on 12c/18c as well, but 19c and 21c are the tested targets.

---

## ⚠️ Disclaimer — sanitized & generic by design

All scripts, sample outputs, and documentation in this repository are **fully sanitized
and generic**. They contain **no** real hostnames, IP addresses, SIDs, service names,
credentials, schema contents, or employer/company data of any kind. Every value shown
in the `sample_outputs/` folder is **fictional**, generated purely to illustrate what a
report looks like and how to interpret it.

These are reference scripts for portfolio and educational use. Review and test any
script in a non-production environment, and apply any commented action step under your
own change-control process, before using it against a production database.

---

## Script index

| Script | What it answers | Key views |
|---|---|---|
| [`db_status.sql`](scripts/db_status.sql) | Is the instance OPEN, in the right role/mode, in ARCHIVELOG, and how long has it been up? | `V$INSTANCE`, `V$DATABASE`, `GV$INSTANCE` |
| [`archive_log_status.sql`](scripts/archive_log_status.sql) | Is archiving healthy and is the FRA at risk of filling (ORA-00257)? | `V$DATABASE`, `V$ARCHIVE_DEST_STATUS`, `V$RECOVERY_FILE_DEST`, `V$ARCHIVED_LOG` |
| [`tablespace_usage.sql`](scripts/tablespace_usage.sql) | Which permanent tablespaces are nearing their autoextend ceiling? | `DBA_DATA_FILES`, `DBA_FREE_SPACE` |
| [`temp_usage.sql`](scripts/temp_usage.sql) | Is TEMP under pressure, and which session/SQL is consuming it? | `V$TEMP_SPACE_HEADER`, `GV$SORT_USAGE`, `GV$SESSION` |
| [`database_size.sql`](scripts/database_size.sql) | What is the total footprint and where is the growth? | `DBA_DATA_FILES`, `DBA_SEGMENTS`, `V$LOG` |
| [`invalid_objects.sql`](scripts/invalid_objects.sql) | Are there invalid objects (e.g., after a deploy/patch) to recompile? | `DBA_OBJECTS` |
| [`failed_jobs.sql`](scripts/failed_jobs.sql) | Did any scheduled jobs fail or break? | `DBA_SCHEDULER_JOB_RUN_DETAILS`, `DBA_SCHEDULER_JOBS`, `DBA_JOBS` |
| [`session_count.sql`](scripts/session_count.sql) | How close are we to session/process limits; any pool leak? | `GV$RESOURCE_LIMIT`, `GV$SESSION` |
| [`blocking_sessions.sql`](scripts/blocking_sessions.sql) | Is anything blocked, by whom, on which object? | `GV$SESSION`, `GV$LOCKED_OBJECT`, `DBA_OBJECTS` |
| [`top_sessions.sql`](scripts/top_sessions.sql) | Which active sessions are heaviest right now and on what wait? | `GV$SESSION`, `GV$SESS_IO`, `GV$SQL` |

A sanitized, annotated sample run of every script lives in
[`sample_outputs/`](sample_outputs/).

---

## Usage

**Prerequisites:** an Oracle client (SQL\*Plus or SQLcl) and a database account with
`SELECT_CATALOG_ROLE` (or explicit SELECT on the views above). A dedicated read-only
monitoring account is recommended; do not run routine checks as `SYS`.

**Connect and run a single script:**

```
sqlplus monitor_user@//your_host:1521/your_service
SQL> @scripts/db_status.sql
```

**Run the whole set and spool a log** (create a small driver that calls each script in
the order of the daily procedure):

```
sqlplus -s monitor_user@DEMO_TNS @run_all.sql
```

**Tunable thresholds** are exposed as `DEFINE`s at the top of the relevant scripts:

| Script | Parameter | Default |
|---|---|---|
| `tablespace_usage.sql` | `warn_threshold` | `85` (% of max) |
| `failed_jobs.sql` | `lookback_days` | `7` |

Full instructions — including RAC/multitenant notes and a ready-to-adapt driver script —
are in [`docs/How to Use Scripts.md`](docs/How%20to%20Use%20Scripts.md).

---

## Sample output

Example from `tablespace_usage.sql` (fictional data):

```
===================== PERMANENT TABLESPACE USAGE ========================

TABLESPACE_NAME           ALLOC_GB      USED_GB      FREE_GB       MAX_GB PCT_USED_ALLOC PCT_USED_OF_MAX STATUS_F
---------------------- ----------- ------------ ------------ ------------ -------------- --------------- --------
APP_DATA                    120.00       111.40         8.60       128.00           92.8            87.0 ALERT
APP_INDEX                    64.00        49.20        14.80        96.00           76.9            51.3 OK
USERS                        10.00         3.10         6.90        32.00           31.0             9.7 OK
```

Example from `blocking_sessions.sql` (fictional data):

```
===================== BLOCKER -> WAITER CHAINS ==========================

WAITER             WAITER_USER      BLOCKER            BLOCKER_USER     WAIT_EVENT                   WAIT_SECS
------------------ ---------------- ------------------ ---------------- ---------------------------- ---------
1:418,2207         APP_USER         1:330,1145         BATCH_USER       enq: TX - row lock contention      742
```

Each file in [`sample_outputs/`](sample_outputs/) ends with a short **"Read:"** note
explaining what a DBA should conclude and do next.

---

## Documentation

| Doc | Contents |
|---|---|
| [Daily Health Check Procedure](docs/Daily%20Health%20Check%20Procedure.md) | The ordered 10-step morning routine, with "good vs red flag" for each check |
| [How to Use Scripts](docs/How%20to%20Use%20Scripts.md) | Prerequisites, connecting, running individually or as a set, RAC/PDB notes |
| [Troubleshooting Guide](docs/Troubleshooting%20Guide.md) | Symptom → cause → fix for the eight most common issues these checks surface |

---

## Repository structure

```
oracle-health-checks/
├── README.md
├── LICENSE
├── .gitignore
├── scripts/             # the 10 read-only SQL health-check scripts
├── sample_outputs/      # fictional, sanitized example output for each script
├── docs/                # procedure, usage, and troubleshooting guides
└── screenshots/         # (optional) terminal captures for the README/portfolio
```

---

## Future enhancements

- **`run_all.sql` driver + shell/PowerShell wrapper** that spools a timestamped report
  and emails it, with cron / Task Scheduler examples.
- **AWR/ASH performance pack** — top SQL by elapsed time, wait-event trend, and a
  segment-growth trend report for capacity planning.
- **HTML report output** — render the daily run as a single styled HTML page for sharing
  with application teams and management.
- **Data Guard health check** — apply lag, transport lag, and gap detection for standby
  environments.
- **Threshold config file** — externalize all warning thresholds into one file instead
  of per-script `DEFINE`s.
- **CI lint** — a lightweight GitHub Action that syntax-checks the SQL on each commit.

---

## License

Released under the [MIT License](LICENSE) — free to use, adapt, and share with
attribution.
