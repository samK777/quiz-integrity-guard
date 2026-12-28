# Technical Architecture

## Current system

```text
Chrome / browser
  ├── Static portal (HTML, CSS, vanilla JavaScript)
  │     ├── HTTP JSON + bearer JWT ──> Express 5 API
  │     └── Socket.IO + teacher JWT ─> Express Socket.IO server
  └── Manifest V3 extension ─────────> browser signals / portal reporting path
                                         │
                                         └── node-postgres pool ─> PostgreSQL
```

The deployed portal URL setting in the pre-existing local edit is `https://quiz-integrity-guard.onrender.com`. The project also contains Firebase Hosting configuration and older Firebase-oriented pages. The active configuration and code should be checked before any hosting cleanup.

## Components

### Frontend portal

Static files in `portal/`: `index.html`, `app.js`, `styles.css`, dashboard and older realtime/simple pages. The primary portal uses browser `fetch` calls against `window.QIG_BACKEND_URL`, stores the bearer token client-side, and handles teacher/student workflows in JavaScript. There is no React, TypeScript, Next.js, bundler, or substantive build step.

### Chrome extension

Root `manifest.json` declares Manifest V3, `background.js` service worker, `content.js` content script, and popup UI. Permissions include tabs, activeTab, scripting, and storage. Host/content matches are mostly Google Forms and local portal origins. Extension monitoring is inherently limited to browser APIs and configured host permissions. The source and unit-level checks do not establish comprehensive Chrome behavior.

### Backend

`backend/server.js` creates Express HTTP and Socket.IO on the same server. Routes are grouped under `/api/auth`, `/api/quizzes`, `/api/attempts`, and `/api/batches`; authentication middleware verifies JWT then reloads user role from PostgreSQL. Controllers use parameterized SQL through `pg`. Socket.IO authenticates teachers and broadcasts to a shared `teachers` room. Events are emitted after database writes commit, but there is no persistent event broker/replay layer.

### Database

PostgreSQL is the application system of record. Existing code relies on `users`, `quizzes`, `questions`, `attempts`, `answers`, and `violations`. Migrations add `users` bootstrap, then batches/membership, batch invites/join requests, and quiz audience/batch invitations. Migration 004 alters quizzes and creates three invitation/assignment tables. Production schema/version state was not queried; do not infer deployment state from the files alone.

## Core request flows

1. Student registers/logs in; bcrypt verifies credentials and the backend issues a signed JWT.
2. Teacher creates quiz/questions. Student listing/access queries omit answer keys.
3. Student starts an eligible active quiz; saves answers; submission calculates objective score on the server.
4. Browser reports violations for its own attempt. The backend validates attempt state, persists a violation and increments the counter transactionally; the third violation triggers auto-submission.
5. Teacher monitoring reads PostgreSQL snapshots and receives Socket.IO updates. Reconnection can refresh from HTTP state, but missed events are not durably replayed.
6. A batch invite link stores a hash of a random code; the student requests membership and a teacher decision transactionally approves/rejects. Quiz invitations snapshot eligible students for batch-targeted quizzes.

## Authentication / trust boundaries

- JWT claims include user subject; API and Socket.IO verify token and current user.
- Role checks distinguish `teacher` and `student`; teacher access currently follows a shared workspace model.
- Student answer endpoints are attempt-owner scoped. Student quiz data omits correct answers; monitoring details may expose them after submission to teachers.
- Reported browser events are untrusted input, useful as audit signals only.
- No email invitation or AI provider integration was found.

## Configuration and deployment

Backend settings documented in `.env.example`: `PORT`, `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `DATABASE_URL`, `TEST_DB_NAME`, `JWT_SECRET`, `JWT_EXPIRES_IN`, `NODE_ENV`, `TEST_STUDENT_*`, `CORS_ORIGIN`, `CHROME_EXTENSION_ID`. Production `DATABASE_URL` takes precedence outside tests. Never expose actual values in docs or logs. Firebase Hosting files point at `portal/`; Render is implied by the local frontend URL. Build/deploy ownership and live status are not established by checked-in configuration.

## Proposed target and migration path

Keep Express as the core backend for the near term. First establish a versioned schema baseline, migration registry, staging environment, deployment contract, API compatibility tests, and security/ownership decisions. Add missing capabilities as small modules behind existing auth and database boundaries.

A FastAPI service is a later option for Python-centric AI workflows, not an immediate rewrite. If adopted, keep the Express service responsible for current examination and Socket.IO paths until HTTP and Socket.IO compatibility is verified. Define service ownership per endpoint/table and use additive PostgreSQL migrations; never have two services independently mutate the same domain without explicit transaction/ownership rules.

For AI, use provider-neutral interfaces with validated structured outputs and separate generation, validation, similarity, grading, and feedback services. Do not expose protected question text/keys to practice-generation context. For invitations, build a provider abstraction plus a durable asynchronous job/outbox and delivery-state history before bulk sends.

## Nonfunctional requirements not yet evidenced

No concurrency capacity claim is supported. No load scripts, browser automation suite, CI, container deployment, durable queue, tracing, error monitoring, or measured AI evaluation is present in the inspected repository. These are roadmap items, not current capabilities.
