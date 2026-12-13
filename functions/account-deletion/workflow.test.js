'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {requestOwner, completeDeletion, receiptKey, receiptState} = require('./workflow');

test('receipt keys are hashed and expired states are unavailable', () => {
  assert.equal(receiptKey('short'), null);
  assert.match(receiptKey('a'.repeat(43)), /^[0-9a-f]{64}$/);
  assert.equal(receiptState({state: 'completed', expireAt: {toMillis: () => 12}}, 12), null);
  assert.equal(receiptState({state: 'completed', expireAt: {toMillis: () => 12}}, 11), 'completed');
  assert.equal(receiptState({state: 'pending', expireAt: {toMillis: () => 12}}, 11), 'pending');
});

test('only a fresh verified owner can submit and a target UID is rejected', () => {
  const owner = {uid: 'owner', auth_time: 900};
  assert.equal(requestOwner(owner, {confirm: true}, 1000), 'owner');
  assert.equal(requestOwner(owner, {confirm: true, uid: 'other'}, 1000), null);
  assert.equal(requestOwner(owner, {confirm: true}, 1300), null);
  assert.equal(requestOwner(null, {confirm: true}, 1000), null);
  assert.equal(requestOwner(owner, {confirm: false}, 1000), null);
});

test('workspace failure leaves Auth and completion untouched; retry is safe', async () => {
  const accounts = new Set(['owner', 'other']);
  const documents = new Set(['owner', 'owner/child/deep', 'other', 'other/child']);
  const completed = new Set();
  let interrupted = true;
  const store = {
    async deleteWorkspace(uid) {
      for (const path of [...documents]) {
        if (path === uid || path.startsWith(uid + '/')) documents.delete(path);
        if (interrupted) throw new Error('interrupted');
      }
    },
    async deleteIdentity(uid) {
      if (!accounts.delete(uid)) throw Object.assign(new Error(), {code: 'auth/user-not-found'});
    },
    async markComplete(uid) {completed.add(uid);},
  };
  await assert.rejects(completeDeletion('owner', store), /interrupted/);
  assert.deepEqual(accounts, new Set(['owner', 'other']));
  assert.equal(completed.size, 0);
  interrupted = false;
  await Promise.all([
    completeDeletion('owner', store),
    completeDeletion('owner', store),
  ]);
  assert.deepEqual(documents, new Set(['other', 'other/child']));
  assert.deepEqual(accounts, new Set(['other']));
  assert.deepEqual(completed, new Set(['owner']));
});

test('worker retries when Auth is gone but completion was interrupted', async () => {
  let identity = true;
  let marks = 0;
  const store = {
    async deleteWorkspace() {},
    async deleteIdentity() {
      if (!identity) throw Object.assign(new Error(), {code: 'auth/user-not-found'});
      identity = false;
    },
    async markComplete() {
      if (++marks === 1) throw new Error('unavailable');
    },
  };
  await assert.rejects(completeDeletion('owner', store), /unavailable/);
  assert.equal(identity, false);
  await completeDeletion('owner', store);
  assert.equal(marks, 2);
});
