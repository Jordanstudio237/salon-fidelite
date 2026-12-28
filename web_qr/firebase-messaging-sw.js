// Service Worker pour les notifications push fidélité (salon-a1ff9.web.app)
self.addEventListener("install", () => {
  self.skipWaiting();
});

self.addEventListener("activate", (event) => {
  event.waitUntil(self.clients.claim());
});

self.addEventListener("push", (event) => {
  let payload = {
    title: "Votre visite est validée !",
    body: "Vos points fidélité ont été mis à jour.",
  };

  if (event.data) {
    try {
      const data = event.data.json();
      payload = {
        title: data.title || (data.notification && data.notification.title) || payload.title,
        body: data.body || (data.notification && data.notification.body) || payload.body,
      };
    } catch (_) {
      payload.body = event.data.text();
    }
  }

  event.waitUntil(
    self.registration.showNotification(payload.title, {
      body: payload.body,
      tag: "salon-fidelite-visit",
      renotify: true,
    })
  );
});

self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  event.waitUntil(
    self.clients.matchAll({ type: "window", includeUncontrolled: true }).then((list) => {
      if (list.length > 0) return list[0].focus();
      return self.clients.openWindow("./index.html");
    })
  );
});
