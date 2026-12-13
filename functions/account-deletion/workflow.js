'use strict';

const {createHash} = require('node:crypto');
const recentSignInSeconds = 300;
const receiptLifetimeMs = 7 * 24 * 60 * 60 * 1000;

function receiptKey(value) {
  return typeof value === 'string' && /^[A-Za-z0-9_-]{43}$/.test(value)
    ? createHash('sha256').update(value).digest('hex') : null;
}

function receiptState(receipt, now) {
  if (!receipt || receipt.expireAt.toMillis() <= now) return null;
  return receipt.state === 'completed' ? 'completed' : 'pending';
}

function requestOwner(identity, body, nowSeconds) {
  if (!identity?.uid || !Number.isInteger(identity.auth_time) ||
      nowSeconds - identity.auth_time > recentSignInSeconds ||
      identity.auth_time > nowSeconds + 30) {
    return null;
  }
  if (body?.recover === true && Object.keys(body).length === 1) return identity.uid;
  if (!body || body.confirm !== true ||
      Object.keys(body).some(key => key !== 'confirm' && key !== 'receipt') ||
      (Object.hasOwn(body, 'receipt') && !receiptKey(body.receipt))) {
    return null;
  }
  return identity.uid;
}

async function completeDeletion(uid, store) {
  await store.deleteWorkspace(uid);
  try {
    await store.deleteIdentity(uid);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }
  await store.markComplete(uid);
}

module.exports = {requestOwner, completeDeletion, receiptKey, receiptState, receiptLifetimeMs};
