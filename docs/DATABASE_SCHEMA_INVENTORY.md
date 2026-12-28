# Database Schema Inventory

**Phase:** 1 — canonical bootstrap and parity
**Evidence:** `backend/db/schema/bootstrap.sql` was reconstructed from a schema-only `pg_dump` of the local isolated `quiz_integrity_guard_test` database, then reviewed against backend SQL and migrations 001–004. Production PostgreSQL was not accessed.
**Contract:** [`backend/db/schema/expected-schema.json`](../backend/db/schema/expected-schema.json)
**Fresh-install DDL:** [`backend/db/schema/bootstrap.sql`](../backend/db/schema/bootstrap.sql)

This is the current application schema contract, not a claim about deployed production. The original local test DB is an observed local reference. The new `schema_migrations` table is bootstrap infrastructure; the other 13 tables serve the application.

## Tables and columns

### `answers`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `answered_at` | `timestamp with time zone` | NULL allowed | `CURRENT_TIMESTAMP` |
| `attempt_id` | `integer` | NOT NULL | `—` |
| `id` | `integer` | NOT NULL | `nextval('answers_id_seq'::regclass)` |
| `question_id` | `integer` | NOT NULL | `—` |
| `selected_option` | `integer` | NULL allowed | `—` |

**Constraints**
- `answers_attempt_id_fkey` (f): `FOREIGN KEY (attempt_id) REFERENCES attempts(id) ON DELETE CASCADE`
- `answers_attempt_id_question_id_key` (u): `UNIQUE (attempt_id, question_id)`
- `answers_pkey` (p): `PRIMARY KEY (id)`
- `answers_question_id_fkey` (f): `FOREIGN KEY (question_id) REFERENCES questions(id)`
- `answers_selected_option_check` (c): `CHECK (selected_option >= 0)`

**Indexes**
- `answers_attempt_id_question_id_key`: `CREATE UNIQUE INDEX answers_attempt_id_question_id_key ON public.answers USING btree (attempt_id, question_id)`
- `answers_pkey`: `CREATE UNIQUE INDEX answers_pkey ON public.answers USING btree (id)`
- `idx_answers_attempt`: `CREATE INDEX idx_answers_attempt ON public.answers USING btree (attempt_id)`

### `attempts`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `attempt_number` | `integer` | NOT NULL | `—` |
| `end_time` | `timestamp with time zone` | NULL allowed | `—` |
| `id` | `integer` | NOT NULL | `nextval('attempts_id_seq'::regclass)` |
| `is_auto_submitted` | `boolean` | NULL allowed | `false` |
| `percentage` | `numeric(5,2)` | NULL allowed | `—` |
| `quiz_id` | `integer` | NOT NULL | `—` |
| `score` | `integer` | NULL allowed | `—` |
| `start_time` | `timestamp with time zone` | NULL allowed | `CURRENT_TIMESTAMP` |
| `status` | `character varying(20)` | NULL allowed | `'in_progress'::character varying` |
| `user_id` | `integer` | NOT NULL | `—` |
| `violation_count` | `integer` | NULL allowed | `0` |

**Constraints**
- `attempts_attempt_number_check` (c): `CHECK (attempt_number > 0)`
- `attempts_pkey` (p): `PRIMARY KEY (id)`
- `attempts_quiz_id_fkey` (f): `FOREIGN KEY (quiz_id) REFERENCES quizzes(id)`
- `attempts_status_check` (c): `CHECK (status::text = ANY (ARRAY['in_progress'::character varying::text, 'completed'::character varying::text, 'auto_submitted'::character varying::text]))`
- `attempts_user_id_fkey` (f): `FOREIGN KEY (user_id) REFERENCES users(id)`
- `attempts_user_id_quiz_id_attempt_number_key` (u): `UNIQUE (user_id, quiz_id, attempt_number)`
- `attempts_violation_count_check` (c): `CHECK (violation_count >= 0)`

**Indexes**
- `attempts_pkey`: `CREATE UNIQUE INDEX attempts_pkey ON public.attempts USING btree (id)`
- `attempts_user_id_quiz_id_attempt_number_key`: `CREATE UNIQUE INDEX attempts_user_id_quiz_id_attempt_number_key ON public.attempts USING btree (user_id, quiz_id, attempt_number)`
- `idx_attempts_quiz`: `CREATE INDEX idx_attempts_quiz ON public.attempts USING btree (quiz_id)`
- `idx_attempts_status`: `CREATE INDEX idx_attempts_status ON public.attempts USING btree (status)`
- `idx_attempts_user`: `CREATE INDEX idx_attempts_user ON public.attempts USING btree (user_id)`

### `batch_invites`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `batch_id` | `integer` | NOT NULL | `—` |
| `created_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `created_by` | `integer` | NOT NULL | `—` |
| `expires_at` | `timestamp with time zone` | NOT NULL | `—` |
| `id` | `bigint` | NOT NULL | `nextval('batch_invites_id_seq'::regclass)` |
| `revoked_at` | `timestamp with time zone` | NULL allowed | `—` |
| `token_hash` | `character(64)` | NOT NULL | `—` |

**Constraints**
- `batch_invites_batch_id_fkey` (f): `FOREIGN KEY (batch_id) REFERENCES batches(id) ON DELETE CASCADE`
- `batch_invites_created_by_fkey` (f): `FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE RESTRICT`
- `batch_invites_pkey` (p): `PRIMARY KEY (id)`
- `batch_invites_token_hash_key` (u): `UNIQUE (token_hash)`

**Indexes**
- `batch_invites_pkey`: `CREATE UNIQUE INDEX batch_invites_pkey ON public.batch_invites USING btree (id)`
- `batch_invites_token_hash_key`: `CREATE UNIQUE INDEX batch_invites_token_hash_key ON public.batch_invites USING btree (token_hash)`
- `idx_batch_invites_one_unrevoked_per_batch`: `CREATE UNIQUE INDEX idx_batch_invites_one_unrevoked_per_batch ON public.batch_invites USING btree (batch_id) WHERE (revoked_at IS NULL)`

### `batch_join_requests`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `batch_id` | `integer` | NOT NULL | `—` |
| `id` | `bigint` | NOT NULL | `nextval('batch_join_requests_id_seq'::regclass)` |
| `requested_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `resolved_at` | `timestamp with time zone` | NULL allowed | `—` |
| `resolved_by` | `integer` | NULL allowed | `—` |
| `status` | `character varying(16)` | NOT NULL | `'pending'::character varying` |
| `student_id` | `integer` | NOT NULL | `—` |

**Constraints**
- `batch_join_requests_batch_id_fkey` (f): `FOREIGN KEY (batch_id) REFERENCES batches(id) ON DELETE CASCADE`
- `batch_join_requests_pkey` (p): `PRIMARY KEY (id)`
- `batch_join_requests_resolution_consistent` (c): `CHECK (status::text = 'pending'::text AND resolved_at IS NULL AND resolved_by IS NULL OR (status::text = ANY (ARRAY['approved'::character varying, 'rejected'::character varying]::text[])) AND resolved_at IS NOT NULL AND resolved_by IS NOT NULL)`
- `batch_join_requests_resolved_by_fkey` (f): `FOREIGN KEY (resolved_by) REFERENCES users(id) ON DELETE SET NULL`
- `batch_join_requests_status_check` (c): `CHECK (status::text = ANY (ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying]::text[]))`
- `batch_join_requests_student_id_fkey` (f): `FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE`

**Indexes**
- `batch_join_requests_pkey`: `CREATE UNIQUE INDEX batch_join_requests_pkey ON public.batch_join_requests USING btree (id)`
- `idx_batch_join_requests_batch_status`: `CREATE INDEX idx_batch_join_requests_batch_status ON public.batch_join_requests USING btree (batch_id, status, requested_at DESC)`
- `idx_batch_join_requests_one_pending`: `CREATE UNIQUE INDEX idx_batch_join_requests_one_pending ON public.batch_join_requests USING btree (batch_id, student_id) WHERE ((status)::text = 'pending'::text)`
- `idx_batch_join_requests_student`: `CREATE INDEX idx_batch_join_requests_student ON public.batch_join_requests USING btree (student_id, requested_at DESC)`

### `batch_students`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `added_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `batch_id` | `integer` | NOT NULL | `—` |
| `student_id` | `integer` | NOT NULL | `—` |

**Constraints**
- `batch_students_batch_id_fkey` (f): `FOREIGN KEY (batch_id) REFERENCES batches(id) ON DELETE CASCADE`
- `batch_students_pkey` (p): `PRIMARY KEY (batch_id, student_id)`
- `batch_students_student_id_fkey` (f): `FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE`

**Indexes**
- `batch_students_pkey`: `CREATE UNIQUE INDEX batch_students_pkey ON public.batch_students USING btree (batch_id, student_id)`
- `idx_batch_students_student_id`: `CREATE INDEX idx_batch_students_student_id ON public.batch_students USING btree (student_id)`

### `batches`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `created_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `created_by` | `integer` | NOT NULL | `—` |
| `id` | `integer` | NOT NULL | `nextval('batches_id_seq'::regclass)` |
| `name` | `character varying(120)` | NOT NULL | `—` |

**Constraints**
- `batches_created_by_fkey` (f): `FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE RESTRICT`
- `batches_name_not_blank` (c): `CHECK (length(btrim(name::text)) >= 1 AND length(btrim(name::text)) <= 120)`
- `batches_pkey` (p): `PRIMARY KEY (id)`

**Indexes**
- `batches_name_lower_unique`: `CREATE UNIQUE INDEX batches_name_lower_unique ON public.batches USING btree (lower((name)::text))`
- `batches_pkey`: `CREATE UNIQUE INDEX batches_pkey ON public.batches USING btree (id)`
- `idx_batches_created_by`: `CREATE INDEX idx_batches_created_by ON public.batches USING btree (created_by)`

### `questions`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `correct_answer` | `integer` | NOT NULL | `—` |
| `id` | `integer` | NOT NULL | `nextval('questions_id_seq'::regclass)` |
| `options` | `jsonb` | NOT NULL | `—` |
| `question_order` | `integer` | NOT NULL | `—` |
| `question_text` | `text` | NOT NULL | `—` |
| `quiz_id` | `integer` | NOT NULL | `—` |

**Constraints**
- `questions_correct_answer_check` (c): `CHECK (correct_answer >= 0)`
- `questions_pkey` (p): `PRIMARY KEY (id)`
- `questions_quiz_id_fkey` (f): `FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE`
- `questions_quiz_id_question_order_key` (u): `UNIQUE (quiz_id, question_order)`

**Indexes**
- `questions_pkey`: `CREATE UNIQUE INDEX questions_pkey ON public.questions USING btree (id)`
- `questions_quiz_id_question_order_key`: `CREATE UNIQUE INDEX questions_quiz_id_question_order_key ON public.questions USING btree (quiz_id, question_order)`

### `quiz_batches`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `assigned_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `assigned_by` | `integer` | NOT NULL | `—` |
| `batch_id` | `integer` | NOT NULL | `—` |
| `quiz_id` | `integer` | NOT NULL | `—` |

**Constraints**
- `quiz_batches_assigned_by_fkey` (f): `FOREIGN KEY (assigned_by) REFERENCES users(id) ON DELETE RESTRICT`
- `quiz_batches_batch_id_fkey` (f): `FOREIGN KEY (batch_id) REFERENCES batches(id) ON DELETE CASCADE`
- `quiz_batches_pkey` (p): `PRIMARY KEY (quiz_id, batch_id)`
- `quiz_batches_quiz_id_fkey` (f): `FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE`

**Indexes**
- `idx_quiz_batches_batch_id`: `CREATE INDEX idx_quiz_batches_batch_id ON public.quiz_batches USING btree (batch_id)`
- `idx_quiz_batches_quiz_id`: `CREATE INDEX idx_quiz_batches_quiz_id ON public.quiz_batches USING btree (quiz_id)`
- `quiz_batches_pkey`: `CREATE UNIQUE INDEX quiz_batches_pkey ON public.quiz_batches USING btree (quiz_id, batch_id)`

### `quiz_invitation_batches`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `batch_id` | `integer` | NOT NULL | `—` |
| `invitation_id` | `bigint` | NOT NULL | `—` |

**Constraints**
- `quiz_invitation_batches_batch_id_fkey` (f): `FOREIGN KEY (batch_id) REFERENCES batches(id) ON DELETE CASCADE`
- `quiz_invitation_batches_invitation_id_fkey` (f): `FOREIGN KEY (invitation_id) REFERENCES quiz_invitations(id) ON DELETE CASCADE`
- `quiz_invitation_batches_pkey` (p): `PRIMARY KEY (invitation_id, batch_id)`

**Indexes**
- `idx_quiz_invitation_batches_batch`: `CREATE INDEX idx_quiz_invitation_batches_batch ON public.quiz_invitation_batches USING btree (batch_id)`
- `idx_quiz_invitation_batches_invitation`: `CREATE INDEX idx_quiz_invitation_batches_invitation ON public.quiz_invitation_batches USING btree (invitation_id)`
- `quiz_invitation_batches_pkey`: `CREATE UNIQUE INDEX quiz_invitation_batches_pkey ON public.quiz_invitation_batches USING btree (invitation_id, batch_id)`

### `quiz_invitations`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `created_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `id` | `bigint` | NOT NULL | `nextval('quiz_invitations_id_seq'::regclass)` |
| `quiz_id` | `integer` | NOT NULL | `—` |
| `revoked_at` | `timestamp with time zone` | NULL allowed | `—` |
| `state` | `character varying(16)` | NOT NULL | `'invited'::character varying` |
| `student_id` | `integer` | NOT NULL | `—` |

**Constraints**
- `quiz_invitations_pkey` (p): `PRIMARY KEY (id)`
- `quiz_invitations_quiz_id_fkey` (f): `FOREIGN KEY (quiz_id) REFERENCES quizzes(id) ON DELETE CASCADE`
- `quiz_invitations_revoke_consistent` (c): `CHECK (state::text = 'invited'::text AND revoked_at IS NULL OR state::text = 'revoked'::text AND revoked_at IS NOT NULL)`
- `quiz_invitations_state_check` (c): `CHECK (state::text = ANY (ARRAY['invited'::character varying, 'revoked'::character varying]::text[]))`
- `quiz_invitations_student_id_fkey` (f): `FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE`
- `quiz_invitations_unique_student` (u): `UNIQUE (quiz_id, student_id)`

**Indexes**
- `idx_quiz_invitations_quiz_id`: `CREATE INDEX idx_quiz_invitations_quiz_id ON public.quiz_invitations USING btree (quiz_id)`
- `idx_quiz_invitations_student_id`: `CREATE INDEX idx_quiz_invitations_student_id ON public.quiz_invitations USING btree (student_id, state)`
- `quiz_invitations_pkey`: `CREATE UNIQUE INDEX quiz_invitations_pkey ON public.quiz_invitations USING btree (id)`
- `quiz_invitations_unique_student`: `CREATE UNIQUE INDEX quiz_invitations_unique_student ON public.quiz_invitations USING btree (quiz_id, student_id)`

### `quizzes`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `audience_mode` | `character varying(16)` | NOT NULL | `'global'::character varying` |
| `created_at` | `timestamp with time zone` | NULL allowed | `CURRENT_TIMESTAMP` |
| `description` | `text` | NULL allowed | `—` |
| `duration_minutes` | `integer` | NOT NULL | `—` |
| `id` | `integer` | NOT NULL | `nextval('quizzes_id_seq'::regclass)` |
| `is_active` | `boolean` | NULL allowed | `true` |
| `title` | `character varying(200)` | NOT NULL | `—` |

**Constraints**
- `quizzes_audience_mode_check` (c): `CHECK (audience_mode::text = ANY (ARRAY['global'::character varying, 'batch'::character varying]::text[]))`
- `quizzes_duration_minutes_check` (c): `CHECK (duration_minutes > 0)`
- `quizzes_pkey` (p): `PRIMARY KEY (id)`

**Indexes**
- `quizzes_pkey`: `CREATE UNIQUE INDEX quizzes_pkey ON public.quizzes USING btree (id)`

### `schema_migrations`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `applied_at` | `timestamp with time zone` | NOT NULL | `CURRENT_TIMESTAMP` |
| `description` | `text` | NOT NULL | `—` |
| `version` | `text` | NOT NULL | `—` |

**Constraints**
- `schema_migrations_pkey` (p): `PRIMARY KEY (version)`

**Indexes**
- `schema_migrations_pkey`: `CREATE UNIQUE INDEX schema_migrations_pkey ON public.schema_migrations USING btree (version)`

### `users`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `created_at` | `timestamp with time zone` | NULL allowed | `CURRENT_TIMESTAMP` |
| `email` | `character varying(150)` | NOT NULL | `—` |
| `id` | `integer` | NOT NULL | `nextval('users_id_seq'::regclass)` |
| `name` | `character varying(100)` | NOT NULL | `—` |
| `password_hash` | `text` | NOT NULL | `—` |
| `role` | `character varying(20)` | NOT NULL | `—` |

**Constraints**
- `users_email_key` (u): `UNIQUE (email)`
- `users_pkey` (p): `PRIMARY KEY (id)`
- `users_role_check` (c): `CHECK (role::text = ANY (ARRAY['student'::character varying::text, 'teacher'::character varying::text]))`

**Indexes**
- `users_email_key`: `CREATE UNIQUE INDEX users_email_key ON public.users USING btree (email)`
- `users_pkey`: `CREATE UNIQUE INDEX users_pkey ON public.users USING btree (id)`

### `violations`

| Column | PostgreSQL type | Nullability | Default |
|---|---|---|---|
| `attempt_id` | `integer` | NOT NULL | `—` |
| `created_at` | `timestamp with time zone` | NULL allowed | `CURRENT_TIMESTAMP` |
| `id` | `integer` | NOT NULL | `nextval('violations_id_seq'::regclass)` |
| `message` | `text` | NULL allowed | `—` |
| `question_number` | `integer` | NULL allowed | `—` |
| `type` | `character varying(50)` | NOT NULL | `—` |

**Constraints**
- `violations_attempt_id_fkey` (f): `FOREIGN KEY (attempt_id) REFERENCES attempts(id) ON DELETE CASCADE`
- `violations_pkey` (p): `PRIMARY KEY (id)`

**Indexes**
- `idx_violations_attempt`: `CREATE INDEX idx_violations_attempt ON public.violations USING btree (attempt_id)`
- `idx_violations_created`: `CREATE INDEX idx_violations_created ON public.violations USING btree (created_at)`
- `violations_pkey`: `CREATE UNIQUE INDEX violations_pkey ON public.violations USING btree (id)`

## Relationships and delete behavior

- `questions.quiz_id` → `quizzes.id`, `ON DELETE CASCADE`.
- `attempts.user_id` → `users.id`; `attempts.quiz_id` → `quizzes.id`; neither FK cascades.
- `answers.attempt_id` → `attempts.id`, `ON DELETE CASCADE`; `answers.question_id` → `questions.id`, default `NO ACTION`.
- `violations.attempt_id` → `attempts.id`, `ON DELETE CASCADE`.
- `batches.created_by` → `users.id`, `ON DELETE RESTRICT`.
- `batch_students.batch_id` → `batches.id` and `student_id` → `users.id`, both `ON DELETE CASCADE`.
- `batch_invites.batch_id` → `batches.id`, cascade; `created_by` → `users.id`, restrict.
- `batch_join_requests.batch_id` → `batches.id` and `student_id` → `users.id`, cascade; `resolved_by` → `users.id`, `ON DELETE SET NULL`.
- `quiz_batches.quiz_id` → `quizzes.id` and `batch_id` → `batches.id`, cascade; `assigned_by` → `users.id`, restrict.
- `quiz_invitations.quiz_id` → `quizzes.id` and `student_id` → `users.id`, cascade.
- `quiz_invitation_batches.invitation_id` → `quiz_invitations.id` and `batch_id` → `batches.id`, cascade.
- `schema_migrations` has no application FKs; its primary key is `version`.

## Constraints, ownership and transactions

- `users.role` permits `student` or `teacher`; email is unique. Public registration itself is student-only in application code.
- Attempt number is unique per `(user_id, quiz_id)`; an attempt must have a positive number, allowed status, and nonnegative violation count.
- `(attempt_id, question_id)` is unique in `answers`; selected option is nullable and nonnegative when present. The DB does not prove that the selected option is within the question’s JSON options array.
- `questions.correct_answer` is nonnegative at the DB layer; application validation ensures it is within the submitted options on authoring.
- Batches enforce nonblank names and case-insensitive unique names. Membership uses `(batch_id, student_id)` primary key.
- Batch invite code values are stored as a unique 64-character hash; a partial unique index allows one non-revoked link per batch. Join requests enforce allowed states, consistent resolution fields, and one pending request per `(batch_id, student_id)`.
- Quiz audience is `global` or `batch`; invitation state is `invited` or `revoked` with consistent `revoked_at`; one invitation per `(quiz_id, student_id)`.
- Batch/quiz create and invitation workflows use transactions; attempt start/submit and violation handling use transactions and row locks. Socket.IO event emits occur after commit.
- Ownership model remains shared-teacher: quiz rows have no creator/tenant field; batches record `created_by`, but route authorization does not filter by owner. This is an application authorization assumption, not a tenant FK/constraint.

## Migration history and uncertainty

| File | Role in canonical schema |
|---|---|
| `001_users_auth.sql` | Existing users bootstrap definition. Canonical snapshot matches its columns/role/email constraints, with the existing nullable defaulted `created_at`. |
| `002_batches.sql` | Adds batches and membership. |
| `003_batch_join_requests.sql` | Adds batch invite links and teacher-reviewed join requests. |
| `004_quiz_audience.sql` | Adds quiz audience, batch assignment and quiz invitation snapshot tables. |
| `backend/db/schema/bootstrap.sql` | Complete fresh-install snapshot of the current local test schema plus `schema_migrations` baseline marker. It does not execute the legacy migrations. |

Migrations 002–004 are one-shot and not idempotent. The bootstrap utility only initializes an empty explicitly named loopback test database. A database with public objects and no `bootstrap-v1` ledger is refused; no existing database is automatically adopted or repaired. The production schema and migration state remain unknown.
