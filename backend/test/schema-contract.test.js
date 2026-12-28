"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const {
    EXPECTED,
    compareSnapshots,
    isLoopbackAddress,
    resolveTestTarget
} = require("../scripts/schema-contract");

test("canonical schema contract matches an unchanged snapshot", () => {
    assert.deepEqual(compareSnapshots(EXPECTED, structuredClone(EXPECTED)), []);
});

test("parity reports missing and unexpected schema objects", () => {
    const actual = structuredClone(EXPECTED);
    actual.tables = actual.tables.filter(name => name !== "violations");
    actual.columns = actual.columns.filter(column => !(column.table_name === "users" && column.column_name === "role"));
    actual.indexes = actual.indexes.filter(index => index.name !== "idx_attempts_user");
    actual.constraints = actual.constraints.filter(constraint => constraint.name !== "attempts_status_check");
    actual.tables.push("unexpected_table");
    const errors = compareSnapshots(EXPECTED, actual);
    assert.ok(errors.some(error => error === "missing table: violations"));
    assert.ok(errors.some(error => error === "missing column: users.role"));
    assert.ok(errors.some(error => error === "missing index: attempts.idx_attempts_user"));
    assert.ok(errors.some(error => error === "missing constraint: attempts.attempts_status_check"));
    assert.ok(errors.some(error => error === "unexpected table: unexpected_table"));
});

test("schema operations reject remote hosts and ambiguous database names", () => {
    assert.throws(() => resolveTestTarget({ TEST_DB_HOST: "db.example.invalid", TEST_DB_NAME: "quiz_test" }), /loopback/);
    assert.throws(() => resolveTestTarget({ TEST_DB_HOST: "127.0.0.1", TEST_DB_NAME: "quiz_integrity_guard" }), /test segment/);
    assert.throws(() => resolveTestTarget({ TEST_DB_HOST: "127.0.0.1", TEST_DB_NAME: "quiz_production_test" }), /must not look like production/);
    assert.throws(() => resolveTestTarget({ TEST_DB_HOST: "127.0.0.1", TEST_DB_NAME: "quiz_test", TEST_DB_PORT: "bad" }), /valid TCP port/);
});

test("schema target ignores DATABASE_URL and requires explicit loopback test settings", () => {
    const target = resolveTestTarget({
        DATABASE_URL: "postgres://must-not-be-used.invalid/prod",
        TEST_DB_HOST: "127.0.0.1",
        TEST_DB_NAME: "qig_phase1_fresh_test",
        TEST_DB_PORT: "5432"
    });
    assert.equal(target.host, "127.0.0.1");
    assert.equal(target.database, "qig_phase1_fresh_test");
    assert.equal(Object.hasOwn(target, "connectionString"), false);
});

test("server address guard accepts PostgreSQL loopback CIDR formatting only", () => {
    assert.equal(isLoopbackAddress("127.0.0.1/32"), true);
    assert.equal(isLoopbackAddress("::1/128"), true);
    assert.equal(isLoopbackAddress("::ffff:127.0.0.1/128"), true);
    assert.equal(isLoopbackAddress("10.0.0.4/32"), false);
    assert.equal(isLoopbackAddress(null), false);
});
