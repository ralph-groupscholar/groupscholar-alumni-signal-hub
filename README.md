# GroupScholar Alumni Signal Hub

CLI for logging alumni updates, tracking outreach tasks, and summarizing weekly activity. Built for Group Scholar ops to keep alumni signals organized and actionable.

## Features
- Track alumni profiles with program, grad year, and location
- Log alumni updates (employment, mentorship, donation, milestone, contact)
- Create and manage outreach tasks
- Weekly update summaries for program health signals

## Tech
- Common Lisp (SBCL)
- Postmodern (PostgreSQL)

## Setup
1. Ensure SBCL and Quicklisp are installed.
2. Load dependencies (first run will download Postmodern via Quicklisp).

## Environment variables
Set these before running commands:
- `GS_ALUMNI_DB_HOST`
- `GS_ALUMNI_DB_PORT`
- `GS_ALUMNI_DB_NAME`
- `GS_ALUMNI_DB_USER`
- `GS_ALUMNI_DB_PASSWORD`
- `GS_ALUMNI_DB_SSLMODE` (default: `require`; set to `disable` to turn off SSL)

## Database
Schema and seed scripts live in `sql/`.

```bash
psql "$GS_ALUMNI_DB_NAME" -f sql/schema.sql
psql "$GS_ALUMNI_DB_NAME" -f sql/seed.sql
```

## Usage
```bash
bin/alumni-signal-hub add-alumni "Avery Chen" avery.chen@example.org "STEM Scholars" 2022 "Chicago, IL"

bin/alumni-signal-hub add-update avery.chen@example.org employment "Joined BlueRiver Labs as a data analyst" "LinkedIn" 2025-12-15

bin/alumni-signal-hub list-updates --since 2025-11-01 --limit 10

bin/alumni-signal-hub weekly-summary --weeks 8

bin/alumni-signal-hub add-task avery.chen@example.org "Invite to mentor circle" 2026-02-20 "Send mentor circle invite + RSVP form"

bin/alumni-signal-hub list-tasks --status open --limit 10

bin/alumni-signal-hub complete-task 12
```

## Testing
```bash
sbcl --non-interactive --load tests/run.lisp --eval '(quit)'
```
