# Security Gaps and Trust Boundaries

**Scope:** source-level review; no production DB access. Findings below are risks/gaps to validate, not claims of exploitable production vulnerabilities.

## Authentication

- Passwords use bcrypt; JWT verification uses `JWT_SECRET`, and protected HTTP/Socket.IO paths reload current user role from PostgreSQL. Public registration is student-only; teacher provisioning is a trusted local script.
- No login throttling, account lockout, or abuse monitoring was found. Add rate limiting and generic failure handling after selecting deployment-aware storage/configuration.
- Client-side token persistence and XSS exposure should be reviewed in the portal; browser storage cannot protect a token from same-origin script execution.
- JWT expiry is enforced at request time and for Socket.IO connection lifetime. Token revocation beyond current account/role lookup is not implemented.

## Authorization and tenant isolation

- `requireRole` enforces teacher/student roles, and student attempt reads/writes generally scope records to the authenticated student. Quiz question responses omit `correct_answer`; teacher detail reveals answers after submission.
- Teachers currently share workspace-wide access. Batch APIs allow any teacher to view/manage any batch. Quiz management has no creator/tenant column or owner check. Batch `created_by` and quiz assignment `assigned_by` are recorded but are not used to enforce isolation.
- Decide the tenancy model before onboarding independent schools/organizations. If isolated tenants are required, add an explicit tenant/ownership model and test cross-tenant IDOR cases before production rollout; do not infer ownership from a creator field alone.

## Exam integrity and realtime

- Violation events originate from the browser/extension and can be suppressed, forged or misclassified. They are best-effort signals, not proof of misconduct. Three-strike auto-submit applies after the server accepts reports.
- Socket.IO broadcasts are in-process. Database state is durable, but event delivery has no durable queue, replay cursor or cross-instance adapter evidence. Reconnect snapshots and multi-instance behavior need testing.
- Extension host permissions cover configured origins; deployment URL and extension ID/CORS configuration must be aligned. Browser/OS restrictions limit monitoring.

## Data and migrations

- Five core table baseline definitions (`quizzes`, `questions`, `attempts`, `answers`, `violations`) are absent from checked-in migrations. No migration ledger or known production schema snapshot exists.
- The additive migrations use FKs and indexes, but 002–004 are not idempotent. Migration 001 can mask schema drift via `IF NOT EXISTS`. Never replay/apply without a verified schema and backup plan.
- Audit/log retention, privacy deletion/export policy, encryption-at-rest configuration, and data access review are not documented in this repository.

## API / operations

- API request size is limited to 16 KiB and SQL uses parameters in inspected controllers. No global request rate limiter, Sentry, tracing, or deployment-specific security headers were found in the inspected backend setup. Confirm upstream proxy/TLS and database network restrictions with the deployment owner.
- Error middleware logs stack and database error detail. Production logging should be checked for student data or internal details before broader use.
- File uploads, email invitation processing and AI services are not implemented; they need validation, authorization, prompt-injection controls, secrets handling, auditability and rate/cost limits before launch.

## Approved AI grading policy (pilot requirement)

This policy is approved and mandatory for the pilot:

1. Objective questions continue deterministic automatic grading.
2. AI evaluation of each descriptive answer may propose marks, criterion-wise rubric evaluation, answer evidence, reasoning, confidence indicators and feedback.
3. The evaluation starts and remains `PENDING_TEACHER_REVIEW`; students cannot see descriptive marks or AI feedback before teacher approval.
4. Teachers can approve, edit marks, edit feedback, or reject the evaluation.
5. Store the original AI evaluation and every teacher action/change as an auditable history. Teacher edits must not overwrite the original AI output.
6. Design statuses/authorization so future selective auto-publication can be supported, but keep that path disabled during the pilot. No AI grade may silently change a previously approved result.

This policy must govern the future schema, API, UI, tests and audit events. Low confidence can help prioritize review but does not remove mandatory approval.

## Smallest safe first implementation milestone

After this preflight, create a canonical fresh-install schema/bootstrap for **disposable local/test databases only**, covering the missing core tables and matching the observed application contract; add schema parity checks and run the current 27-test suite from a newly built isolated test database. Do not apply it to production. Before any production migration or rollout, obtain owner-approved schema/version evidence and validate a backup/restore and staged compatibility plan.
