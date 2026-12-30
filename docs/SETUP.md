# Setup

```bash
flutter pub get
flutter run --dart-define=API_URL=http://192.168.18.69:8080
```
`API_URL` defaults to that LAN address. The Android emulator uses `http://10.0.2.2:8080`.

- Google and Yahoo sign-in need the signing key's SHA-1 in the Firebase project.
- Yahoo also needs its provider enabled (API `docs/SETUP.md`).
- Biometrics need a fingerprint or face enrolled on the device.
- Web build: set `CORS_ORIGINS` on the API.
- Tests: `flutter test`
