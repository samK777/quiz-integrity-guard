# Progress Log

## 2026-12-28 — Phase 0 deployment and database preflight

- Confirmed repository identity: `main` at `280c8d4`, correct GitHub remote. No code or production data changes.
- Preserved pre-existing Render URL change and all existing untracked files.
- Made one permitted GET to the configured Render `/api/health`: HTTP 429 with `x-render-routing: hibernate-rate-limited`; backend and DB health remain unverified. No retry.
- Inspected all four checked-in SQL migrations. Identified missing baseline DDL for `quizzes`, `questions`, `attempts`, `answers`, and `violations`; no migration ledger and no production applied-version evidence.
- Read-only metadata checks against the local isolated `quiz_integrity_guard_test` confirmed the local test schema only; production was not contacted.
- Diagnosed first test run: sandbox blocked PostgreSQL loopback connections and ephemeral HTTP binds (`EPERM`). Confirmed test name guard, loopback host, test-mode `DATABASE_URL` exclusion, and test fixture cleanup.
- Re-ran `npm test` against the local test DB with required local permissions: **27 passed, 0 failed**. No migrations ran.
- Added deployment, schema, test setup and security gap records. Recorded mandatory teacher approval for every descriptive AI evaluation during the pilot; objective grading remains deterministic and selective auto-publication stays disabled.

### Next

Implement a canonical fresh-install schema/bootstrap and schema parity checks for disposable local/test databases only. Do not connect to or migrate production. First establish how the new bootstrap coexists with the existing one-shot 001–004 scripts so a fresh DB can be created once without duplicate table/column errors. Keep the Express API, portal, and Socket.IO behavior unchanged.

## 2026-12-28 — Phase 1 canonical schema and test parity

- Rechecked repository identity, branch and working tree; preserved the Render URL edit and all pre-existing untracked files.
- Inspected every checked-in migration, backend SQL call site, controller transaction, auth middleware and database integration test. Captured schema-only metadata from the local isolated `quiz_integrity_guard_test` DB; no production connection.
- Created the canonical full bootstrap from that local schema snapshot plus a `schema_migrations` marker (`bootstrap-v1`). Legacy migrations 001–004 remain unchanged and are not rerun by bootstrap.
- Added strict loopback/test-name guard, create/bootstrap/check utilities and catalog parity for tables, columns, constraints, indexes, defaults and nullability. Existing unmarked DBs are refused; no auto-repair.
- Created new database `qig_phase1_fresh_20261228_test` only after verifying a loopback PostgreSQL server and absent test-named target. Bootstrap and parity passed. Second bootstrap was a no-op with parity pass; create retry refused existing target.
- The first guarded create correctly stopped on PostgreSQL’s CIDR-form server address (`127.0.0.1/32`); a read-only metadata check confirmed loopback and the guard was updated to parse the CIDR. First parity run exposed catalog rendering differences after `pg_dump` replay and PostgreSQL 18 not-null catalog entries; normalization was tightened and nullability is checked once as a column property. A first full run also caught the same CIDR formatting in the new integration assertion; that test was corrected before the final passing run.
- Test suite: `TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm test` — **33 passed, 0 failed, 0 skipped**. This includes the original 27 tests and six schema tests. `db:check:test` passed: 14 tables, 77 columns, 54 constraints, 39 indexes.
- No dependencies changed. No production access, migration, deployment, staging, commit, or push.

### Remaining

- Production schema/version evidence remains unavailable by design; do not claim compatibility.
- Existing production/legacy databases have no verified `bootstrap-v1` marker and are intentionally rejected by the new bootstrap. A separate, owner-approved metadata-only comparison and adoption/migration plan is needed before any production change.
- Existing one-shot migrations 001–004 remain historical and have no general migration runner.
- Next task: review Phase 1 diffs and, if approved, design an additive versioned migration/adoption procedure for an existing non-production staging DB. Do not apply to production.
