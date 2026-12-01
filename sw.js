// 오프라인용 앱 껍데기 캐시. 기록 데이터(Supabase)는 캐시하지 않습니다.
const C = 'gymlog-v2';
const SHELL = ['./', './index.html', './config.js', './manifest.webmanifest', './icon-192.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(C).then(c => c.addAll(SHELL))); self.skipWaiting(); });
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== C).map(k => caches.delete(k)))));
  self.clients.claim();
});
self.addEventListener('fetch', e => {
  const req = e.request; if (req.method !== 'GET') return;
  const u = new URL(req.url);
  if (u.hostname.endsWith('supabase.co')) return;
  const keep = r => { if (r && r.ok) { const cp = r.clone(); caches.open(C).then(c => c.put(req, cp)); } return r; };
  if (u.origin === location.origin) {            // 내 파일: 네트워크 우선, 안 되면 캐시
    e.respondWith(fetch(req).then(keep).catch(() => caches.match(req).then(r => r || caches.match('./index.html'))));
  } else if (u.hostname === 'cdn.jsdelivr.net' || u.hostname.startsWith('fonts.g')) { // 라이브러리·폰트: 캐시 우선
    e.respondWith(caches.match(req).then(r => r || fetch(req).then(keep)));
  }
});
