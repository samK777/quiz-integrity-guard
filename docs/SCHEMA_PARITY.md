# Schema Parity

## Contract

`backend/db/schema/expected-schema.json` is the expected catalog contract for `bootstrap-v1`. It records the 14 tables (13 application tables plus `schema_migrations`), all 77 columns with PostgreSQL types/nullability/default expressions, 54 primary/unique/foreign-key/check constraints, and 39 indexes observed in the canonical snapshot.

`backend/scripts/schema-contract.js` reads public-schema catalog metadata and compares exact object sets and definitions. It detects missing and unexpected tables, columns, constraints and indexes, plus changed types, nullability, defaults, constraint definitions and index definitions. Nullability is checked as a column property; PostgreSQL’s generated not-null catalog entries are excluded from the separate constraint comparison. Whitespace, public schema qualification, and redundant varchar/text casts in CHECK deparse output are normalized.

The checker also requires exactly the fresh bootstrap marker `bootstrap-v1`. It does not mark a database as migrated. Existing databases with no ledger are not automatically adopted.

## Commands and behavior

- `npm run db:create:test`: safe fresh database creation only; explicit loopback host, test-named DB, fail if it already exists.
- `npm run db:bootstrap:test`: initializes only an empty public schema; transaction and advisory lock; repeated run verifies and performs no DDL.
- `npm run db:check:test`: read-only catalog comparison.
- `npm test`: includes schema contract/safety unit tests and a live schema parity integration test. Set explicit `TEST_DB_HOST=127.0.0.1` and a disposable `TEST_DB_NAME` before running.

Parity failures are diagnostic only. There is no auto-repair or migration-on-connect behavior. Resolve discrepancies by inspecting a disposable environment and updating the canonical contract only with evidence.

## Verification evidence

Phase 1 created `qig_phase1_fresh_20261228_test` from a previously absent local database name, bootstrapped it, and ran parity successfully. A repeated bootstrap passed parity and made no schema changes. A repeated create attempt refused because the target existed. Unit tests intentionally removed expected table/column/index/constraint entries from a separate in-memory actual-schema fixture; the checker reported each missing object and an unexpected table. Unsafe remote hosts, non-test names, production-like names, invalid ports and `DATABASE_URL` reliance were tested.

## Known limitations

- The contract proves parity with the canonical **local test snapshot**, not production. Production was not connected to or inspected.
- The app’s historical base schema was not preserved as SQL. The new snapshot is sourced from the existing local test DB (schema-only) and current code; whether production has additional historical objects is unknown.
- `pg_get_constraintdef` and `pg_get_indexdef` are PostgreSQL-rendered text. Normalization covers known harmless search-path/cast differences, but major PostgreSQL version changes may require review.
- The checker covers public tables/partitioned tables, their columns, constraints and indexes. It does not certify grants, row-level security, triggers, functions, views, extensions, table storage parameters, data contents or performance.
- No migration runner for existing databases is included. The one-shot legacy migrations remain unchanged and are not automatically replayed.

## Safe remediation

Keep the failed report. Inspect target metadata through an approved read-only path and compare it with the expected contract. Reproduce in a new disposable database. Correct a schema only through a reviewed additive migration with staging tests; do not let the parity checker change objects. Any production comparison or migration needs separate owner authorization.
