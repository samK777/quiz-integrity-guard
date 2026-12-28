"use strict";

require("../server");
const test = require("node:test");
const assert = require("node:assert/strict");
const { Client } = require("pg");
const { resolveTestTarget, isLoopbackAddress, verifySchema } = require("../scripts/schema-contract");

test("fresh isolated test database matches the canonical schema and ledger", async () => {
    assert.equal(process.env.NODE_ENV, "test");
    const target = resolveTestTarget(process.env);
    const client = new Client(target);
    await client.connect();
    try {
        const identity = await client.query("SELECT current_database() AS database, inet_server_addr()::text AS server_address");
        assert.equal(identity.rows[0].database, target.database);
        assert.equal(isLoopbackAddress(identity.rows[0].server_address), true);
        const result = await verifySchema(client);
        assert.deepEqual(result.errors, []);
        assert.equal(result.ok, true);
    } finally {
        await client.end();
    }
});
