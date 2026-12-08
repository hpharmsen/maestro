// The service worker of the Maestro web app: shows a notification for every push and opens its deep link.
'use strict';

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', event => event.waitUntil(self.clients.claim()));

// iOS ends the subscription after a push without a notification, so every push shows one.
self.addEventListener('push', event => {
  let data = {};
  try { data = event.data ? event.data.json() : {}; } catch (_) { /* an unreadable payload still gives a notification */ }
  event.waitUntil(self.registration.showNotification(data.title || 'Maestro', {
    body: 'Claude wacht op je',
    tag: data.url || 'maestro',
    data: { url: data.url || '/' },
  }));
});

// Opens the app on the pane of the notification, or brings an open app forward and sends it there.
self.addEventListener('notificationclick', event => {
  event.notification.close();
  const url = new URL(event.notification.data.url, self.location.origin).href;
  event.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(windows => {
    const open = windows[0];
    if (!open) return self.clients.openWindow(url);
    open.postMessage({ url });
    return open.focus();
  }));
});
