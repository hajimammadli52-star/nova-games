import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { chooseSave, createCloudStore, pack, unpack, SaveConflict } from '../web-account/cloud-store.mjs';

assert.equal(chooseSave({local: '', remote: null}), 'empty');
assert.equal(chooseSave({local: '', remote: {revision: 2}}), 'remote');
assert.equal(chooseSave({local: '{}', remote: {revision: 2, hash: 'cloud'}, marker: {hash: 'last'}, localHash: 'last'}), 'remote');
assert.equal(chooseSave({local: '{}', remote: {revision: 2, hash: 'cloud'}, marker: {revision: 2}, localHash: 'latest'}), 'local');
assert.equal(chooseSave({local: '{}', remote: {revision: 3, hash: 'cloud'}, marker: {revision: 2}, localHash: 'latest'}), 'conflict');

const raw = 'Xəritə və döyüş: ' + randomBytes(310000).toString('base64');
const parts = await pack(raw);
assert.ok(parts.length > 1);
assert.equal(await unpack(parts), raw);
await assert.rejects(() => unpack([undefined]));

const documents = new Map();
const adapter = {
    doc: (_db, ...segments) => segments.join('/'),
    async runTransaction(_db, callback) {
        const result = new Map(documents);
        const value = await callback({
            get: async path => ({data: () => documents.get(path)}),
            set: (path, data) => result.set(path, data),
            delete: path => result.delete(path),
        });
        for (const [key, value] of result) documents.set(key, value);
        for (const key of documents.keys()) if (!result.has(key)) documents.delete(key);
        return value;
    },
};
const store = createCloudStore(adapter, {});
assert.equal(await store.read('account-b'), null);
assert.equal(await store.write('account-a', 0, 'first', raw), 1);
assert.deepEqual(await store.read('account-a'), {revision: 1, hash: 'first', raw});
assert.equal(await store.write('account-a', 0, 'first', raw), 1);
await assert.rejects(() => store.write('account-a', 0, 'stale', 'old'), SaveConflict);
assert.equal(await store.read('account-b'), null);
assert.equal(await store.write('account-a', 1, 'second', 'Döyüş davam edir'), 2);
assert.deepEqual(await store.read('account-a'), {revision: 2, hash: 'second', raw: 'Döyüş davam edir'});
assert.equal(documents.size, 2);
console.log('PASS gzip/chunks, first save, isolation, optimistic conflicts, duplicate and restoring progress');
