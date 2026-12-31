# Setup

```bash
flutter pub get
flutter run --dart-define=API_URL=http://192.168.18.69:8080
```
`API_URL` defaults to that LAN address. The Android emulator uses `http://10.0.2.2:8080`.

- Google and Yahoo sign-in need the signing key's SHA-1 in the Firebase project.
- Yahoo also needs its provider enabled (API `docs/SETUP.md`).
- Biometrics need a fingerprint or face enrolled on the device.
- Web: `.github/workflows/web.yml` publishes `master` to Firebase Hosting, at
  `https://bijakbudget.web.app`. It needs the repository variable `API_URL` and the secret
  `FIREBASE_SERVICE_ACCOUNT`; the API needs the site in `CORS_ORIGINS`, and Firebase needs it under
  Authentication > Settings > Authorized domains.
- iPhone: open the web app in Safari, Share > Add to Home Screen, then sign in from the icon.
- Tests: `flutter test`
