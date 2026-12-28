"use strict";

require("dotenv").config({ quiet: true });
const fs = require("node:fs");
const path = require("node:path");
const { Client } = require("pg");
const { resolveTestTarget, isLoopbackAddress, verifySchema } = require("./schema-contract");

function quoteIdentifier(value) {
    return `"${String(value).replace(/"/g, '""')}"`;
}

async function connectAndAssertLocal(config) {
    const client = new Client(config);
    await client.connect();
    try {
        const result = await client.query("SELECT current_database() AS database, inet_server_addr()::text AS server_address");
        const row = result.rows[0];
        if (row.database !== config.database) throw new Error("Refusing schema operation: connected database identity does not match TEST_DB_NAME.");
        if (!isLoopbackAddress(row.server_address)) throw new Error("Refusing schema operation: PostgreSQL server address is not loopback.");
        return client;
    } catch (error) {
        await client.end().catch(() => {});
        throw error;
    }
}

async function printParity(client) {
    const result = await verifySchema(client);
    if (!result.ok) {
        throw new Error(`Schema parity failed:\n${result.errors.map(error => `- ${error}`).join("\n")}`);
    }
    console.log(`Schema parity passed (${result.counts.tables} tables, ${result.counts.columns} columns, ${result.counts.constraints} constraints, ${result.counts.indexes} indexes).`);
}

async function createTestDatabase(target) {
    const admin = new Client({ ...target, database: "postgres" });
    await admin.connect();
    try {
        const identity = await admin.query("SELECT inet_server_addr()::text AS server_address");
        if (!isLoopbackAddress(identity.rows[0].server_address)) {
            throw new Error("Refusing database creation: PostgreSQL server address is not loopback.");
        }
        const exists = await admin.query("SELECT 1 FROM pg_database WHERE datname = $1", [target.database]);
        if (exists.rowCount) throw new Error("Refusing database creation: target already exists; existing databases are never reset.");
        await admin.query(`CREATE DATABASE ${quoteIdentifier(target.database)}`);
        console.log(`Created fresh disposable database ${target.database}.`);
    } finally {
        await admin.end();
    }
}

async function bootstrap(target) {
    const client = await connectAndAssertLocal(target);
    try {
        const marker = await client.query("SELECT to_regclass('public.schema_migrations') AS relation");
        if (marker.rows[0].relation) {
            await printParity(client);
            console.log("Bootstrap already recorded; no schema changes made.");
            return;
        }
        const objects = await client.query(`SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind IN ('r','p','S','v','m','f') LIMIT 1`);
        if (objects.rowCount) throw new Error("Refusing bootstrap: target has public database objects but no verified bootstrap ledger. No changes made.");
        const sqlPath = path.join(__dirname, "../db/schema/bootstrap.sql");
        const sql = fs.readFileSync(sqlPath, "utf8");
        await client.query("BEGIN");
        try {
            await client.query("SELECT pg_advisory_xact_lock(73194721, 1)");
            const raced = await client.query("SELECT to_regclass('public.schema_migrations') AS relation");
            if (raced.rows[0].relation) throw new Error("Bootstrap state changed while waiting; refusing to continue.");
            await client.query(sql);
            await client.query("COMMIT");
        } catch (error) {
            await client.query("ROLLBACK").catch(() => {});
            throw error;
        }
        await printParity(client);
        console.log(`Initialized ${target.database} from the canonical bootstrap.`);
    } finally {
        await client.end();
    }
}

async function check(target) {
    const client = await connectAndAssertLocal(target);
    try { await printParity(client); }
    finally { await client.end(); }
}

async function main() {
    const command = process.argv[2];
    const target = resolveTestTarget(process.env);
    if (command === "create-test") return createTestDatabase(target);
    if (command === "bootstrap-test") return bootstrap(target);
    if (command === "check-test") return check(target);
    throw new Error("Use one of: create-test, bootstrap-test, check-test.");
}

main().catch(error => {
    console.error(error.message);
    process.exitCode = 1;
});
