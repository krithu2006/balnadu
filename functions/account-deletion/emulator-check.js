'use strict';

const assert = require('node:assert/strict');
const {randomBytes} = require('node:crypto');
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
const {receiptKey} = require('./workflow');

const project = 'demo-balnadu-phase09a';
if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_AUTH_EMULATOR_HOST) {
  throw new Error('This test only runs against isolated emulators.');
}
initializeApp({projectId: project});

const authEmulator = 'http://' + process.env.FIREBASE_AUTH_EMULATOR_HOST;
const firestore = 'http://' + process.env.FIRESTORE_EMULATOR_HOST;
const functionsEmulator = 'http://127.0.0.1:5001/' + project + '/us-central1';
const db = getFirestore();

async function createAccount() {
  const response = await fetch(authEmulator + '/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo', {
    method: 'POST',
    headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({email: crypto.randomUUID() + '@example.test', password: crypto.randomUUID(), returnSecureToken: true}),
  });
  assert.ok(response.ok);
  return response.json();
}

function write(path, account) {
  return fetch(firestore + '/v1/projects/' + project + '/databases/(default)/documents/' + path, {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      ...(account && {Authorization: 'Bearer ' + account.idToken}),
    },
    body: JSON.stringify({fields: {synthetic: {booleanValue: true}}}),
  });
}

function request(account, body) {
  return fetch(functionsEmulator + '/requestAccountDeletion', {
    method: 'POST',
    headers: {'Content-Type': 'application/json', ...(account && {Authorization: 'Bearer ' + account.idToken})},
    body: JSON.stringify(body),
  });
}

(async () => {
  const [owner, other] = await Promise.all([createAccount(), createAccount()]);
  const ownerChild = 'users/' + owner.localId + '/children/child-a';
  const nested = ownerChild + '/records/quiz';
  const otherChild = 'users/' + other.localId + '/children/child-b';
  const receipt = randomBytes(32).toString('base64url');
  assert.equal((await write(ownerChild)).status, 403);
  assert.equal((await write(ownerChild, other)).status, 403);
  assert.equal((await write(ownerChild, owner)).status, 200);
  assert.equal((await write(nested, owner)).status, 200);
  assert.equal((await write(otherChild, other)).status, 200);
  assert.equal((await write('accountDeletionJobs/' + owner.localId, owner)).status, 403);
  const receiptDoc = db.doc('accountDeletionReceipts/' + receiptKey(receipt));
  assert.equal((await write(receiptDoc.path, owner)).status, 403);
  assert.equal((await request(null, {receipt: randomBytes(32).toString('base64url')})).status, 404);
  await db.doc('users/' + other.localId + '/metadata/main').set({
    profileIds: ['child-b'], removedChildIds: ['removed-child'],
  });
  assert.equal((await write('users/' + other.localId + '/children/removed-child', other)).status, 403);
  const recovery = await request(other, {recover: true});
  assert.equal(recovery.status, 200);
  assert.deepEqual(await recovery.json(), {state: 'no-request'});
  assert.equal((await request(other, {confirm: true, receipt: randomBytes(32).toString('base64url')})).status, 403);
  assert.equal((await write('accountDeletionRecoveryFences/' + other.localId, other)).status, 403);
  const expiredPending = randomBytes(32).toString('base64url');
  await db.doc('accountDeletionReceipts/' + receiptKey(expiredPending)).set({
    state: 'pending', expireAt: new Date(Date.now() - 1000),
  });
  assert.equal((await request(null, {receipt: expiredPending})).status, 404);
  assert.equal((await request(owner, {confirm: true, uid: other.localId})).status, 403);
  const [response, duplicate] = await Promise.all([
    request(owner, {confirm: true, receipt}),
    request(owner, {confirm: true, receipt}),
  ]);
  assert.equal(response.status, 202, await response.text());
  assert.ok([200, 202, 401].includes(duplicate.status));
  const early = await request(null, {receipt});
  assert.ok([200, 202].includes(early.status));
  assert.equal((await write(ownerChild, owner)).status, 403);
  const job = db.doc('accountDeletionJobs/' + owner.localId);
  let completed = false;
  for (let i = 0; i < 90; i++) {
    if ((await job.get()).get('state') === 'completed') {
      completed = true;
      break;
    }
    await new Promise(resolve => setTimeout(resolve, 500));
  }
  assert.ok(completed);
  assert.equal((await db.doc(ownerChild).get()).exists, false);
  assert.equal((await db.doc(nested).get()).exists, false);
  assert.equal((await db.doc(otherChild).get()).exists, true);
  await assert.rejects(getAuth().getUser(owner.localId), {code: 'auth/user-not-found'});
  assert.equal((await getAuth().getUser(other.localId)).uid, other.localId);
  const done = await request(null, {receipt});
  assert.equal(done.status, 200);
  assert.deepEqual(await done.json(), {state: 'completed'});
  assert.ok((await job.get()).get('expireAt').toMillis() > Date.now());
  await receiptDoc.update({expireAt: new Date(Date.now() - 1000)});
  assert.equal((await request(null, {receipt})).status, 404);
  console.log('Synthetic account deletion, nested data, Auth, cross-account isolation and stale writes passed.');
})().catch(error => { console.error(error); process.exitCode = 1; });
