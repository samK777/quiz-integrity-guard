# Implementation Roadmap

This plan is based on the 2026-12-28 repository audit. It is prioritized by data safety and current product behavior. Estimates are relative engineering effort, not delivery commitments.

| Phase | Priority | Scope | Effort | Exit evidence |
|---|---|---|---|---|
| 0. Verify deployment and schema | P0 | Inventory actual Render/Firebase deployment, PostgreSQL schema and applied migrations; identify backups and staging; map API and Socket.IO clients. | Medium | Redacted schema inventory, deployment map, compatibility matrix, tested backup/restore plan. |
| 1. Stabilize existing core | P0 | Run integration suite in configured isolated DB; add CI; address auth rate limiting, ownership/isolation decision, operational health and durable event/reconnect behavior. Preserve Express API and Socket.IO. | Medium | Repeatable CI and staging results; documented threat model and API contracts. |
| 2. Secure batch invitations | P1 | Add CSV validation and transactional email-provider interface, async jobs/outbox, single-use expiring tokens, delivery/acceptance state and audit history. Existing share-link flow remains compatible. | Large | Provider-mocked integration tests plus staging delivery evidence and resend/failure cases. |
| 3. Assessment authoring/evaluation | P1 | Add rubric and reference upload model, teacher review/publish state, deterministic objective scoring improvements, then rubric-grounded descriptive grading and teacher override audit. | Large | Schema/API tests, curated grading agreement report, manual review flow. |
| 4. Protected bank and practice | P1 | Separate protected exam and practice stores; implement exact/hash/semantic similarity gates and teacher escalation. | Large | Curated duplication/paraphrase/semantic tests with calibrated thresholds and no answer-key exposure. |
| 5. Platform scale and operations | P2 | Add Redis-backed jobs/realtime needs where justified, object storage, observability, rate limits, load and recovery tests; containerization if deployment warrants. | Large | Staged load report with p50/p95/p99, error rates, DB pool and event delivery measurements. |
| 6. Optional Python service | P2 | Introduce FastAPI only for justified Python/AI modules behind stable contracts; retain Express Socket.IO until compatibility gates pass. | Large | Shadow/staging equivalence tests, rollback-tested routing plan, no data loss. |

## Preserve

- Existing PostgreSQL accounts, quiz/attempt/answer/violation records and batch history.
- Current JWT authentication behavior and student-safe question responses.
- Express routes and Socket.IO protocol used by current portal/extension.
- Existing Render URL change in `portal/backend-config.js`.
- All pre-existing untracked reports, backups, generated files, and local config.

## Migrate or replace only after verification

- Resolve Firebase legacy pages/config and hosting ownership; retire only after confirming they are unused.
- Consider moving static portal to Next.js only if product needs justify it; this is not a prerequisite to backend safety.
- Treat FastAPI as an incremental service option rather than a whole-system rewrite until current API/schema and deployment are documented.

## New capabilities

- Automated email invitations and delivery tracking.
- AI quiz generation with structured validation and mandatory teacher approval.
- Rubric-based grading, evidence, confidence flags, teacher overrides and immutable audit history.
- Separate protected exam/practice question stores and similarity screening.
- Durable event/job handling, operational monitoring, browser workflow tests, and measured load testing.

## Risks and dependencies

Production DB credentials/schema access and staging are required before migration planning can become executable. Email, LLM, object storage, and observability providers require human-managed credentials. Tenant ownership model and grading approval policy are product decisions. AI evaluation needs teacher-curated reference sets. Browser monitoring will remain best effort and must be described accurately.

## Guardrails

No destructive schema changes. Use additive migrations, explicit backups, staged compatibility tests, and documented rollback/forward-repair procedures. Never claim delivery, AI quality, or capacity without evidence. No commit or push unless separately requested.
