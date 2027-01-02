// Kórdus · service worker: abre o app mesmo sem internet.
// A cada atualização do app, troque o número da versão abaixo (v1 → v2…)
// e o BUILD do app/index.html para o mesmo número: é assim que o app instalado percebe que há versão nova.
const CACHE = 'kordus-v41';
const SHELL = ['./', './index.html', './config.js', './manifest.webmanifest', './icons/kordus-192.png', './icons/kordus-512.png', './brand/kordus-o-laranja.svg', './brand/kordus-palavra-laranja.svg', './brand/kordus-palavra-papel.svg', './brand/kordus-palavra-preto.svg', './brand/kordus-o-preto.svg', './brand/kordus-o-papel.svg', './fonts/sans-400.woff2', './fonts/sans-500.woff2', './fonts/sans-600.woff2', './fonts/sans-700.woff2', './fonts/serif.woff2', './fonts/serif-italic.woff2'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL.map(u => new Request(u, { cache: 'reload' })))).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE && /^(kordus|agnus-coffee)-v/.test(k)).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  const u = new URL(e.request.url);
  if (e.request.method !== 'GET' || u.origin !== location.origin) return; // Supabase, IA e fontes vão direto à rede
  if (u.pathname.endsWith('/sw.js') || u.pathname.endsWith('.mp4')) return; // o filme toca em partes, direto da rede
  const req = e.request.mode === 'navigate' ? new Request(e.request.url, { cache: 'no-cache' }) : e.request; // a página nunca vem de cópia velha
  e.respondWith(fetch(req).then(r => { const copy = r.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); return r; }).catch(() => caches.match(e.request).then(r => r || caches.match('./index.html'))));
});
// Avisos: mostra a mensagem e, no toque, abre a retrospectiva (no app já aberto ou em uma janela nova)
self.addEventListener('push', e => {
  let m = {}; try { m = e.data.json(); } catch (x) {}
  e.waitUntil(self.registration.showNotification(m.titulo || 'Kórdus', { body: m.texto || '', icon: './icons/kordus-192.png', tag: m.tag || 'kordus', data: { url: m.url || './' }, lang: 'pt-BR' }));
});
self.addEventListener('notificationclick', e => {
  e.notification.close();
  const u = new URL((e.notification.data && e.notification.data.url) || './', self.registration.scope), destino = u.origin === location.origin ? u.href : self.registration.scope;
  e.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(l => {
    const c = l.find(x => x.url.startsWith(self.registration.scope) && !x.url.includes('admin'));
    if (!c) return self.clients.openWindow(destino);
    const v = u.searchParams.get('retro'); if (v) c.postMessage({ retro: v });
    return c.focus();
  }));
});
