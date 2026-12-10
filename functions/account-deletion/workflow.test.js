'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {requestOwner, completeDeletion} = require('./workflow');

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
  await completeDeletion('owner', store);
  await completeDeletion('owner', store);
  assert.deepEqual(documents, new Set(['other', 'other/child']));
  assert.deepEqual(accounts, new Set(['other']));
  assert.deepEqual(completed, new Set(['owner']));
});
