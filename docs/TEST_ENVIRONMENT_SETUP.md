# Test Environment Setup

## Safety requirements

Run backend tests only against a disposable local PostgreSQL database. `backend/config/db.js` switches to test configuration when `NODE_ENV=test`, requires a database name containing a `test` segment, rejects production-like names, and ignores `DATABASE_URL`. The schema utilities require explicit `TEST_DB_HOST` and `TEST_DB_NAME`, accept only loopback hosts, verify the PostgreSQL server address, and never reset an existing DB. Keep credentials and JWT values private.

## Fresh disposable database

Use a new name that does not already exist. The commands below show the Phase 1 target that was created and verified locally:

```sh
cd /Users/samriddhikapoor/Desktop/quiz-integrity-guard-github/backend
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:create:test
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:bootstrap:test
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:check:test
TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm test
```

`db:create:test` refuses an existing database; do not delete/recreate it to rerun tests. For another clean run, choose a different unused name with `_test`. Bootstrap refuses any untracked public objects, wraps DDL and ledger insertion in a transaction, and on repeat only checks parity. The checker is read-only. Full setup details and environment variable names are in [`DATABASE_BOOTSTRAP.md`](DATABASE_BOOTSTRAP.md).

## Tests and result

Phase 1 initialized the database from `backend/db/schema/bootstrap.sql`. `npm test` ran **33 tests: 33 passed, 0 failed, 0 skipped**. This includes the previous 27 behavior tests, five schema contract/safety unit tests and one fresh database parity integration test. The database used was `qig_phase1_fresh_20261228_test`. `db:check:test` passed with 14 tables, 77 columns, 54 constraints and 39 indexes. A repeated bootstrap verified the ledger and did not apply DDL. A create attempt against the already-existing target was refused.

The earlier Phase 0 run had 8 `EPERM` setup failures because the sandbox denied loopback PostgreSQL and HTTP binds; with local loopback access to the explicitly test-named DB, all integration tests ran. One batch integration test emits an expected simulated SQL failure log and passes its rollback assertion.

No production DB was used. Passing these checks does not verify production schema parity.
