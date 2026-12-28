-- Canonical fresh-install schema for a completely empty disposable database.
-- Source: schema-only snapshot of local quiz_integrity_guard_test, reviewed against
-- backend SQL and migrations 001-004 on 2026-12-28. Never apply to an existing DB.
-- Run through `npm run db:bootstrap:test`, which enforces the loopback/test target.

--
-- PostgreSQL database dump
--


-- Dumped from database version 18.6 (Homebrew)
-- Dumped by pg_dump version 18.6 (Homebrew)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: answers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.answers (
    id integer NOT NULL,
    attempt_id integer NOT NULL,
    question_id integer NOT NULL,
    selected_option integer,
    answered_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT answers_selected_option_check CHECK ((selected_option >= 0))
);


--
-- Name: answers_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.answers_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: answers_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.answers_id_seq OWNED BY public.answers.id;


--
-- Name: attempts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.attempts (
    id integer NOT NULL,
    user_id integer NOT NULL,
    quiz_id integer NOT NULL,
    attempt_number integer NOT NULL,
    status character varying(20) DEFAULT 'in_progress'::character varying,
    score integer,
    percentage numeric(5,2),
    violation_count integer DEFAULT 0,
    start_time timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    end_time timestamp with time zone,
    is_auto_submitted boolean DEFAULT false,
    CONSTRAINT attempts_attempt_number_check CHECK ((attempt_number > 0)),
    CONSTRAINT attempts_status_check CHECK (((status)::text = ANY (ARRAY[('in_progress'::character varying)::text, ('completed'::character varying)::text, ('auto_submitted'::character varying)::text]))),
    CONSTRAINT attempts_violation_count_check CHECK ((violation_count >= 0))
);


--
-- Name: attempts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.attempts_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: attempts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.attempts_id_seq OWNED BY public.attempts.id;


--
-- Name: batch_invites; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.batch_invites (
    id bigint NOT NULL,
    batch_id integer NOT NULL,
    token_hash character(64) NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone
);


--
-- Name: batch_invites_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.batch_invites_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: batch_invites_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.batch_invites_id_seq OWNED BY public.batch_invites.id;


--
-- Name: batch_join_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.batch_join_requests (
    id bigint NOT NULL,
    batch_id integer NOT NULL,
    student_id integer NOT NULL,
    status character varying(16) DEFAULT 'pending'::character varying NOT NULL,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resolved_at timestamp with time zone,
    resolved_by integer,
    CONSTRAINT batch_join_requests_resolution_consistent CHECK (((((status)::text = 'pending'::text) AND (resolved_at IS NULL) AND (resolved_by IS NULL)) OR (((status)::text = ANY ((ARRAY['approved'::character varying, 'rejected'::character varying])::text[])) AND (resolved_at IS NOT NULL) AND (resolved_by IS NOT NULL)))),
    CONSTRAINT batch_join_requests_status_check CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'approved'::character varying, 'rejected'::character varying])::text[])))
);


--
-- Name: batch_join_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.batch_join_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: batch_join_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.batch_join_requests_id_seq OWNED BY public.batch_join_requests.id;


--
-- Name: batch_students; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.batch_students (
    batch_id integer NOT NULL,
    student_id integer NOT NULL,
    added_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.batches (
    id integer NOT NULL,
    name character varying(120) NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT batches_name_not_blank CHECK (((length(btrim((name)::text)) >= 1) AND (length(btrim((name)::text)) <= 120)))
);


--
-- Name: batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.batches_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.batches_id_seq OWNED BY public.batches.id;


--
-- Name: questions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.questions (
    id integer NOT NULL,
    quiz_id integer NOT NULL,
    question_text text NOT NULL,
    options jsonb NOT NULL,
    correct_answer integer NOT NULL,
    question_order integer NOT NULL,
    CONSTRAINT questions_correct_answer_check CHECK ((correct_answer >= 0))
);


--
-- Name: questions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.questions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: questions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.questions_id_seq OWNED BY public.questions.id;


--
-- Name: quiz_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quiz_batches (
    quiz_id integer NOT NULL,
    batch_id integer NOT NULL,
    assigned_by integer NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: quiz_invitation_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quiz_invitation_batches (
    invitation_id bigint NOT NULL,
    batch_id integer NOT NULL
);


--
-- Name: quiz_invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quiz_invitations (
    id bigint NOT NULL,
    quiz_id integer NOT NULL,
    student_id integer NOT NULL,
    state character varying(16) DEFAULT 'invited'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    revoked_at timestamp with time zone,
    CONSTRAINT quiz_invitations_revoke_consistent CHECK (((((state)::text = 'invited'::text) AND (revoked_at IS NULL)) OR (((state)::text = 'revoked'::text) AND (revoked_at IS NOT NULL)))),
    CONSTRAINT quiz_invitations_state_check CHECK (((state)::text = ANY ((ARRAY['invited'::character varying, 'revoked'::character varying])::text[])))
);


--
-- Name: quiz_invitations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.quiz_invitations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: quiz_invitations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.quiz_invitations_id_seq OWNED BY public.quiz_invitations.id;


--
-- Name: quizzes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.quizzes (
    id integer NOT NULL,
    title character varying(200) NOT NULL,
    description text,
    duration_minutes integer NOT NULL,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    audience_mode character varying(16) DEFAULT 'global'::character varying NOT NULL,
    CONSTRAINT quizzes_audience_mode_check CHECK (((audience_mode)::text = ANY ((ARRAY['global'::character varying, 'batch'::character varying])::text[]))),
    CONSTRAINT quizzes_duration_minutes_check CHECK ((duration_minutes > 0))
);


--
-- Name: quizzes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.quizzes_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: quizzes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.quizzes_id_seq OWNED BY public.quizzes.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id integer NOT NULL,
    name character varying(100) NOT NULL,
    email character varying(150) NOT NULL,
    password_hash text NOT NULL,
    role character varying(20) NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT users_role_check CHECK (((role)::text = ANY (ARRAY[('student'::character varying)::text, ('teacher'::character varying)::text])))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: violations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.violations (
    id integer NOT NULL,
    attempt_id integer NOT NULL,
    type character varying(50) NOT NULL,
    message text,
    question_number integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- Name: violations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.violations_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: violations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.violations_id_seq OWNED BY public.violations.id;


--
-- Name: answers id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers ALTER COLUMN id SET DEFAULT nextval('public.answers_id_seq'::regclass);


--
-- Name: attempts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts ALTER COLUMN id SET DEFAULT nextval('public.attempts_id_seq'::regclass);


--
-- Name: batch_invites id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_invites ALTER COLUMN id SET DEFAULT nextval('public.batch_invites_id_seq'::regclass);


--
-- Name: batch_join_requests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_join_requests ALTER COLUMN id SET DEFAULT nextval('public.batch_join_requests_id_seq'::regclass);


--
-- Name: batches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches ALTER COLUMN id SET DEFAULT nextval('public.batches_id_seq'::regclass);


--
-- Name: questions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions ALTER COLUMN id SET DEFAULT nextval('public.questions_id_seq'::regclass);


--
-- Name: quiz_invitations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitations ALTER COLUMN id SET DEFAULT nextval('public.quiz_invitations_id_seq'::regclass);


--
-- Name: quizzes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quizzes ALTER COLUMN id SET DEFAULT nextval('public.quizzes_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: violations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.violations ALTER COLUMN id SET DEFAULT nextval('public.violations_id_seq'::regclass);


--
-- Name: answers answers_attempt_id_question_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_attempt_id_question_id_key UNIQUE (attempt_id, question_id);


--
-- Name: answers answers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_pkey PRIMARY KEY (id);


--
-- Name: attempts attempts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_pkey PRIMARY KEY (id);


--
-- Name: attempts attempts_user_id_quiz_id_attempt_number_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_user_id_quiz_id_attempt_number_key UNIQUE (user_id, quiz_id, attempt_number);


--
-- Name: batch_invites batch_invites_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_invites
    ADD CONSTRAINT batch_invites_pkey PRIMARY KEY (id);


--
-- Name: batch_invites batch_invites_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_invites
    ADD CONSTRAINT batch_invites_token_hash_key UNIQUE (token_hash);


--
-- Name: batch_join_requests batch_join_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_join_requests
    ADD CONSTRAINT batch_join_requests_pkey PRIMARY KEY (id);


--
-- Name: batch_students batch_students_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_students
    ADD CONSTRAINT batch_students_pkey PRIMARY KEY (batch_id, student_id);


--
-- Name: batches batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_pkey PRIMARY KEY (id);


--
-- Name: questions questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_pkey PRIMARY KEY (id);


--
-- Name: questions questions_quiz_id_question_order_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_quiz_id_question_order_key UNIQUE (quiz_id, question_order);


--
-- Name: quiz_batches quiz_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_batches
    ADD CONSTRAINT quiz_batches_pkey PRIMARY KEY (quiz_id, batch_id);


--
-- Name: quiz_invitation_batches quiz_invitation_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitation_batches
    ADD CONSTRAINT quiz_invitation_batches_pkey PRIMARY KEY (invitation_id, batch_id);


--
-- Name: quiz_invitations quiz_invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitations
    ADD CONSTRAINT quiz_invitations_pkey PRIMARY KEY (id);


--
-- Name: quiz_invitations quiz_invitations_unique_student; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitations
    ADD CONSTRAINT quiz_invitations_unique_student UNIQUE (quiz_id, student_id);


--
-- Name: quizzes quizzes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quizzes
    ADD CONSTRAINT quizzes_pkey PRIMARY KEY (id);


--
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: violations violations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.violations
    ADD CONSTRAINT violations_pkey PRIMARY KEY (id);


--
-- Name: batches_name_lower_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX batches_name_lower_unique ON public.batches USING btree (lower((name)::text));


--
-- Name: idx_answers_attempt; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_answers_attempt ON public.answers USING btree (attempt_id);


--
-- Name: idx_attempts_quiz; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attempts_quiz ON public.attempts USING btree (quiz_id);


--
-- Name: idx_attempts_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attempts_status ON public.attempts USING btree (status);


--
-- Name: idx_attempts_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_attempts_user ON public.attempts USING btree (user_id);


--
-- Name: idx_batch_invites_one_unrevoked_per_batch; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_batch_invites_one_unrevoked_per_batch ON public.batch_invites USING btree (batch_id) WHERE (revoked_at IS NULL);


--
-- Name: idx_batch_join_requests_batch_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_batch_join_requests_batch_status ON public.batch_join_requests USING btree (batch_id, status, requested_at DESC);


--
-- Name: idx_batch_join_requests_one_pending; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_batch_join_requests_one_pending ON public.batch_join_requests USING btree (batch_id, student_id) WHERE ((status)::text = 'pending'::text);


--
-- Name: idx_batch_join_requests_student; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_batch_join_requests_student ON public.batch_join_requests USING btree (student_id, requested_at DESC);


--
-- Name: idx_batch_students_student_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_batch_students_student_id ON public.batch_students USING btree (student_id);


--
-- Name: idx_batches_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_batches_created_by ON public.batches USING btree (created_by);


--
-- Name: idx_quiz_batches_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_quiz_batches_batch_id ON public.quiz_batches USING btree (batch_id);


--
-- Name: idx_quiz_batches_quiz_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_quiz_batches_quiz_id ON public.quiz_batches USING btree (quiz_id);


--
-- Name: idx_quiz_invitation_batches_batch; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_quiz_invitation_batches_batch ON public.quiz_invitation_batches USING btree (batch_id);


--
-- Name: idx_quiz_invitation_batches_invitation; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_quiz_invitation_batches_invitation ON public.quiz_invitation_batches USING btree (invitation_id);


--
-- Name: idx_quiz_invitations_quiz_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_quiz_invitations_quiz_id ON public.quiz_invitations USING btree (quiz_id);


--
-- Name: idx_quiz_invitations_student_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_quiz_invitations_student_id ON public.quiz_invitations USING btree (student_id, state);


--
-- Name: idx_violations_attempt; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_violations_attempt ON public.violations USING btree (attempt_id);


--
-- Name: idx_violations_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_violations_created ON public.violations USING btree (created_at);


--
-- Name: answers answers_attempt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_attempt_id_fkey FOREIGN KEY (attempt_id) REFERENCES public.attempts(id) ON DELETE CASCADE;


--
-- Name: answers answers_question_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_question_id_fkey FOREIGN KEY (question_id) REFERENCES public.questions(id);


--
-- Name: attempts attempts_quiz_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_quiz_id_fkey FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id);


--
-- Name: attempts attempts_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.attempts
    ADD CONSTRAINT attempts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: batch_invites batch_invites_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_invites
    ADD CONSTRAINT batch_invites_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE CASCADE;


--
-- Name: batch_invites batch_invites_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_invites
    ADD CONSTRAINT batch_invites_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: batch_join_requests batch_join_requests_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_join_requests
    ADD CONSTRAINT batch_join_requests_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE CASCADE;


--
-- Name: batch_join_requests batch_join_requests_resolved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_join_requests
    ADD CONSTRAINT batch_join_requests_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: batch_join_requests batch_join_requests_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_join_requests
    ADD CONSTRAINT batch_join_requests_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: batch_students batch_students_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_students
    ADD CONSTRAINT batch_students_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE CASCADE;


--
-- Name: batch_students batch_students_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batch_students
    ADD CONSTRAINT batch_students_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: batches batches_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.batches
    ADD CONSTRAINT batches_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: questions questions_quiz_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_quiz_id_fkey FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE;


--
-- Name: quiz_batches quiz_batches_assigned_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_batches
    ADD CONSTRAINT quiz_batches_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: quiz_batches quiz_batches_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_batches
    ADD CONSTRAINT quiz_batches_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE CASCADE;


--
-- Name: quiz_batches quiz_batches_quiz_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_batches
    ADD CONSTRAINT quiz_batches_quiz_id_fkey FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE;


--
-- Name: quiz_invitation_batches quiz_invitation_batches_batch_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitation_batches
    ADD CONSTRAINT quiz_invitation_batches_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES public.batches(id) ON DELETE CASCADE;


--
-- Name: quiz_invitation_batches quiz_invitation_batches_invitation_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitation_batches
    ADD CONSTRAINT quiz_invitation_batches_invitation_id_fkey FOREIGN KEY (invitation_id) REFERENCES public.quiz_invitations(id) ON DELETE CASCADE;


--
-- Name: quiz_invitations quiz_invitations_quiz_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitations
    ADD CONSTRAINT quiz_invitations_quiz_id_fkey FOREIGN KEY (quiz_id) REFERENCES public.quizzes(id) ON DELETE CASCADE;


--
-- Name: quiz_invitations quiz_invitations_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.quiz_invitations
    ADD CONSTRAINT quiz_invitations_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: violations violations_attempt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.violations
    ADD CONSTRAINT violations_attempt_id_fkey FOREIGN KEY (attempt_id) REFERENCES public.attempts(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--



-- Fresh-install schema tracking. The legacy 001-004 SQL files remain historical
-- incremental migrations; this snapshot contains their resulting schema.
CREATE TABLE public.schema_migrations (
    version text NOT NULL,
    description text NOT NULL,
    applied_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT schema_migrations_pkey PRIMARY KEY (version)
);

INSERT INTO public.schema_migrations (version, description)
VALUES ('bootstrap-v1', 'Canonical fresh-install schema for Quiz Integrity Guard');
