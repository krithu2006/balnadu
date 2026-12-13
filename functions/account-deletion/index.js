'use strict';

const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {FieldValue, Timestamp, getFirestore} = require('firebase-admin/firestore');
const {onRequest} = require('firebase-functions/v2/https');
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {onSchedule} = require('firebase-functions/v2/scheduler');
const {requestOwner, completeDeletion, receiptKey, receiptState, receiptLifetimeMs} = require('./workflow');

initializeApp();
const jobs = () => getFirestore().collection('accountDeletionJobs');
const receipts = () => getFirestore().collection('accountDeletionReceipts');
let budgetSince = 0;
let lookupCount = 0;

exports.requestAccountDeletion = onRequest({cors: false, maxInstances: 5}, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const origin = req.get('Origin');
  if (origin) {
    if (origin !== process.env.BALNADU_WEB_ORIGIN) return res.sendStatus(403);
    res.vary('Origin');
    res.set('Access-Control-Allow-Origin', origin);
    if (req.method === 'OPTIONS') {
      res.set('Access-Control-Allow-Methods', 'POST');
      res.set('Access-Control-Allow-Headers', 'Authorization, Content-Type');
      return res.sendStatus(204);
    }
  }
  if (req.method !== 'POST' || !req.is('application/json')) {
    return res.status(405).json({state: 'invalid-request'});
  }
  if (req.body && Object.keys(req.body).length === 1 && Object.hasOwn(req.body, 'receipt')) {
    const now = Date.now();
    if (now - budgetSince >= 60000) {
      budgetSince = now;
      lookupCount = 0;
    }
    if (++lookupCount > 300) return res.status(429).json({state: 'unavailable'});
    const key = receiptKey(req.body.receipt);
    try {
      const state = key ? receiptState((await receipts().doc(key).get()).data(), now) : null;
      return res.status(state === 'completed' ? 200 : state ? 202 : 404)
        .json({state: state || 'unavailable'});
    } catch {
      return res.status(503).json({state: 'unavailable'});
    }
  }
  const credential = /^Bearer (\S+)$/.exec(req.get('Authorization') || '');
  let identity;
  try {
    if (credential) identity = await getAuth().verifyIdToken(credential[1], true);
  } catch {
    return res.status(401).json({state: 'verification-required'});
  }
  const uid = requestOwner(identity, req.body, Math.floor(Date.now() / 1000));
  if (!uid) return res.status(403).json({state: 'verification-required'});

  const job = jobs().doc(uid);
  const fence = getFirestore().collection('accountDeletionRecoveryFences').doc(uid);
  const key = receiptKey(req.body.receipt);
  try {
    const state = await getFirestore().runTransaction(async transaction => {
      const current = await transaction.get(job);
      if (req.body.recover === true) {
        if (current.exists) return current.get('state');
        const cutoff = Math.floor(Date.now() / 1000);
        transaction.set(fence, {
          cutoff,
          expireAt: Timestamp.fromMillis((cutoff + 600) * 1000),
        });
        return 'no-request';
      }
      if (current.exists) return (current.get('receiptKey') || null) === key
        ? current.get('state') : 'conflict';
      const barrier = await transaction.get(fence);
      if (barrier.exists && identity.auth_time <= barrier.get('cutoff')) {
        return 'verification-required';
      }
      if (key) transaction.create(receipts().doc(key), {
        state: 'pending',
        expireAt: Timestamp.fromMillis(Date.now() + receiptLifetimeMs),
      });
      transaction.create(job, {state: 'pending', receiptKey: key, requestedAt: FieldValue.serverTimestamp()});
      return 'pending';
    });
    const code = {
      completed: 200, 'no-request': 200, conflict: 409, 'verification-required': 403,
    }[state] || 202;
    return res.status(code).json({state});
  } catch {
    return res.status(503).json({state: 'unavailable'});
  }
});

async function processDeletion(uid) {
  const job = jobs().doc(uid);
  if ((await job.get()).get('state') !== 'pending') return;
  await completeDeletion(uid, {
    deleteWorkspace: uid => getFirestore().recursiveDelete(getFirestore().collection('users').doc(uid)),
    deleteIdentity: uid => getAuth().deleteUser(uid),
    markComplete: () => getFirestore().runTransaction(async transaction => {
      const current = await transaction.get(job);
      if (current.get('state') !== 'pending') return;
      const key = current.get('receiptKey');
      const receipt = key ? receipts().doc(key) : null;
      const receiptSnapshot = receipt ? await transaction.get(receipt) : null;
      if (receiptSnapshot?.exists) transaction.update(receipt, {state: 'completed'});
      transaction.update(job, {
        state: 'completed',
        completedAt: FieldValue.serverTimestamp(),
        // Keep the write lock past the lifetime of any already-issued ID token.
        expireAt: Timestamp.fromMillis(Date.now() + receiptLifetimeMs),
      });
    }),
  });
}

exports.processAccountDeletion = onDocumentCreated({
  document: 'accountDeletionJobs/{uid}',
  retry: true,
}, event => processDeletion(event.params.uid));

exports.retryAccountDeletions = onSchedule({
  schedule: 'every 30 minutes',
  maxInstances: 1,
  timeoutSeconds: 540,
}, async () => {
  // Stream pending work so that an individual failing job never blocks later jobs.
  for await (const job of jobs().where('state', '==', 'pending').stream()) {
    try {
      await processDeletion(job.id);
    } catch {
      console.error('Account deletion retry failed');
    }
  }
});
