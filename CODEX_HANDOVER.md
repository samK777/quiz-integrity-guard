# Quiz Integrity Guard — Codex Handover

## Audit state

- Verified repository: `/Users/samriddhikapoor/Desktop/quiz-integrity-guard-github`
- Remote: `https://github.com/samK777/quiz-integrity-guard.git`
- Branch and HEAD: `main`, `280c8d4` (`Add production DATABASE_URL support`)
- Audit scope: read-only source/configuration inspection plus requested checks. No application code, database schema, or existing user files were changed.
- Detailed findings: [`docs/PROJECT_AUDIT.md`](docs/PROJECT_AUDIT.md), [`docs/TECHNICAL_ARCHITECTURE.md`](docs/TECHNICAL_ARCHITECTURE.md), [`docs/DEPLOYMENT_PREFLIGHT.md`](docs/DEPLOYMENT_PREFLIGHT.md), [`docs/DATABASE_SCHEMA_INVENTORY.md`](docs/DATABASE_SCHEMA_INVENTORY.md), [`docs/TEST_ENVIRONMENT_SETUP.md`](docs/TEST_ENVIRONMENT_SETUP.md), and [`docs/SECURITY_GAPS.md`](docs/SECURITY_GAPS.md).
- Phase 0/1 notes: [`docs/PROGRESS_LOG.md`](docs/PROGRESS_LOG.md), [`docs/DATABASE_SCHEMA_INVENTORY.md`](docs/DATABASE_SCHEMA_INVENTORY.md), [`docs/DATABASE_BOOTSTRAP.md`](docs/DATABASE_BOOTSTRAP.md), and [`docs/SCHEMA_PARITY.md`](docs/SCHEMA_PARITY.md).
- Proposed product sequence: [`docs/IMPLEMENTATION_ROADMAP.md`](docs/IMPLEMENTATION_ROADMAP.md).

## Existing working tree state preserved

At audit start, `portal/backend-config.js` was modified to use `https://quiz-integrity-guard.onrender.com`; it remains untouched. Existing untracked `.agents/`, `.vscode/`, reports, backup files, generated images, Firebase configs, and other untracked items were inspected as repository context and preserved. No staging, commit, push, cleanup, or destructive Git operation was performed.

## Current architecture

The product is a static HTML/CSS/JavaScript portal, a Chrome Manifest V3 extension, and a Node.js CommonJS backend using Express 5, `pg` and PostgreSQL, bcrypt/JWT, and Socket.IO. PostgreSQL is the authoritative store for accounts, quizzes, attempts, answers, violations, and additive batch/invitation features. Firebase artifacts remain in older portal pages and deployment configuration; the current main portal and backend API use the PostgreSQL backend.

## Features observed in source

Student registration/login and role checks; teacher quiz creation and question entry; timed student attempts and server-side objective scoring; violation reporting with third-violation auto-submit; teacher monitoring/detail APIs and Socket.IO events; batch membership, invite links, teacher-reviewed join requests, and batch-targeted quiz invitations. These are source-level findings; all 27 current automated tests passed against the isolated local test database. Production behavior remains unverified. Email delivery, AI quiz generation/grading, protected-question similarity service, and production-grade operational infrastructure were not found in the inspected implementation.

## Phase 1 database implementation

- Added `backend/db/schema/bootstrap.sql`, a complete current application schema snapshot based on schema-only metadata from local `quiz_integrity_guard_test`; adds `schema_migrations` version `bootstrap-v1`. It is for fresh disposable databases only.
- Added `backend/db/schema/expected-schema.json`, `backend/scripts/schema-contract.js`, and `backend/scripts/schema-tool.js`. Tools require explicit loopback `TEST_DB_HOST` plus a test-named `TEST_DB_NAME`, ignore `DATABASE_URL`, refuse existing DB creation, refuse unmarked non-empty DB bootstrap, and never auto-repair parity differences.
- Added npm scripts `db:create:test`, `db:bootstrap:test`, and `db:check:test`; no dependencies were changed. Legacy migrations 001–004 were not modified or executed.
- Created only the previously absent local test DB `qig_phase1_fresh_20261228_test`; bootstrap and parity passed. A repeated bootstrap did no DDL; create retry correctly refused the existing DB.
- Files/docs updated: `backend/package.json`, `backend/db/schema/bootstrap.sql`, `backend/db/schema/expected-schema.json`, `backend/scripts/schema-contract.js`, `backend/scripts/schema-tool.js`, `backend/test/schema-contract.test.js`, `backend/test/schema-parity.integration.test.js`, `docs/DATABASE_SCHEMA_INVENTORY.md`, `docs/DATABASE_BOOTSTRAP.md`, `docs/SCHEMA_PARITY.md`, `docs/TEST_ENVIRONMENT_SETUP.md`, `docs/PROGRESS_LOG.md`, `CODEX_HANDOVER.md`.

## Tests and checks

- Phase 1 command: `TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm test` from `backend/`: **33 passed, 0 failed, 0 skipped** (27 existing + 6 schema tests).
- `TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm run db:check:test`: passed (14 tables, 77 columns, 54 constraints, 39 indexes).
- Repeated `db:bootstrap:test`: parity passed and no schema changes; `db:create:test` against the existing target refused without changes.
- Initial Phase 0 sandbox test attempt was 19/27 because sandbox denied loopback PostgreSQL/HTTP binds with `EPERM`; the complete suite later passed with local access to the test DB. One expected simulated transaction failure is logged by a passing batch rollback test.
- `node --check portal/app.js && node --check background.js && node --check content.js && python3 -m json.tool manifest.json >/dev/null && git diff --check`: passed (exit 0).
- No build artifact was produced; the portal `build` script is only an echo, and the backend has no build step.

## Database and migration status

Canonical local fresh schema contains 13 application tables plus `schema_migrations`; details and all column/constraint/index definitions are in `docs/DATABASE_SCHEMA_INVENTORY.md`. `bootstrap-v1` is recorded on the newly created isolated test DB. The bootstrap snapshot comes from local schema-only metadata and code/migration review, not production. Legacy migrations 001–004 remain unchanged; production schema/version state is unverified. Existing unmarked DBs are refused by bootstrap. Do not apply migration files to production based on this audit.

## Environment and external services

Names documented in `backend/.env.example`: `PORT`, database host/port/user/password/name or production `DATABASE_URL`, test database settings, `JWT_SECRET`, `JWT_EXPIRES_IN`, `NODE_ENV`, test-student settings, `CORS_ORIGIN`, and `CHROME_EXTENSION_ID`. No values are reproduced here. Render and Firebase are referenced in source/configuration; live service health, deployment pipeline, database target, and credentials were not verified.

## Security and known risks

- Core quiz, attempt, answer, and violation tables have no complete baseline migration in this repository.
- Authenticated teachers operate under a shared-teacher model; ownership is not stored for quizzes/batches. This may be intentional for this prototype but is weak isolation for multi-tenant use.
- Login has no visible rate limiting; monitoring/violation events depend on application process memory for Socket.IO broadcast, without durable queue/replay.
- Browser integrity events are client-reported and can be spoofed or missed; they are signals, not proof.
- Legacy Firebase pages/configurations and unused dependency increase confusion; inspect before removing.
- CORS and extension behavior require deployed-origin and Chrome validation.
- There is no evidence of AI features, transactional email, CI workflows, containerization, load tests, or production observability.

## Approved product requirement

For the pilot, every descriptive AI evaluation must remain `PENDING_TEACHER_REVIEW`. Students cannot see descriptive marks or feedback before approval. Teachers may approve, edit marks/feedback, or reject; preserve original AI output and all teacher actions in audit history. Objective grading remains deterministic. Design for future selective auto-publication, but keep it disabled during the pilot. See `docs/SECURITY_GAPS.md`.

## Exact next task

Review the Phase 1 changes and decide whether to design an additive, versioned adoption/migration procedure for a non-production staging copy of an existing legacy schema. First obtain staging schema/version evidence and test a data-preserving transition there. Do not connect to or modify production. Do not start Phase 2 or alter REST/auth/scoring/Socket.IO behavior.

## Resume commands

```sh
cd /Users/samriddhikapoor/Desktop/quiz-integrity-guard-github
git status --short --branch
git log -1 --oneline
cd backend && npm test
```

Latest test command: `TEST_DB_HOST=127.0.0.1 TEST_DB_NAME=qig_phase1_fresh_20261228_test npm test` from `backend/` — 33 passed, 0 failed, 0 skipped. Database was freshly created locally and initialized from canonical bootstrap. No production database was accessed.
