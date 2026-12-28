# Database Bootstrap

## Scope and safety

`backend/db/schema/bootstrap.sql` is a complete fresh-install schema snapshot for disposable local/test databases. It was derived from schema-only metadata of the local `quiz_integrity_guard_test` database and checked against current backend SQL and migrations. It includes the latest schema represented by migrations 001–004 plus `schema_migrations` version `bootstrap-v1`. It does not run 001–004.

Use the guarded npm utilities below. They require an explicit loopback host and a database name containing a `test` segment, reject production-like names, never read `DATABASE_URL`, verify PostgreSQL reports a loopback server address, and refuse to create a database that already exists. Bootstrap refuses a target with public objects but no verified marker. It never drops or resets anything.

## Environment variable names

- Required for these schema utilities: `TEST_DB_HOST`, `TEST_DB_NAME`.
- Optional: `TEST_DB_PORT` (defaults to 5432), `TEST_DB_USER`, `TEST_DB_PASSWORD`. If the test-specific user/password are omitted, the utility can use local `DB_USER` and `DB_PASSWORD`; it still connects only to the explicit loopback host and test-named database.
- The existing backend test connection also uses `NODE_ENV=test`, `TEST_DB_*`, and fallback `DB_*` values as defined in `backend/config/db.js`. A local `JWT_SECRET` is needed by integration tests.
- `DATABASE_URL` is intentionally ignored by the schema utility and backend test-mode pool. Never put credential values in commands or documentation.

## Create and initialize a fresh local database

Choose a new database name; do not reuse an existing one. Example commands (the name below was used successfully for Phase 1):

```sh
cd /Users/samriddhikapoor/Desktop/quiz-integrity-guard-github/backend
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:create:test
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:bootstrap:test
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:check:test
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm test
```

`db:create:test` connects to the local PostgreSQL maintenance database `postgres`, verifies its server address is loopback, checks that the requested target does not exist, then creates it. If the target exists, the command fails without changing it.

`db:bootstrap:test` runs the canonical SQL in a transaction. On success it records `bootstrap-v1`. A second call verifies parity and exits without applying DDL. If initialization errors, the transaction rolls back.

`db:check:test` is read-only. It reports missing/unexpected tables, columns, constraints, indexes, definition differences, or a missing/unknown ledger version. It never applies repairs.

## Existing databases

The new bootstrap does not adopt an existing legacy DB automatically. Existing schema without the new ledger is considered unverified, even if it appears to match. Stop and compare approved schema metadata before planning any adoption or incremental migration. Never run this bootstrap against production. The historical 001–004 scripts are not a replacement for a verified production migration plan.

## Verification and safe remediation

For a parity error, review the named object and compare the checked-in bootstrap, contract and target catalog. Preserve a read-only schema report. Recreate a fresh disposable test DB with a new unique test name if needed. Do not issue ad hoc `ALTER`, `DROP`, or migration commands against an existing database as automatic remediation. Production work requires a separately approved change plan and verified backup/restore path.
