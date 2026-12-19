// Service Worker: offline app shell + push notifications.
// The build stamps a unique id into the token below at every deploy, so the
// browser always sees a changed script and applies the new site silently.
const VERSION = 'nammy-__WEB_BUILD_ID__';
const SHELL_CACHE = `${VERSION}-shell`;
const RUNTIME_CACHE = `${VERSION}-runtime`;
// Audio cache is intentionally unversioned: app updates must not delete files
// the user already downloaded.
const AUDIO_CACHE = 'nammy-audio';
// Artwork is small (the app requests resized JPEGs) but numerous, so it gets
// its own bounded cache that survives shell updates.
const IMAGE_CACHE = 'nammy-images-v1';
const IMAGE_CACHE_LIMIT = 400;
const AUDIO_PREFIX = '/__offline_audio__/';
const SHELL_URLS = ['/', '/index.html', '/manifest.webmanifest', '/icon.svg'];
// Public key only — used to renew a Web Push subscription if the browser
// rotates it while the app is closed.
const VAPID_PUBLIC_KEY =
  'BIij6eq0bU5E9F5lYd7p7p0GPTdxMoJ2kQmaHhTlooV7j3AoK9DfEaRUr039F2hBD83jhLi31laZRgCdrjWbMe4';

function urlBase64ToUint8Array(base64String) {
  const padding = '='.repeat((4 - (base64String.length % 4)) % 4);
  const base64 = (base64String + padding).replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(base64);
  return Uint8Array.from(raw, (char) => char.charCodeAt(0));
}

function safeAppUrl(value) {
  if (typeof value === 'string' && value.startsWith('/') && !value.startsWith('//')) {
    return new URL(value, self.location.origin).href;
  }
  return new URL('/notifications', self.location.origin).href;
}

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(SHELL_CACHE)
      .then((cache) => cache.addAll(SHELL_URLS).catch(() => undefined))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((names) => Promise.all(
        names
          .filter((name) =>
            name.startsWith('nammy-') &&
            name !== SHELL_CACHE &&
            name !== RUNTIME_CACHE &&
            name !== AUDIO_CACHE &&
            name !== IMAGE_CACHE)
          .map((name) => caches.delete(name))
      ))
      .then(() => self.clients.claim())
  );
});

// Download fallback: some audio CDNs do not send CORS headers. A no-cors
// response is opaque, but Cache Storage can keep it and serve it to <audio>.
self.addEventListener('message', (event) => {
  const data = event.data || {};

  if (data.type === 'cache-audio') {
    const port = event.ports[0];
    event.waitUntil((async () => {
      try {
        const response = await fetch(new Request(data.url, { mode: 'no-cors', credentials: 'omit' }));
        const cache = await caches.open(AUDIO_CACHE);
        await cache.put(AUDIO_PREFIX + data.episodeId, response);
        port?.postMessage({ ok: true });
      } catch (err) {
        port?.postMessage({ ok: false, error: String(err) });
      }
    })());
  } else if (data.type === 'delete-audio') {
    event.waitUntil(
      caches.open(AUDIO_CACHE).then((cache) => cache.delete(AUDIO_PREFIX + data.episodeId))
    );
  }
});

async function pruneImageCache(cache) {
  const keys = await cache.keys();
  if (keys.length <= IMAGE_CACHE_LIMIT) return;
  // Cache.keys() is in insertion order, so the first entries are the oldest.
  await Promise.all(
    keys.slice(0, keys.length - IMAGE_CACHE_LIMIT).map((key) => cache.delete(key))
  );
}

// Keep the whole interface available without a connection.
// Audio files are handled separately in IndexedDB by the download manager.
self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;

  const url = new URL(request.url);

  // Files saved through the no-cors fallback.
  if (url.origin === self.location.origin && url.pathname.startsWith(AUDIO_PREFIX)) {
    event.respondWith(
      caches.match(request).then((cached) => cached || fetch(request))
    );
    return;
  }

  // Artwork: cache first. Resized covers rarely change and the proxy sends a
  // one-year cache header, so repeat visits and list scrolling stay instant.
  const isImageProxy = url.hostname === 'wsrv.nl' || url.hostname === 'images.weserv.nl';
  const isLocalImage = url.origin === self.location.origin &&
    /\.(png|jpe?g|webp|gif|svg|avif)$/i.test(url.pathname);
  if (isImageProxy || isLocalImage) {
    event.respondWith((async () => {
      const cache = await caches.open(IMAGE_CACHE);
      const cached = await cache.match(request);
      if (cached) return cached;
      try {
        const response = await fetch(request);
        // <img> requests are no-cors, so opaque responses are expected and are
        // valid Cache Storage entries for later image loads.
        if (response.ok || response.type === 'opaque') {
          await cache.put(request, response.clone());
          void pruneImageCache(cache);
        }
        return response;
      } catch (err) {
        return cached || Response.error();
      }
    })());
    return;
  }

  // App routes: network first, then the cached shell so any page opens offline.
  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request)
        .then((response) => {
          if (response.ok) {
            const copy = response.clone();
            caches.open(SHELL_CACHE).then((cache) => cache.put('/index.html', copy));
          }
          return response;
        })
        .catch(async () =>
          (await caches.match('/index.html')) ||
          (await caches.match('/')) ||
          Response.error()
        )
    );
    return;
  }

  // Built assets and icons: cache first, then refresh in the background.
  // Only cache built assets. Dev-server source modules are left alone so HMR
  // keeps working while developing.
  const isAsset =
    url.origin === self.location.origin &&
    (url.pathname.startsWith('/assets/') ||
      ['/icon.svg', '/manifest.webmanifest', '/favicon.ico', '/first-episodes.json'].includes(url.pathname) || url.pathname.startsWith('/quickplay/'));

  if (isAsset) {
    const hashedBuildAsset = url.pathname.startsWith('/assets/');
    if (hashedBuildAsset) {
      event.respondWith(
        caches.match(request).then((cached) =>
          cached || fetch(request).then((response) => {
            if (response.ok) {
              const copy = response.clone();
              caches.open(RUNTIME_CACHE).then((cache) => cache.put(request, copy));
            }
            return response;
          }).catch(() => Response.error())
        )
      );
    } else {
      event.respondWith(
        caches.match(request).then((cached) => {
          const network = fetch(request)
            .then((response) => {
              if (response.ok) {
                caches.open(RUNTIME_CACHE).then((cache) => cache.put(request, response.clone()));
              }
              return response;
            })
            .catch(() => cached || Response.error());
          return cached || network;
        })
      );
    }
  }
});

// Push notifications: never let a malformed payload suppress the notification.
self.addEventListener('push', (event) => {
  let payload = {};
  if (event.data) {
    try {
      payload = event.data.json() || {};
    } catch {
      payload = { title: 'صدى', body: event.data.text() };
    }
  }

  const title = typeof payload.title === 'string' && payload.title.trim()
    ? payload.title.trim().slice(0, 200)
    : 'صدى';
  const body = typeof payload.body === 'string' && payload.body.trim()
    ? payload.body.trim().slice(0, 500)
    : 'إشعار جديد من صدى';
  const options = {
    body,
    icon: '/icon-192.png',
    badge: '/icon-192.png',
    dir: 'rtl',
    lang: 'ar',
    tag: typeof payload.tag === 'string' && payload.tag ? payload.tag : `sada-${payload.type || 'notification'}`,
    renotify: true,
    vibrate: [200, 100, 200],
    timestamp: typeof payload.timestamp === 'number' ? payload.timestamp : Date.now(),
    data: {
      url: safeAppUrl(payload.url),
      type: payload.type || null,
    },
  };

  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const url = safeAppUrl(event.notification.data?.url);
  event.waitUntil((async () => {
    const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const client of clients) {
      if (new URL(client.url).origin !== self.location.origin) continue;
      if ('focus' in client) await client.focus();
      if ('navigate' in client) {
        await client.navigate(url);
        return;
      }
      if (client.postMessage) client.postMessage({ type: 'navigate', url });
      return;
    }
    if (self.clients.openWindow) await self.clients.openWindow(url);
  })());
});

// If the browser replaces the subscription while the app is closed, recreate
// it and hand the new one to the app so the server never keeps a dead endpoint.
self.addEventListener('pushsubscriptionchange', (event) => {
  event.waitUntil((async () => {
    try {
      const subscription = await self.registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY),
      });
      const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
      for (const client of clients) {
        client.postMessage({ type: 'push-subscription-renewed', subscription: subscription.toJSON() });
      }
    } catch (error) {
      const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
      for (const client of clients) client.postMessage({ type: 'push-subscription-lost' });
    }
  })());
});
