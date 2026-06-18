# Screenshots

This folder holds optional terminal captures used in the main README and for portfolio
presentation. Images are not required for the scripts to work — they exist purely to
show recruiters and hiring managers real, formatted output at a glance.

## Capture guidance

- Run each script against a **non-production / lab** database and capture the SQL\*Plus
  output in a clean terminal (dark theme, monospaced font, wide enough that columns are
  not wrapped).
- **Sanitize before capturing.** Confirm no real hostnames, IPs, service names,
  schema/user names, or company identifiers are visible. If needed, run against a demo
  schema so the visible names are generic (as in `sample_outputs/`).
- Save as PNG with a descriptive name matching the script, e.g.
  `tablespace_usage.png`, `blocking_sessions.png`.

## Recommended screenshots (highest portfolio signal first)

1. **`db_status.png`** — instance OPEN + ARCHIVELOG + RAC instance list. Establishes
   "this person checks availability and recoverability first."
2. **`tablespace_usage.png`** — with at least one `ALERT` row, to show the threshold
   logic working.
3. **`blocking_sessions.png`** — a blocker→waiter chain; the most recognizable "real
   incident" view to any DBA reviewer.
4. **`archive_log_status.png`** — FRA usage + archive generation; signals recoverability
   awareness.
5. **`top_sessions.png`** — heavy session + wait-event grouping; signals performance
   troubleshooting skill.

Five well-chosen, sanitized screenshots are more effective than capturing all ten.
Reference them in the README with standard markdown image links once added.
