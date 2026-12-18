const CACHE_NAME = 'chocoletty-offline-v2';
const VIDEO_CACHE = 'chocoletty-videos-v1';

const CORE_ASSETS = [
  '/user',
  '/admin',
  '/manifest.webmanifest',
  '/icon.svg',
  '/assets/kunafa_bar.jpg',
  '/assets/dark_bar.jpg',
  '/assets/hazelnut_bar.jpg',
  '/assets/ruby_bark.jpg',
  '/assets/truffle_box.jpg',
  '/assets/caramel_tin.jpg',
  '/vendor/tailwindcss.min.js',
  'https://unpkg.com/leaflet@1.9.4/dist/leaflet.css',
  'https://unpkg.com/leaflet@1.9.4/dist/leaflet.js'
];

const inFlightVideos = new Set();

function isVideoPath(pathname) {
  const lower = pathname.toLowerCase();
  return lower.endsWith('.mp4') || lower.endsWith('.webm') || lower.endsWith('.mov') || lower.endsWith('.m4v');
}

async function cacheSingleVideo(pathname) {
  if (!pathname || pathname.startsWith('/uploads/offline_') || inFlightVideos.has(pathname)) return false;
  inFlightVideos.add(pathname);
  try {
    const vCache = await caches.open(VIDEO_CACHE);
    const existing = await vCache.match(pathname);
    if (existing) return true;
    const res = await fetch(pathname, { cache: 'no-store' });
    if (res && res.status === 200) {
      await vCache.put(pathname, res);
      return true;
    }
  } catch (_) {
  } finally {
    inFlightVideos.delete(pathname);
  }
  return false;
}

async function serveVideoFromCache(req, cachedRes) {
  const rangeHeader = req.headers.get('range');
  if (!rangeHeader) return cachedRes;
  const buf = await cachedRes.arrayBuffer();
  const total = buf.byteLength;
  const match = /bytes=(\d+)-(\d*)/.exec(rangeHeader);
  if (!match || total === 0) return cachedRes;
  const start = Math.min(parseInt(match[1], 10), Math.max(0, total - 1));
  const end = match[2] ? Math.min(parseInt(match[2], 10), total - 1) : total - 1;
  if (start > end) {
    return new Response(null, {
      status: 416,
      headers: { 'Content-Range': `bytes */${total}` }
    });
  }
  const slice = buf.slice(start, end + 1);
  const contentType = cachedRes.headers.get('Content-Type') || 'video/mp4';
  return new Response(slice, {
    status: 206,
    statusText: 'Partial Content',
    headers: {
      'Content-Type': contentType,
      'Content-Range': `bytes ${start}-${end}/${total}`,
      'Content-Length': String(slice.byteLength),
      'Accept-Ranges': 'bytes',
    },
  });
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await Promise.allSettled(
      CORE_ASSETS.map(async (url) => {
        try {
          const req = url.startsWith('http') ? new Request(url, { mode: 'no-cors' }) : new Request(url, { cache: 'reload' });
          const res = await fetch(req);
          if (res && (res.ok || res.type === 'opaque')) {
            await cache.put(url, res);
          }
        } catch (_) {}
      })
    );
    self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const keys = await caches.keys();
    await Promise.all(keys.filter(k => k !== CACHE_NAME && k !== VIDEO_CACHE).map(k => caches.delete(k)));
    await self.clients.claim();
  })());
});

self.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.type === 'CACHE_VIDEOS' && Array.isArray(data.urls)) {
    event.waitUntil((async () => {
      const unique = [...new Set(data.urls.filter(u => typeof u === 'string' && u.startsWith('/uploads/')))];
      let cachedCount = 0;
      for (const u of unique) {
        const ok = await cacheSingleVideo(u);
        if (ok) cachedCount++;
      }
      const clients = await self.clients.matchAll({ includeUncontrolled: true });
      for (const c of clients) {
        c.postMessage({ type: 'VIDEO_CACHE_STATUS', cachedCount, totalCount: unique.length });
      }
    })());
  }
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);

  // Offline & Range-aware video caching/streaming
  if (url.origin === self.location.origin && isVideoPath(url.pathname)) {
    event.respondWith((async () => {
      const vCache = await caches.open(VIDEO_CACHE);
      const cached = await vCache.match(url.pathname);
      if (cached) {
        return serveVideoFromCache(req, cached);
      }
      try {
        const netRes = await fetch(req);
        if (netRes.status === 200) {
          vCache.put(url.pathname, netRes.clone()).catch(() => {});
        } else if (netRes.status === 206) {
          cacheSingleVideo(url.pathname);
        }
        return netRes;
      } catch (_) {
        const retryCached = await vCache.match(url.pathname);
        if (retryCached) return serveVideoFromCache(req, retryCached);
        return new Response('', { status: 503 });
      }
    })());
    return;
  }

  // Network-first for HTML pages and /api/state
  if (
    url.origin === self.location.origin &&
    (url.pathname === '/' || url.pathname === '/user' || url.pathname === '/user/' || url.pathname === '/admin' || url.pathname === '/admin/' || url.pathname === '/api/state')
  ) {
    event.respondWith((async () => {
      const cache = await caches.open(CACHE_NAME);
      const cacheKey = url.pathname === '/' ? '/user' : url.pathname.replace(/\/$/, '');
      try {
        const networkRes = await fetch(req);
        if (networkRes && networkRes.ok) {
          cache.put(cacheKey, networkRes.clone());
        }
        return networkRes;
      } catch (_) {
        const cached = await cache.match(cacheKey) || await cache.match('/user');
        if (cached) return cached;
        return new Response('Offline — Chocoletty Treat cache not yet saved on this device.', {
          status: 503,
          headers: { 'Content-Type': 'text/plain; charset=utf-8' }
        });
      }
    })());
    return;
  }

  // Cache-first with background refresh for images, scripts, stylesheets, and icons
  if (
    url.origin === self.location.origin && (url.pathname.startsWith('/assets/') || url.pathname.startsWith('/uploads/') || url.pathname.startsWith('/vendor/') || url.pathname === '/manifest.webmanifest' || url.pathname === '/icon.svg') ||
    url.hostname === 'unpkg.com'
  ) {
    event.respondWith((async () => {
      const cache = await caches.open(CACHE_NAME);
      const vCache = await caches.open(VIDEO_CACHE);
      const cached = (await cache.match(url.pathname)) || (await cache.match(req)) || (await vCache.match(url.pathname));
      if (url.pathname.startsWith('/uploads/offline_')) {
        return cached || new Response('', { status: 404 });
      }
      const fetchPromise = fetch(req).then((res) => {
        if (res && (res.ok || res.type === 'opaque')) {
          cache.put(req, res.clone());
        }
        return res;
      }).catch(() => null);

      if (cached) return cached;
      const net = await fetchPromise;
      if (net) return net;
      return new Response('', { status: 404 });
    })());
  }
});
