importScripts(
  "https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js",
);
importScripts(
  "https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js",
);

firebase.initializeApp({
  apiKey: "AIzaSyDplbqFAdOHr2sAbPxXbeeDErUw1fkgtps",
  authDomain: "project-mobile-gis.firebaseapp.com",
  projectId: "project-mobile-gis",
  storageBucket: "project-mobile-gis.firebasestorage.app",
  messagingSenderId: "298634036982",
  appId: "1:298634036982:web:56c175e5da735c2eadced7",
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  const { title, body } = payload.notification;
  self.registration.showNotification(title, { body });
});
