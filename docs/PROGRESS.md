# App progress (2026-12-08)

Backend counterpart: `bijakbudget-api/docs/PROGRESS.md`.

## Done

| Requirement | Where in the app |
|---|---|
| Monthly starting budget | Beranda > "Isi anggaran" / "Ubah anggaran" |
| Record expenses | "Catat" button; tap an entry to edit or delete |
| Today's spending | Beranda |
| Budget on a certain date | Beranda > tap the date, or use the arrows |
| Assets | Aset tab |
| Gmail / Yahoo sign-in | Login screen |
| Registering | "Daftar" on the login screen; a 6-digit code by email proves the address before the account exists |
| Forgotten password | "Lupa kata sandi?" on the login screen: a 6-digit code by email, then a new password |
| Recurring bills and installments | + > Tagihan, or Akun > Tagihan rutin; "Bayar" records the expense and moves the due date on |
| Wallet balances | "Dibayar dari" / "Masuk ke" on a transaction; cash, bank and e-wallet assets |
| Budget carry-over | A month without a budget uses the latest earlier one; Beranda says which |
| Authenticator sync | Akun > Keamanan (QR, open in app, manual key, recovery codes) |
| Biometric | Akun > Keamanan. Locks on start and after 60 s in the background |
| Family | Akun > Keluarga |
| Personal or family | Pribadi / Keluarga switch (shown once in a family) |
| Edit profile and avatar | Akun > Edit profil |
| Categories and limits | Akun > Kategori |
| Transaction details | Tap a transaction: note, photo, Ubah, Hapus |
| Receipt photo | Catat / Ubah transaksi > Foto struk (camera or gallery) |
| Light, dark, system theme | Sun/moon in each tab header; Akun > Tampilan |
| Income/expense reports | Laporan tab: by month, year or date range |
| Export | Laporan > Ekspor (PDF or CSV) |
| Redesign | See [DESIGN.md](DESIGN.md) |

Bank / wallet connection was postponed as requested. Bank and e-wallet balances can be entered
manually as assets.

## Problems found in the previous code, now fixed

- The app read `category_id` / `member_id` while the API sent `categoryId` / `memberId`.
- The session token was never stored or sent.
- The login form was prefilled with a sample email and password.
- Mock data supplied the family name shown on screen.
- Gradle asked for an 8 GB heap; reduced to 3 GB (`android/gradle.properties`).

## Verification

- `flutter analyze`: no issues.
- `flutter test`: 47 tests against a fake server.
- A temporary test ran the app's API client and models against the real backend: passed.
- Screens were rendered to images and checked in light and dark.
- A release APK builds (arm64). Google sign-in needs its signing key's SHA-1 in Firebase; the debug
  key of the original development PC is registered.

- Web build served from a sub-path against the real API: registering, joining a family by code, and
  seeing the other member's new entry after returning to the app.

## Not verified

- iOS was not built (needs macOS). iPhones use the web app, which was not tried on a real iPhone.
- Google and Yahoo sign-in in a browser: needs the site in Firebase's authorized domains.
- Not run on a device: biometrics, camera roll, Google and Yahoo sign-in, authenticator hand-off.

## Next steps

1. Put the API online (see `docs/DEPLOY.md` in bijakbudget-api) and build the APK with its address.
   Set the repository variable `API_URL` so the web app is published for iPhones.
2. Work through the "not verified" list on a phone.
3. Before publishing in a store: a release signing key and its SHA-1 in Firebase.
