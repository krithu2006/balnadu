'use strict';

const recentSignInSeconds = 300;

function requestOwner(identity, body, nowSeconds) {
  if (!identity?.uid || !Number.isInteger(identity.auth_time) ||
      nowSeconds - identity.auth_time > recentSignInSeconds ||
      identity.auth_time > nowSeconds + 30) {
    return null;
  }
  if (!body || Object.keys(body).length !== 1 || body.confirm !== true) {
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

module.exports = {requestOwner, completeDeletion};
