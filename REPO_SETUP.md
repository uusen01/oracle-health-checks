# Repository Setup Guide (publishing checklist)

> This file is for you, Usen — it is NOT part of the portfolio content. After you have
> set the GitHub topics and confirmed everything looks right, you can delete it (or keep
> it private). It explains where every file belongs, the topics to add, the screenshots
> to capture, and the exact steps to publish `oracle-health-checks`.

---

## 1. Where every file belongs

```
oracle-health-checks/                       <- repository root
├── README.md                               <- main landing page (the storefront)
├── LICENSE                                  <- MIT license, root of repo (GitHub detects it)
├── .gitignore                              <- keeps logs/credentials out of git
├── REPO_SETUP.md                            <- THIS file (delete before/after publishing)
│
├── scripts/                                 <- all 10 executable SQL scripts
│   ├── db_status.sql
│   ├── archive_log_status.sql
│   ├── tablespace_usage.sql
│   ├── temp_usage.sql
│   ├── database_size.sql
│   ├── invalid_objects.sql
│   ├── failed_jobs.sql
│   ├── session_count.sql
│   ├── blocking_sessions.sql
│   └── top_sessions.sql
│
├── sample_outputs/                          <- one fictional, sanitized sample per script
│   ├── db_status_sample.txt
│   ├── archive_log_status_sample.txt
│   ├── tablespace_usage_sample.txt
│   ├── temp_usage_sample.txt
│   ├── database_size_sample.txt
│   ├── invalid_objects_sample.txt
│   ├── failed_jobs_sample.txt
│   ├── session_count_sample.txt
│   ├── blocking_sessions_sample.txt
│   └── top_sessions_sample.txt
│
├── docs/                                    <- the written procedures
│   ├── Daily Health Check Procedure.md
│   ├── How to Use Scripts.md
│   └── Troubleshooting Guide.md
│
└── screenshots/                             <- optional terminal captures (+ its README)
    └── README.md
```

Rationale: `README.md` and `LICENSE` must be at the repo root for GitHub to render and
detect them. Executable scripts live under `scripts/` so the root stays clean. Sample
text outputs are separated from scripts so a reviewer can read results without opening
SQL. Docs are markdown so they render directly on GitHub.

---

## 2. GitHub topics (add these to the repo)

Settings shown via the ⚙️ next to **About** on the repo page → Topics. These drive
discoverability in GitHub/recruiter search:

```
oracle
oracle-database
dba
database-administration
oracle-19c
oracle-21c
sql
plsql
sqlplus
health-check
monitoring
performance-tuning
rman
rac
database-engineering
```

Also set the **About** description to something like:
> *Read-only SQL\*Plus health-check scripts for Oracle 19c/21c — availability,
> recoverability, space, and performance. Sanitized, RAC- and multitenant-aware.*

---

## 3. Screenshots to capture (optional but high-impact)

Capture from a lab/demo database, sanitized, dark terminal. Priority order:

1. `db_status.png` — OPEN + ARCHIVELOG + RAC instances
2. `tablespace_usage.png` — showing an `ALERT` row
3. `blocking_sessions.png` — a blocker→waiter chain
4. `archive_log_status.png` — FRA usage + daily archive volume
5. `top_sessions.png` — heavy session + wait-event grouping

See `screenshots/README.md` for capture/sanitization detail. Five is plenty.

---

## 4. Publishing steps

```bash
cd oracle-health-checks
git init
git add .
git commit -m "Oracle health-check scripts, sample outputs, and docs (19c/21c)"
git branch -M main
git remote add origin https://github.com/uusen01/oracle-health-checks.git
git push -u origin main
```

Then on github.com/uusen01/oracle-health-checks:
1. Add the **topics** from section 2.
2. Set the **About** description.
3. Confirm `LICENSE` is detected (shows "MIT" in the sidebar).
4. (Optional) add screenshots and reference them in the README.
5. **Pin** the repo on your profile so it appears first.
6. Fix the profile README "Featured" links to point here (clickable markdown).

---

## 5. Final sanitization pass before pushing

- [ ] No real hostnames, IPs, SIDs, or service names anywhere (scripts use placeholders;
      sample data is fictional).
- [ ] No credentials, no `tnsnames.ora`/`login.sql` committed (covered by `.gitignore`).
- [ ] No USPS / AT&T / GM / employer identifiers in any file.
- [ ] Sample outputs are clearly fictional and labeled as such in the README disclaimer.
- [ ] Delete this `REPO_SETUP.md` if you don't want it public.
