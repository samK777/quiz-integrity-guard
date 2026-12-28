# Deployment Preflight

**Date:** 2026-12-28
**Repository:** `main` at `280c8d4`
**Scope:** read-only source/configuration review and one permitted GET request. No production database connection, deployment change, or application code change was made.

## Render endpoint check

The pre-existing local edit in `portal/backend-config.js` sets the API base URL to `https://quiz-integrity-guard.onrender.com`. The backend defines `GET /api/health`; its handler executes `SELECT 1` through the configured database pool and returns a success/database-connected response only if that query succeeds.

A single read-only GET was made to `https://quiz-integrity-guard.onrender.com/api/health`. Observed response: **HTTP 429 Too Many Requests**, with `x-render-routing: hibernate-rate-limited` and a plain-text body. This is not a health payload. Therefore backend application health and PostgreSQL connectivity are **not verified**. The response is consistent with Render rate-limiting/hibernation behavior, but it does not prove the service is currently healthy or unhealthy. No repeat request was made.

## Deployment evidence and unknowns

- The repository contains no `render.yaml`, Dockerfile, Procfile, or CI workflow describing the Render service. The hostname is present only in the preserved local portal config change.
- Root and `portal/firebase.json` configure Firebase Hosting to serve `portal/`; `.firebaserc` names a Firebase project. This shows a second hosting configuration, not which service currently serves users.
- `backend/config/db.js` uses `DATABASE_URL` outside `NODE_ENV=test`; otherwise it uses `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, and `DB_NAME`. `.env.example` documents names only. No secret values were inspected or reported.
- The backend health route checks database connectivity as part of the request; a 429 response did not reach that check in a verifiable way.

## Safe next deployment checks

1. Ask the service owner to confirm the intended Render service, branch, start command, health-check path, environment variable names, and connected database identity through the Render dashboard. Do not share values.
2. After the hibernation/rate-limit window, an operator may retry the same unauthenticated GET; report the exact status/body class and timestamp. Do not send credentials.
3. Use Render logs or owner-provided deployment metadata to determine whether the service is sleeping, rate-limited, failed to boot, or attached to a working database.
4. Keep the Render URL edit intact. Do not alter Firebase or Render settings until their active use is confirmed.

No production database access or modifications are part of this preflight. If schema comparison against production is later required, obtain explicit human authorization for a narrowly scoped read-only metadata connection; never use production data in local tests.
