"use strict";

const fs = require("node:fs");
const path = require("node:path");

const EXPECTED = JSON.parse(fs.readFileSync(path.join(__dirname, "../db/schema/expected-schema.json"), "utf8"));
const BASELINE_VERSION = EXPECTED.baseline_version;
const LOOPBACK_HOSTS = new Set(["localhost", "127.0.0.1", "::1"]);

function isLoopbackAddress(value) {
    if (typeof value !== "string") return false;
    const address = value.split("/")[0].replace(/^::ffff:/i, "");
    return address === "127.0.0.1" || address === "::1";
}

function resolveTestTarget(env = process.env) {
    const host = typeof env.TEST_DB_HOST === "string" ? env.TEST_DB_HOST.trim().toLowerCase() : "";
    const database = typeof env.TEST_DB_NAME === "string" ? env.TEST_DB_NAME.trim() : "";
    if (!LOOPBACK_HOSTS.has(host)) {
        throw new Error("Refusing schema operation: set TEST_DB_HOST explicitly to a loopback host (localhost, 127.0.0.1, or ::1).");
    }
    if (!/(^|[_-])test($|[_-])/i.test(database) || /(^|[_-])prod(uction)?($|[_-])/i.test(database)) {
        throw new Error("Refusing schema operation: TEST_DB_NAME must contain a test segment and must not look like production.");
    }
    const rawPort = env.TEST_DB_PORT === undefined ? "5432" : String(env.TEST_DB_PORT);
    const port = Number(rawPort);
    if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error("TEST_DB_PORT must be a valid TCP port.");
    return {
        host,
        port,
        database,
        user: env.TEST_DB_USER || env.DB_USER || undefined,
        password: env.TEST_DB_PASSWORD ?? env.DB_PASSWORD ?? undefined
    };
}

function normalizeDefinition(value) {
    return value === null || value === undefined
        ? value
        : String(value).replace(/\bpublic\./g, "").replace(/\s+/g, " ").trim();
}

function normalizeConstraintDefinition(row) {
    let value = normalizeDefinition(row.definition);
    // PostgreSQL may render equivalent varchar-to-text casts differently after
    // a pg_dump/restore round trip. They do not change these check semantics.
    if (row.type === "c" && value !== null) {
        value = value.replace(/::character varying/g, "").replace(/::text\[\]/g, "").replace(/::text\b/g, "");
    }
    return value;
}

function compareRows(kind, expectedRows, actualRows, keyFields, comparedFields, errors) {
    const keyOf = row => keyFields.map(field => row[field]).join(".");
    const expected = new Map(expectedRows.map(row => [keyOf(row), row]));
    const actual = new Map(actualRows.map(row => [keyOf(row), row]));
    for (const key of expected.keys()) if (!actual.has(key)) errors.push(`missing ${kind}: ${key}`);
    for (const key of actual.keys()) if (!expected.has(key)) errors.push(`unexpected ${kind}: ${key}`);
    for (const [key, expectedRow] of expected) {
        const actualRow = actual.get(key);
        if (!actualRow) continue;
        const differences = [];
        for (const field of comparedFields) {
            const left = field === "definition" && kind === "constraint"
                ? normalizeConstraintDefinition(expectedRow)
                : field === "definition" || field === "default_expression" ? normalizeDefinition(expectedRow[field]) : expectedRow[field];
            const right = field === "definition" && kind === "constraint"
                ? normalizeConstraintDefinition(actualRow)
                : field === "definition" || field === "default_expression" ? normalizeDefinition(actualRow[field]) : actualRow[field];
            if (left !== right) differences.push(`${field} expected ${JSON.stringify(left)}, got ${JSON.stringify(right)}`);
        }
        if (differences.length) errors.push(`${kind} differs: ${key} (${differences.join("; ")})`);
    }
}

function compareSnapshots(expected, actual) {
    const errors = [];
    const expTables = [...expected.tables].sort();
    const actTables = [...actual.tables].sort();
    compareRows("table", expTables.map(name => ({ name })), actTables.map(name => ({ name })), ["name"], [], errors);
    compareRows("column", expected.columns, actual.columns, ["table_name", "column_name"], ["data_type", "not_null", "default_expression"], errors);
    compareRows("constraint", expected.constraints.filter(row => row.type !== "n"), actual.constraints, ["table_name", "name"], ["type", "definition"], errors);
    compareRows("index", expected.indexes, actual.indexes, ["table_name", "name"], ["definition"], errors);
    return errors;
}

async function readSnapshot(client) {
    // pg_dump sets an empty search_path. Reset it so catalog-rendered defaults and
    // constraint definitions are comparable with the canonical public-schema snapshot.
    await client.query("SET search_path TO public");
    const tables = await client.query(`SELECT c.relname AS name FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind IN ('r','p') ORDER BY c.relname`);
    const columns = await client.query(`SELECT c.relname AS table_name, a.attname AS column_name, format_type(a.atttypid,a.atttypmod) AS data_type, a.attnotnull AS not_null, pg_get_expr(d.adbin,d.adrelid) AS default_expression FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace JOIN pg_attribute a ON a.attrelid=c.oid LEFT JOIN pg_attrdef d ON d.adrelid=c.oid AND d.adnum=a.attnum WHERE n.nspname='public' AND c.relkind IN ('r','p') AND a.attnum>0 AND NOT a.attisdropped ORDER BY c.relname,a.attnum`);
    // Nullability is compared as a column property above; PostgreSQL 18 also
    // exposes it in pg_constraint, while older dumps do not, so omit type 'n'.
    const constraints = await client.query(`SELECT t.relname AS table_name, con.conname AS name, con.contype AS type, pg_get_constraintdef(con.oid,true) AS definition FROM pg_constraint con JOIN pg_class t ON t.oid=con.conrelid JOIN pg_namespace n ON n.oid=t.relnamespace WHERE n.nspname='public' AND con.contype <> 'n' ORDER BY t.relname,con.conname`);
    const indexes = await client.query(`SELECT t.relname AS table_name, i.relname AS name, pg_get_indexdef(ix.indexrelid) AS definition FROM pg_index ix JOIN pg_class t ON t.oid=ix.indrelid JOIN pg_class i ON i.oid=ix.indexrelid JOIN pg_namespace n ON n.oid=t.relnamespace WHERE n.nspname='public' ORDER BY t.relname,i.relname`);
    return {
        tables: tables.rows.map(row => row.name),
        columns: columns.rows,
        constraints: constraints.rows,
        indexes: indexes.rows
    };
}

async function verifySchema(client) {
    const actual = await readSnapshot(client);
    const errors = compareSnapshots(EXPECTED, actual);
    const ledger = await client.query("SELECT version FROM public.schema_migrations ORDER BY version").catch(() => ({ rows: [] }));
    const versions = ledger.rows.map(row => row.version);
    if (!versions.includes(BASELINE_VERSION)) errors.push(`missing schema ledger version: ${BASELINE_VERSION}`);
    for (const version of versions) if (version !== BASELINE_VERSION) errors.push(`unexpected schema ledger version: ${version}`);
    return { ok: errors.length === 0, errors, counts: { tables: actual.tables.length, columns: actual.columns.length, constraints: actual.constraints.length, indexes: actual.indexes.length } };
}

module.exports = { EXPECTED, BASELINE_VERSION, LOOPBACK_HOSTS, isLoopbackAddress, resolveTestTarget, compareSnapshots, readSnapshot, verifySchema };
