/* NTTF BookSphere Admin - Production PWA Service Worker */
'use strict';

const SW_VERSION = '__BOOKSPHERE_SW_VERSION__';
const CACHE_PREFIX = 'booksphere-admin-';
const SHELL_CACHE = `${CACHE_PREFIX}shell-${SW_VERSION}`;
const RUNTIME_CACHE = `${CACHE_PREFIX}runtime-${SW_VERSION}`;

/* Replaced at build time by scripts/generate_sw_manifest.mjs; safe fallback included */
const PRECACHE_URLS = __BOOKSPHERE_PRECACHE_URLS__;

const STATIC_EXT_RE = /\.(?:js|mjs|wasm|css|png|jpg|jpeg|webp|svg|ico|woff2?|ttf|otf|json|mp4)$/i;

/* Sensitive endpoints and dynamic APIs that must NEVER be cached */
const BYPASS_HOSTS = [
  'firestore.googleapis.com',
  'identitytoolkit.googleapis.com',
  'securetoken.googleapis.com',
  'firebasestorage.googleapis.com',
  'firebasestorage.app',
  'firebaseapp.com',
  'firebaseio.com',
  'accounts.google.com',
  'apis.google.com',
  'oauth2.googleapis.com',
  'www.googleapis.com',
  'supabase.co',
  'supabase.in',
  'api.groq.com',
  'generativelanguage.googleapis.com',
];

function shouldBypassCache(url, request) {
  if (request.method !== 'GET') return true;
  if (request.headers && request.headers.has('Authorization')) return true;
  if (url.protocol !== 'http:' && url.protocol !== 'https:') return true;

  // Never cache local AI backend or auth/API endpoints
  if (url.pathname.startsWith('/__/auth/') || url.pathname.startsWith('/api/')) {
    return true;
  }
  if ((url.hostname === '127.0.0.1' || url.hostname === 'localhost') && url.port === '5000') {
    return true;
  }

  for (const host of BYPASS_HOSTS) {
    if (url.hostname === host || url.hostname.endsWith(`.${host}`)) {
      return true;
    }
  }

  return false;
}

function isAllowedRuntimeExternal(url) {
  return (
    url.hostname === 'fonts.googleapis.com' ||
    url.hostname === 'fonts.gstatic.com' ||
    url.hostname === 'cdnjs.cloudflare.com' ||
    url.hostname === 'www.gstatic.com'
  );
}

self.addEventListener('install', (event) => {
  const isFirstInstall = !self.registration.active;

  event.waitUntil(
    (async () => {
      const cache = await caches.open(SHELL_CACHE);
      const urls = Array.isArray(PRECACHE_URLS) && PRECACHE_URLS.length > 0
        ? PRECACHE_URLS
        : [
            './',
            './index.html',
            './manifest.json',
            './favicon.png',
            './flutter.js',
            './flutter_bootstrap.js',
            './main.dart.js',
            './version.json',
            './icons/Icon-192.png',
            './icons/Icon-512.png',
            './icons/Icon-maskable-192.png',
            './icons/Icon-maskable-512.png',
            './icons/apple-touch-icon.png',
          ];

      await Promise.allSettled(
        urls.map(async (assetUrl) => {
          try {
            const req = new Request(assetUrl, { cache: 'reload' });
            const res = await fetch(req);
            if (res && res.ok) {
              await cache.put(assetUrl, res);
            }
          } catch (_) {
            // Skip individual non-critical asset failures so SW install remains resilient
          }
        })
      );

      // Activate immediately only on initial install; subsequent updates wait for user "Update Now"
      if (isFirstInstall) {
        await self.skipWaiting();
      }
    })()
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(
        keys.map((key) => {
          if (key.startsWith(CACHE_PREFIX) && key !== SHELL_CACHE && key !== RUNTIME_CACHE) {
            return caches.delete(key);
          }
          return Promise.resolve();
        })
      );
      await self.clients.claim();
    })()
  );
});

self.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.type === 'SKIP_WAITING') {
    self.skipWaiting();
  } else if (data.type === 'GET_VERSION' && event.ports && event.ports[0]) {
    event.ports[0].postMessage({ version: SW_VERSION });
  }
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  const url = new URL(request.url);

  if (shouldBypassCache(url, request)) {
    return;
  }

  // SPA navigation requests: Network-first with cached app-shell fallback when offline
  if (request.mode === 'navigate') {
    event.respondWith(
      (async () => {
        try {
          const networkResponse = await fetch(request, { cache: 'no-cache' });
          if (networkResponse && networkResponse.ok) {
            const cache = await caches.open(SHELL_CACHE);
            cache.put('./index.html', networkResponse.clone()).catch(() => {});
          }
          return networkResponse;
        } catch (_) {
          const cachedShell =
            (await caches.match('./index.html', { ignoreSearch: true })) ||
            (await caches.match('/index.html', { ignoreSearch: true })) ||
            (await caches.match('./', { ignoreSearch: true }));
          if (cachedShell) {
            return cachedShell;
          }
          return new Response(
            '<!DOCTYPE html><html><body style="font-family:sans-serif;text-align:center;padding:48px;"><h2>NTTF BookSphere is Offline</h2><p>Please reconnect to the internet and reload.</p></body></html>',
            { status: 503, headers: { 'Content-Type': 'text/html; charset=utf-8' } }
          );
        }
      })()
    );
    return;
  }

  // Same-origin static assets & shell files
  if (url.origin === self.location.origin) {
    // Always fetch sw.js directly from network
    if (url.pathname.endsWith('/sw.js') || url.pathname === '/sw.js') {
      return;
    }

    event.respondWith(
      (async () => {
        const cached = await caches.match(request, { ignoreSearch: true });
        if (cached) {
          return cached;
        }

        try {
          const networkResponse = await fetch(request);
          if (
            networkResponse &&
            networkResponse.ok &&
            networkResponse.type === 'basic' &&
            (STATIC_EXT_RE.test(url.pathname) || url.pathname.includes('/assets/'))
          ) {
            const cache = await caches.open(RUNTIME_CACHE);
            cache.put(request, networkResponse.clone()).catch(() => {});
          }
          return networkResponse;
        } catch (_) {
          return new Response('', { status: 503, statusText: 'Offline' });
        }
      })()
    );
    return;
  }

  // Allowed static external libraries (Google Fonts, PDF.js, gstatic CanvasKit)
  if (isAllowedRuntimeExternal(url)) {
    event.respondWith(
      (async () => {
        const cached = await caches.match(request);
        if (cached) {
          return cached;
        }
        try {
          const networkResponse = await fetch(request);
          if (networkResponse && (networkResponse.ok || networkResponse.type === 'opaque')) {
            const cache = await caches.open(RUNTIME_CACHE);
            cache.put(request, networkResponse.clone()).catch(() => {});
          }
          return networkResponse;
        } catch (_) {
          return new Response('', { status: 503, statusText: 'Offline' });
        }
      })()
    );
  }
});

