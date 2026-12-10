'use strict';

const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {FieldValue, Timestamp, getFirestore} = require('firebase-admin/firestore');
const {onRequest} = require('firebase-functions/v2/https');
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {requestOwner, completeDeletion} = require('./workflow');

initializeApp();
const jobs = () => getFirestore().collection('accountDeletionJobs');

exports.requestAccountDeletion = onRequest({cors: false}, async (req, res) => {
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
  try {
    const state = await getFirestore().runTransaction(async transaction => {
      const current = await transaction.get(job);
      if (current.exists) return current.get('state');
      transaction.create(job, {state: 'pending', requestedAt: FieldValue.serverTimestamp()});
      return 'pending';
    });
    return res.status(state === 'completed' ? 200 : 202).json({state});
  } catch {
    return res.status(503).json({state: 'unavailable'});
  }
});

exports.processAccountDeletion = onDocumentCreated({
  document: 'accountDeletionJobs/{uid}',
  retry: true,
}, async event => {
  const uid = event.params.uid;
  const job = jobs().doc(uid);
  if ((await job.get()).get('state') !== 'pending') return;
  await completeDeletion(uid, {
    deleteWorkspace: uid => getFirestore().recursiveDelete(getFirestore().collection('users').doc(uid)),
    deleteIdentity: uid => getAuth().deleteUser(uid),
    markComplete: uid => jobs().doc(uid).update({
      state: 'completed',
      completedAt: FieldValue.serverTimestamp(),
      // Keep the write lock past the lifetime of any already-issued ID token.
      expireAt: Timestamp.fromMillis(Date.now() + 24 * 60 * 60 * 1000),
    }),
  });
});
