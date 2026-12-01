'use strict';

const SCOPE = self.registration.scope;
const CACHE = 'balnadu-static-v1-' + SCOPE;
const SHELL = new URL('index.html', SCOPE).href;
const BOOTSTRAP = new URL('flutter_bootstrap.js', SCOPE).href;

self.addEventListener('install', event => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE);
    await cache.addAll([SHELL, BOOTSTRAP]);
    await self.skipWaiting();
  })());
});
self.addEventListener('activate', event => event.waitUntil((async () => {
  const names = await caches.keys();
  await Promise.all(names.filter(name => name.startsWith('balnadu-static-v1-'))
    .map(async name => {
      const cache = await caches.open(name);
      for (const request of await cache.keys()) {
        const path = new URL(request.url).pathname;
        if (/\/assets\/assets\/audio\/(?:read_along|stories\/bahubali)\//i.test(path)) {
          await cache.delete(request);
        }
      }
    }));
  await self.clients.claim();
})()));

async function loadStatic(request, key, immutable) {
  const cache = await caches.open(CACHE).catch(() => null);
  const cached = await cache?.match(key).catch(() => undefined);
  if (immutable && cached) return cached;
  try {
    const response = await fetch(request);
    if (response.ok && response.status === 200 && cache) {
      try {
        await cache.put(key, response.clone());
      } catch (_) {
        // Storage can be unavailable or full.
      }
    }
    return response;
  } catch (error) {
    if (cached) return cached;
    throw error;
  }
}

self.addEventListener('fetch', event => {
  const request = event.request;
  if (request.method !== 'GET' || !request.url.startsWith(SCOPE) ||
      request.headers.has('range')) return;

  const url = new URL(request.url);
  const path = url.pathname.slice(new URL(SCOPE).pathname.length);
  if (request.mode === 'navigate' && (path === '' || path === 'index.html')) {
    event.respondWith(loadStatic(request, SHELL, false));
    return;
  }
  if (!/^(?:assets\/|canvaskit\/|icons\/|main\.dart\.(?:js|wasm|mjs)$|flutter_bootstrap\.js$|manifest\.json$|favicon\.png$)/.test(path)) {
    return;
  }
  event.respondWith(loadStatic(request, request.url, false));
});

