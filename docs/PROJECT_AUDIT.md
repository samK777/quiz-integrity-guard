# Project Audit — Quiz Integrity Guard

**Audit date:** 2026-12-28
**Repository:** `/Users/samriddhikapoor/Desktop/quiz-integrity-guard-github`
**Remote:** `https://github.com/samK777/quiz-integrity-guard.git`
**Branch / HEAD:** `main` / `280c8d4`

## Scope and method

Inspected the repository structure, tracked source and configuration, README files, backend routes/controllers/services, migrations, extension scripts, portal entry points, package manifests, and test names. Ran the existing backend test command and syntax/config checks. This is a source audit, not a production deployment or database inspection. No secrets or `.env` values are included.

## Working tree and repository identity

The Git remote and project files identify the requested repository. At audit start the branch was clean relative to `origin/main` except for the pre-existing `M portal/backend-config.js` and untracked `.agents/`, `.firebaserc`, `.vscode/`, report DOCX, backup files, generated images, Python report utilities, `portal/404.html`, `firebase.json`, and `skills-lock.json`. The modified backend URL points to `https://quiz-integrity-guard.onrender.com`. All were preserved.

## Deployment configuration

- `backend/config/db.js` uses `DATABASE_URL` outside test mode, otherwise discrete `DB_*` settings. Tests select `TEST_DB_NAME` (default `quiz_integrity_guard_test`) and reject names not clearly marked test or that look like production.
- `backend/server.js` listens on `PORT` (default 5050), requires a 32-byte `JWT_SECRET` when directly started, and uses `CORS_ORIGIN` plus an optional validated Chrome extension ID.
- The user-modified `portal/backend-config.js` points at the Render HTTPS hostname. The source has no `render.yaml`, Dockerfile, CI workflow, or other checked-in Render deployment description in the inspected tree.
- Root and portal Firebase Hosting configs target `portal/`; Firebase project metadata exists. `portal/package.json` still includes Firebase tooling and an echo-only build script. Legacy Firebase configs/pages coexist with backend-connected portal pages.
- A configured URL is not proof the service is deployed or healthy. The subsequent Phase 0 preflight made one permitted GET to `/api/health`; Render returned HTTP 429 with `x-render-routing: hibernate-rate-limited`, so application/database health remains unverified. See [`DEPLOYMENT_PREFLIGHT.md`](DEPLOYMENT_PREFLIGHT.md).

## Architecture and data

See [`TECHNICAL_ARCHITECTURE.md`](TECHNICAL_ARCHITECTURE.md). The runtime backend is Express 5 + PostgreSQL (`pg`) with JWT/bcrypt authentication and Socket.IO. The frontend is static HTML/CSS/JavaScript; the extension uses MV3 APIs. SQL is parameterized in reviewed API code.

Migration inventory: `001_users_auth.sql` defines a users bootstrap table; `002_batches.sql` adds `batches` and `batch_students`; `003_batch_join_requests.sql` adds hashed invite codes and approval requests; `004_quiz_audience.sql` adds audience mode and quiz assignment/invitation tables. The deployed state was not queried. Core quizzes/questions/attempts/answers/violations schemas are referenced by SQL but do not have a complete baseline schema migration in the repository.

## Authentication and authorization

Passwords are bcrypt-hashed. Public registration is student-only; teacher creation is via a local provisioning script. JWTs are verified against `JWT_SECRET`; middleware reloads the user from PostgreSQL and applies role checks. Socket.IO requires a valid current teacher token and disconnects at JWT expiry. Batch invite codes are random 256-bit values and only SHA-256 hashes are stored.

Limits observed: login has no visible rate limiter or account lockout. Teacher authorization is shared across all records: code/docs allow any teacher to manage any quiz/batch; no creator ownership is enforced. Student endpoints generally scope attempts to the authenticated student, and student quiz serialization explicitly omits `correct_answer`.

## Existing features (source-verified, not all runtime-tested)

- Account registration/login/profile and role-protected APIs.
- Teacher quiz create/list and question authoring (choice options and correct index).
- Student quiz listing/access, timed attempt start, answer saves, submit, server-side score/percentage.
- Attempt/violation monitoring, details, violation history, auto-submit at three violations and time limit.
- Socket.IO events for attempt start/completion/auto-submit and violation creation, sent after transaction commit.
- Teacher batch management, direct membership, revocable invite links, student join requests with teacher approval, quiz batch assignment and invitation snapshots.
- MV3 extension checks tab-related/browser signals and reports available events through the portal/backend path; supported coverage and production Chrome behavior need manual verification.
- Older `realtime.html` contains Firebase/demo-oriented behavior and stale Firebase status/comments. It must not be treated as the active backend-connected real-time dashboard without checking its runtime path.

Not found in the inspected implementation: automated email delivery, CSV invitation upload, AI assessment generation/evaluation, rubric workflow, practice-question similarity service, protected question-store separation, programming sandbox, Redis/Celery, object storage, Sentry/OpenTelemetry, Docker, or load testing.

## Test coverage and result

`backend/package.json` runs Node's built-in test runner against `test/*.test.js`. There are integration tests for auth, quizzes, attempts, batches, invitations, violations, Socket.IO, and student seeding, plus unit/source-level tests for batch validation and teacher portal workflows. No CI workflow or Playwright suite was found. No AI, email, performance, browser-extension end-to-end, or broad authorization-isolation tests were found.

Initial sandbox run: 27 tests total, 19 passed, 8 failed at local server listen or PostgreSQL connection setup with `EPERM`, before endpoint assertions. After confirming the isolated local test DB and granting local loopback access, the same `npm test` command passed all 27 tests (0 failed). This verifies the local test schema and suite paths only; production remains unverified. See [`TEST_ENVIRONMENT_SETUP.md`](TEST_ENVIRONMENT_SETUP.md). Syntax checks for portal JS, extension JS, manifest JSON, and `git diff --check` passed.

## Risks and gaps

1. **Data migration uncertainty:** no full base schema, live schema snapshot, or evidence of applied migration versions. Production migration requires schema inventory and backup.
2. **Compatibility risk:** Socket.IO is not interchangeable with generic WebSockets. Preserve the Socket.IO protocol/client or provide a tested compatibility layer.
3. **Integrity limits:** browser signals are client-originated best-effort reports and cannot establish cheating. Three-strike logic is server-side once received, but delivery can be suppressed.
4. **Tenant isolation:** shared-teacher access is broad; define tenant scope before multi-tenant rollout.
5. **Operations:** no rate limits, durable realtime event queue/replay, formal health/readiness split, observability, CI, or load evidence found.
6. **Legacy ambiguity:** Firebase pages and dependencies may be stale but still contain code; removal needs page/deployment usage verification.
7. **Feature gap:** invitations are share-link requests, not email invitations; no asynchronous delivery tracking exists.
8. **AI quality/security:** no provider abstraction, structured generation, grading evaluation, or protected-question leakage checks exist yet.

## Migration decision (initial)

Do not migrate the existing backend to FastAPI as the first phase. Keep Express and PostgreSQL while hardening and documenting the current API, schema, and deployment. The existing attempt, violation, and Socket.IO behavior is central and has tests; a second backend adds compatibility and operations cost before the current deployment/schema are verified. Revisit a staged FastAPI service only when a concrete Python-only feature justifies it. If chosen, route new functionality behind a versioned boundary, share PostgreSQL through explicit schema ownership, keep Socket.IO on Express until protocol-equivalent integration tests pass, and migrate traffic only after staging evidence. No production migration is authorized by this audit.
