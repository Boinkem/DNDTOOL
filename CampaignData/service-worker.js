// Minimal service worker — its only job is to exist, which is one of the
// requirements Chrome/Android (and iOS 16.4+) check before offering
// "Install app" / allowing standalone display mode. It doesn't cache your
// game data or interfere with it in any way; /data, /characters, and every
// other API call pass straight through untouched.
const CACHE_NAME = 'calthera-app-shell-v1';
const SHELL_FILES = ['./', './index.html', './manifest.json'];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME).then((cache) => cache.addAll(SHELL_FILES)).catch(() => {})
  );
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((names) => Promise.all(
        names.filter((n) => n !== CACHE_NAME).map((n) => caches.delete(n))
      ))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  // Only ever serve the shell files below from cache, and only as a
  // fallback if the network fails (e.g. briefly offline). Everything
  // else -- /data, /characters, avatars, all API calls -- always goes
  // straight to the network, never the cache, so your live campaign
  // data is never served stale.
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname !== '/' && url.pathname !== '/index.html' && url.pathname !== '/manifest.json') return;

  event.respondWith(
    fetch(event.request).catch(() => caches.match(event.request))
  );
});
