# TSun Controller — Android App

**TSun Controller** is the official Android companion for the TSun FF Likes
Controller dashboard. It is built with **Flutter / Dart** and gives the owner
the full dashboard on their phone: send likes, manage scheduled jobs, browse
history, analytics, accounts/token health and live logs.

- Package: `me.tsunstudio.tsuncontroller`
- Version: `1.2.0+8`
- Server (default): `https://likes.tsunstudio.cyou` — changeable in Settings

## Screenshots

<!-- Add screenshots under docs/screenshots/ -->

## Features

- **Login** — owner username/password against your own server; session
  persisted (cookie only), 401 returns you to login, 429 handled.
- **Overview** — likes today/total, runs, active jobs, token health,
  accounts, uptime, 7-day chart, quick actions (refresh/force-refresh tokens,
  clear cache, new job, send likes).
- **Send Likes** — UID + server (PK, IND, BR, US, SAC, NA, BD, RU), player
  lookup preview with avatar, result card (before → after, API/external/local
  split, remains), recent sends.
- **Jobs** — list with avatars, enable/disable, run now, logs, delete,
  create/edit form with the same validation rules as the server
  (UID 5–15 digits, interval 1–4320, daily time HH:MM, max runs 0–10000,
  target likes 0–100000000).
- **History** — search + filters (server, source, days), pagination,
  delete single entry, wipe all, CSV export (copy/share).
- **Analytics** — today/week/15-day/month/all-time cards, week & month bar
  charts with per-period detail, per-player table, per-UID detail and a
  **Share** button that creates the public share link.
- **Accounts** — token health meter and per-group account/token counts,
  refresh / force-refresh.
- **Logs** — live server logs with level filter, auto-refresh and copy.
- **Settings** — server URL, danger zone
  (clear cache, reset quotas, wipe history — all confirmed), About, Logout.
- **Updates** — the app checks this repo's GitHub Releases on launch and
  shows an “Update available” dialog with the changelog when a newer
  version exists. You can also check manually in More → App updates.
  No account or token is needed — releases are public.

## Security model — why the backend source cannot be extracted from this app

This app is a **thin client only**:

- It contains **no backend logic at all** — no like-sending code, no
  protobuf/encryption code, no guest accounts, no API keys, no database
  credentials and no internal server addresses. All of that lives only on
  the server, which is a **separate, private** project that is never shipped
  in this repository or in the APK.
- The app only calls the server's public HTTPS endpoints using the **owner's
  own login**. There is nothing secret inside the app to steal: decompiling
  it shows a login screen and API calls to the public dashboard URL.
- The owner **password is never stored and never hardcoded**. Only the
  session cookie is persisted, using `flutter_secure_storage`
  (Android Keystore / encrypted shared preferences).
- Release builds are hardened: Dart **obfuscation**
  (`--obfuscate --split-debug-info`, with the debug-info kept out of git and
  out of the release), Android **R8 minification + resource shrinking**,
  `android:allowBackup=false`, cleartext traffic disabled, no debug banner,
  and no logging of cookies, passwords or responses.
- Before release, the APK is scanned for forbidden strings (internal IPs,
  backend env keys, account file names, protobuf module names) — see
  `BUILD_REPORT.md` in the release notes / project records.

## Build

Requirements: Flutter (stable), OpenJDK 17, Android SDK 35.

```bash
flutter pub get
flutter analyze
flutter test

# Release keystore: create key.properties in android/ (gitignored) pointing
# to your own keystore, or build unsigned/debug for development.
#
# Split APKs (small, one per phone type) — outputs land in
# build/app/outputs/flutter-apk/ as app-arm64-v8a-release.apk,
# app-armeabi-v7a-release.apk and app-x86_64-release.apk:
flutter build apk --release --obfuscate --split-debug-info=build/debug-info --split-per-abi

# Universal APK (works everywhere, ~49 MB) — same folder,
# app-release.apk:
flutter build apk --release --obfuscate --split-debug-info=build/debug-info
```

**Every GitHub Release must ship the split APKs** (renamed
`TSun-Controller-vX.Y.Z-arm64.apk`, `-armv7.apk`, `-x86_64.apk`) plus the
universal APK (`TSun-Controller-vX.Y.Z.apk`). The in-app updater picks
the split matching the phone's ABI; a split-installed phone must never
be offered only the universal APK, whose versionCode is lower than a
split's (Android would reject it as a downgrade).

The release APK is signed with the project release keystore, which is
**never committed** to this repository.

## Install

Download the APK from the latest GitHub Release — the **arm64** APK is
the small one (~18 MB) and fits most modern phones; the universal APK
works everywhere. Open it on Android (allow “install unknown apps” for
your browser/files app when prompted) and sign in with the dashboard
owner account. The app requires Android 7.0+ (minSdk 24) and targets
Android 16 (targetSdk 36).

## Server requirement

You need a running TSun FF Likes Controller server (the private backend
project) reachable over HTTPS. If its URL differs from the default, set
it in More → Settings — the login screen intentionally shows no server
field.
