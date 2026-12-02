# Raccordement App — FTTH Field Technician App

Flutter mobile app for **FTTH (fibre-to-the-home) installation crews**. Technicians receive their installation orders ("demandes"), schedule appointments, fill in the installation report with mandatory site photos and the customer's signature, and report blockages or cancellations — online or offline. Supervisors additionally re-assign orders between technicians.

| | |
|---|---|
| Product name | **Raccordement App** (white-label, see [Branding](#branding--white-label)) |
| Package / app id | `telcabo` / `com.castlit.telcabo.mobileapp` (internal, not visible to users) |
| Version | 1.0.6+6 |
| Platforms | Android (primary), iOS |
| Backend | PHP REST API — `https://ftthinwi.castlit.com` (`Tools.baseUrl`) |
| UI language | French |

---

## Table of contents

1. [Quick start](#quick-start)
2. [Demo mode (no backend)](#demo-mode-no-backend)
3. [Features & user flows](#features--user-flows)
4. [Architecture](#architecture)
5. [Business states](#business-states)
6. [Backend API contract](#backend-api-contract)
7. [Offline mode](#offline-mode)
8. [Build & release](#build--release)
9. [Security notes](#security-notes)
10. [Known issues & roadmap](#known-issues--roadmap)
11. [Maintenance log](#maintenance-log)

---

## Quick start

Requirements (tested on 2026-12-01):

| Tool | Version |
|---|---|
| Flutter | 3.47.x stable (Dart 3.13) |
| JDK | 17 |
| Gradle wrapper | 8.14.3 |
| Android Gradle Plugin | 8.11.1 |
| Kotlin | 2.2.20 |

```bash
flutter pub get
```

```bash
flutter run --dart-define=DEMO=true
```

Drop `--dart-define=DEMO=true` to run against the real backend.

**Android Studio:** *Run → Edit Configurations → Additional run args* → `--dart-define=DEMO=true`.
**VS Code:** add `"args": ["--dart-define=DEMO=true"]` to a Dart launch configuration.

---

## Demo mode (no backend)

**Switching demo mode:** the login screen has a **Mode démonstration** switch, in every build. It is saved between launches, and switching it reloads the reference data. `--dart-define=DEMO=true` only sets the default for a fresh install.

Demo mode turns the app into a self-contained sales demo: it works **fully offline**, needs no backend, no GPS fix and no Google service. Nothing on screen reveals demo mode (no badge), so it can be shown to prospects as-is.

### How it works

| Concern | Real mode | Demo mode |
|---|---|---|
| HTTP API | Dio → backend | `DemoInterceptor` answers every request from `DemoBackend` (in-memory, ~600 ms simulated latency) |
| Data | Backend MySQL | `lib/demo/demo_data.dart` (generated relative to today) |
| Photos | `$baseUrl/img/demandes/<file>` | `assets/demo/photos/<field>.jpg` placeholders |
| GPS / address | Geolocator + geocoding | Fixed position: Casablanca, Bd Zerktouni |
| Connectivity | `google.com` probe | Always online |

All HTTP clients are built through `Tools.createDio()`, which is the single place where the demo interceptor is plugged in. The fake backend is **stateful for the session**: planning, cancelling, completing or re-assigning a demande really changes its state, its comments and the counters in the drawer. Restarting the app resets the dataset.

### Demo accounts

Password for all accounts: **`demo`**. The login screen is pre-filled with the supervisor account in demo mode.

| Login | Name | Role | Sees |
|---|---|---|---|
| `admin` | Superviseur Démo | Supervisor (`role_id=1`) | All 26 demandes + the *Technicien affecté* dropdown |
| `technicien` | Karim Alaoui | Technician | Own demandes only (13) |
| `technicien2` | Sara Idrissi | Technician | Own demandes only (7) |
| `technicien3` | Omar Tazi | Technician | Own demandes only (4) |

Any other login or password shows the "login ou mot de passe incorrect" error, which lets you demo the failure case too.

### Dataset coverage (26 demandes)

Every state of the workflow is represented, along with the edge cases:

| State (id) | # | What it demonstrates |
|---|---|---|
| Demandes en cours (1) | 4 | Fresh orders · very long name/address/description (layout) · **incomplete record** (no phone, no GPS, no offer, unassigned) |
| Planifiée (11) | 3 | RDV today · RDV tomorrow · **overdue RDV** (yesterday) with comment |
| Installation en cours (10) | 2 | **Partially filled** report (some photos already uploaded) |
| Attente activation (7) | 2 | Complete report, provisioning *En attente* / *Échec* (coloured), sub-state |
| Fin installation (8) | 3 | **Complete report**: 14 photos + signature, speeds, router serials, 1 Giga offer |
| Blocage installation (12) | 2 | Blockage form: reason, cable/boîtier/GC fields, 10 trace/plan photos · partial blockage |
| Intervention bloquée (9) | 2 | Sub-states *Accès immeuble refusé*, *Travaux en cours* |
| Attente retour client (3) | 2 | Sub-states |
| Client injoignable (4) | 2 | **3-comment call history** |
| Contact erroné (5) | 1 | |
| Doublon (6) | 1 | Duplicate of another order (same client) |
| Annulation client (2) | 2 | Cancelled with reason |

Customers are spread over 5 network "plaques" (Casablanca and Rabat) and 3 technicians, and 2 orders are unassigned. All names, phone numbers (`0600000xxx`), serials and IDs are **fictional**.

### Suggested demo script (~5 min)

1. Log in as `admin`. The list shows 26 colour-coded orders; open the drawer to show the per-state counters.
2. Expand *Youssef Benali*: client details, the call button, and **Affecter un utilisateur** (re-assign to Sara).
3. Tap **Planifier**, pick a date, then *Enregistrer*. The order moves to *Planifiée* and the comment badge increments.
4. Drawer → *Fin installation* → tap the 👁 icon to show the photo gallery and signature.
5. Tap the 🔧 icon on *Installation en cours* to show the guided report: dropdowns, QR/barcode scan for router serial/MAC, GPS capture, mandatory photos, signature pad.
6. Drawer → *Blocage installation* → open one to show the blockage report.
7. Log out and log in as `technicien` to show that a technician only sees their own orders.

### Building a demo APK to install on a phone/tablet

```bash
flutter build apk --release --dart-define=DEMO=true
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. The release build is signed with the debug key, which is fine for side-loading a demo but not for the Play Store.

### Changing the demo data

Edit `lib/demo/demo_data.dart`:
- `users`: demo accounts
- `etats()`: states and sub-states
- `fieldOptions()`: dropdown values
- `demandes()`: the orders

Placeholder photos live in `assets/demo/photos/` (one JPG per photo field, named after the API field).

---

## Features & user flows

```
main ─► SplashPage (3.5 s, version) ─► logged in? ─┬─► DemandeList
                                                   └─► LoginForm ─► DemandeList
DemandeList
 ├─ Drawer: filter by state (with counters), logout
 ├─ End drawer: text search (client / state / phone)
 ├─ Card ▸ 👁  ─► DetailIntervention (read-only, photo gallery)
 ├─ Card ▸ 🔧  ─► InterventionForm ──(state 12)──► InterventionBlockageForm
 └─ Card expanded ▸ Voir | Planifier ─► PlanificationForm
                         | Annuler   ─► AnnulationForm
                         | Intervention
                         | Affecter un utilisateur (supervisor only)
```

| Screen | File | Purpose |
|---|---|---|
| Login | `lib/LoginWidget.dart` | Login / password, "remember me" |
| Orders list | `lib/DemandeList.dart` | List, filters, search, FCM refresh, supervisor re-assignment |
| Intervention report | `lib/Intervention.dart` | State, sub-state, offer, router, box type, position, provisioning, fibre/FAT/splitter/slimbox, speeds, GPS, MAC/serial (QR scan), 14 photos, signature |
| Blockage report | `lib/Intervention_blockage.dart` | Blockage reason, cable/box/GC checklist, 8 trace photos + 2 plan photos |
| Planning | `lib/Planification.dart` | Appointment date/time + comment |
| Cancellation | `lib/Annulation.dart` | Cancellation comment |
| Order header / gallery | `lib/ui/InterventionHeaderInfoWidget.dart` | Customer & order info, photo carousel |

Push notifications (Firebase Cloud Messaging) trigger a refresh of the list when the backend assigns or updates an order.

---

## Architecture

```
lib/
├── main.dart                  App bootstrap (Firebase, permissions, ref-data preload)
├── Tools.dart                 Global state + API client + local cache + helpers
├── ToolsExtra.dart            Location-service check
├── demo/                      Demo mode (flag, fake data, fake backend)
├── models/                    JSON models (Demande, Etat, FieldOptions…)
├── custome/                   Custom form-bloc field widgets (image, QR, signature,
│                              lat/long, connectivity cubit)
├── ui/                        Shared widgets (header, drawer, loading, success)
└── *.dart                     Screens (see table above)
packages/flutter_form_bloc/    Vendored + patched form_bloc UI package (see below)
```

- **State management:** `flutter_form_bloc` / `form_bloc` (one `FormBloc` per screen) plus static globals in `Tools` (`selectedDemande`, `userId`, `roleId`, caches).
- **Networking:** Dio 4 (pinned via `dependency_overrides`). Every client comes from `Tools.createDio()`, which sets timeouts and plugs in demo mode. Requests are `multipart/form-data`. Responses are JSON strings, or the literal `"000"` for success.
- **Persistence:** `SharedPreferences` (session) plus JSON files in the app documents directory (`fileEtatsList.json`, `fileFieldOptions.json`, `fileDemandesList.json`, `fileTraitementList.json` = offline queue).
- **Firebase:** Core + Messaging only (`lib/firebase_options.dart`, `android/app/google-services.json`).

### Vendored package

`flutter_form_bloc` is abandoned upstream at 0.31.0 and no longer compiles on recent Flutter, because `ThemeData.inputDecorationTheme` became `InputDecorationThemeData`. A patched copy lives in `packages/flutter_form_bloc` and is wired in through `dependency_overrides`. The only change is `InputDecorationTheme` → `InputDecorationThemeData` in `lib/src/theme/*` and `lib/src/utils/style.dart`. Medium-term, replace `form_bloc` (see roadmap).

---

## Business states

Defined in `Tools` (ids must match the backend `etats` table):

| id | Constant | Label | List colour |
|---|---|---|---|
| 1 | `EN_COURS` | Demandes en cours | grey |
| 2 | `ANNULATION_CLIENT` | Annulation client | red |
| 3 | `ATTENTE_RETOUR_CLIENT` | Attente retour client | yellow |
| 4 | `CLIENT_INJOIGNABLE` | Client injoignable | yellow |
| 5 | `CONTACT_ERRONE` | Contact erroné | red |
| 6 | `DOUBLON` | Doublon | red |
| 7 | `ATTENTE_ACTIVATION` | Attente activation | green |
| 8 | `FIN_INSTALLATION` | Fin installation | teal (shows *État provisioning*) |
| 9 | `INTERVENTION_BLOQUEE` | Intervention bloquée | red |
| 10 | `INSTALLATION_EN_COURS` | Installation en cours | green |
| 11 | `PLANIFIEE` | Planifiée | orange |
| 12 | `BLOCAGE_INSTALLATION` | Blocage installation | red (opens the blockage form) |

Roles: `role_id == "1"` = supervisor (can re-assign). Anything else = technician.

---

## Backend API contract

Base URL: `Tools.baseUrl`. All POST bodies are `multipart/form-data`.

| Method & path | Request fields | Response |
|---|---|---|
| `POST /users/login_android` | `username`, `password`, `registration_id` (FCM token), `fcm_token` | `{id, name, role_id, user_list:[{id,name,email,role}]}`; `id=0` on failure |
| `GET /etats/liste_etats` | – | `{etat:[{id,name,sousEtat:[{id,name}]}]}` |
| `GET /traitements/getFieldsOptions` | – | `[{key,label,options:[{id,name,couleur?:{couleur}}]}]` with keys `offre, article, boite_type, position, etat_provisioning, plaque, substatut` |
| `POST /demandes/get_demandes` | `user_id` | `{demandes:[Demande]}` |
| `POST /demandes/get_demandes_byid` | `demande_id` | `{demandes:[Demande]}` |
| `POST /traitements/add_mobile` | `demande_id`, `user_id`, `date`, `currentAddress`, `Traitement[...]`, photo files (`p_*`, `signature`), `isOffline?` | `"000"` |
| `POST /traitements/blockage_mobile` | `Traitement[etat_id]`, `Blockage[...]`, photo files (`p_trace_*`, `p_position_plan_*`) | `"000"` |
| `POST /demandes/planifier_mobile` | `demande_id`, `date_rdv` (`yyyy-MM-dd HH:mm:ss`), `commentaire` | `"000"` |
| `POST /demandes/annuler_mobile` | `demande_id`, `commentaire` | `"000"` |
| `POST /traitements/send_mail` | `demande_id` | `"000"` |
| `POST /affectations/affecter_mobile` | `User[id]`, `Demande[id]`, `CurrentUser[id]` | `"000"` |
| `GET /img/demandes/<file>` | – | Photo |

`Demande` fields are listed in `lib/models/response_get_demandes.dart`. All values are strings; `commentaires` is a list of `{id,user_id,demande_id,commentaire,created}`.

---

## Performance (2026-12)

Measured on the Android emulator, demo APK, cold start:

| | Before | After |
|---|---|---|
| Tap icon → login screen usable | 8.4 s | ~4.0 s |
| Tap icon → job list (logged in) | ~9.5 s | ~3.9 s |
| APK size (modern phones, arm64) | 82 MB | 29.5 MB |

These times include ~1 s of measuring overhead.

- **Start-up:**
  - Nothing slow runs before the first frame. Firebase, the reference-data download and the offline-queue counters run in the background.
  - Forms wait for reference data only if it isn't cached yet (`Tools.ensureReferenceData`).
  - Camera and location permissions are requested when first needed. In demo mode there is no location prompt.
  - The splash screen is 0.9 s, down from a fixed 3.5 s.
- **Job list:** the cached list appears instantly and is refreshed in the background. A refresh is one round trip (no separate connectivity check). JSON is decoded in a background isolate, and the raw response is cached without re-encoding.
- **Network:**
  - One shared connection pool (keep-alive) for every request.
  - Timeouts: connect 8 s, read 30 s, upload 120 s.
  - Request logging only in debug builds. `print`/`debugPrint` are silenced in release builds.
- **Submit:** a GPS fix less than 2 minutes old is reused. Otherwise a fresh fix is capped at 8 s, with a medium-accuracy fallback. Photos are resized to 1600 px when taken (≈300 KB instead of several MB).
- **Smoothness:**
  - Job cards no longer use `IntrinsicHeight`.
  - Thumbnails and the photo preview are decoded at display size.
  - Unused form controllers were removed from the list screen.
- **Size:**
  - Only the assets actually used are bundled; unused fonts and backgrounds are gone.
  - Build one APK per CPU type with `flutter build apk --release --split-per-abi`. Use `app-arm64-v8a-release.apk` for current phones and `armeabi-v7a` for old 32-bit ones.
- Firebase is initialised once, shared by every caller (`Tools.ensureFirebase`).

## Stability & low-memory devices (2026-12)

- **Crashes:**
  - The loading dialog only ever closes itself; it used to pop whatever route was on top, including the form page.
  - A corrupted offline-queue file is set aside (`.corrupt-…`) instead of breaking offline saving.
  - Camera, picker, scanner and dialer errors are caught and shown as messages.
  - Job and option JSON tolerate unexpected types.
  - `mounted` checks after every wait.
  - Global `FlutterError`/`PlatformDispatcher` handlers log errors instead of ending the session.
  - The FCM token request is guarded when offline.
  - The QR scanner no longer starts the camera twice.
- **ANR:**
  - Reference data is parsed once and kept in memory.
  - The offer-name table is built once (it used to re-read a file on every card build).
  - List cache writes are encoded in an isolate and written asynchronously.
  - Offline photos are copied asynchronously.
- **Memory:**
  - The image cache is capped at 50 MB / 100 images.
  - The full-screen photo is decoded at about screen size (max 2048 px).
  - Animation controllers are disposed.
  - The login check runs once.
  - The splash timer is cancelled.
  - The connectivity probe pauses while the app is in the background.
- **Android:**
  - Unused permissions removed: contacts, overlay, GServices, a non-existent storage permission, and phone calls (the dialer needs none).
  - Legacy storage permissions are limited to Android ≤ 12.
  - The camera is no longer a required hardware feature, so the app installs on devices without autofocus.
  - Release builds are already shrunk by R8 (Flutter's default).
- **Still open:** if Android kills the app while the camera is open (common on 1 GB phones), the half-filled report is lost. Fixing that needs a form-draft feature. Release builds are still signed with the debug key.

## Offline mode

All offline submissions go through one queue: `lib/offline/offline_queue.dart`, covered by `test/offline_queue_test.dart`.

1. **When a form saves offline:**
   - The backend can't be reached (`Tools.tryConnection` checks the backend itself, not google.com).
   - Or the online submit fails with no answer, a timeout or a 5xx error (`Tools.networkErrorCode`). The input is queued instead of being lost.
2. **Queue file:** `fileTraitementList.json` (format v2). Every read-modify-write runs under one lock, so a save made during a sync is never overwritten. Each item has a unique `client_ref`, sent to the backend so it can ignore duplicates.
3. **Photos and signature** are copied into `offline_media/` in app storage. The picker writes to the cache, which Android may purge. The copies are deleted after a successful send.
4. **Instant feedback:**
   - The job's new state is shown in the list right away (`Tools.applyLocalUpdate`).
   - The card shows "Envoi en attente".
   - The header shows a badge with the pending count. It opens a sheet listing each item and its attempts or last error, with a "Synchroniser maintenant" button.
5. **When the queue is sent:**
   - at start-up;
   - when the connection comes back (`ConnectivityCubit.shared`);
   - manually from the sheet.

   No GPS or address lookup is needed to sync. Items that fail stay queued and are flagged after 3 attempts. Once something is sent, the list is reloaded from the server.
6. **Demo mode:** the queue is never sent while demo mode is on.
7. **Legacy queues** (v1 `{"traitementList": [...]}`) are migrated automatically.
8. **Reference data** (states, field options) and the last order list are cached locally and used as fallback.

**Backend follow-up:** to fully prevent duplicates when a reply is lost, the backend should ignore a second submission with the same `client_ref`.

## Build & release

```bash
flutter build apk --release
```

```bash
flutter build appbundle --release
```

```bash
flutter build ipa
```

- **Signing:** `android/app/build.gradle` still signs release with the **debug key** (TODO). Add a release keystore and `key.properties` before publishing.
- **Version:** bump `version:` in `pubspec.yaml`. `versionCode`/`versionName` in `build.gradle` are hard-coded and should be switched to `flutter.versionCode` / `flutter.versionName`.
- **App icon:** `flutter pub run flutter_launcher_icons`.
- **Rebranding for a new client:** see [Branding](#branding--white-label); also `Tools.baseUrl`, the app id/namespace in `android/app/build.gradle`, the iOS bundle id, the Firebase project (`flutterfire configure`) and the hard-coded call-routing number in `InterventionHeaderInfoWidget.dart` / `DemandeList.dart` (`tel://0665501780,…`).

---

## Branding / white-label

The app is sold under the generic name **Raccordement App**. Everything client-facing comes from a few places:

| What | Where |
|---|---|
| Product name, tagline, colours, theme, logo widget | `lib/ui/brand.dart` (`AppBrand`, `AppColors`, `AppTheme`, `BrandLogo`) |
| Status colours | `Tools.getColorByEtatId` |
| Launcher icon | `assets/icon.png`, then run `dart run flutter_launcher_icons` |
| Android app label / startup colour | `android/app/src/main/AndroidManifest.xml` (`android:label`), `res/values/colors.xml` |
| iOS display name | `ios/Runner/Info.plist` (`CFBundleDisplayName`) |

### UI (2026-12 visual refresh)
- Material 3 theme with one palette, and rounded, filled form fields shared by every screen.
- Gradient splash and login with a card-style form.
- Job cards (`lib/ui/demande_card.dart`): status chip, client initials, address, appointment date (late ones in red), offer, main actions, and an expandable section with details, assignment, Planifier and Annuler.
- Side menu with a coloured dot and a counter per state.
- Dashboard sheet with KPIs and a per-state chart.
- Modern search panel, "Ajouter" photo slots, and a bottom-sheet photo picker.

## Demo guide (French)

`docs/demo/` contains the sales demo material:
- `Guide_Demo_Raccordement_App.pdf` / `.docx`: 14-page illustrated guide covering every feature, demo accounts, state lifecycle and a 5-minute demo script.
- `captures/`: 43 full-resolution screenshots (1080×2400), taken from the demo build.
- `generateur/`: `contenu.js` (text) + `generer.js`. To regenerate after UI changes, retake the screenshots, make 540-px JPG copies in `build/doc_img/` (plus `logo.png`), then run `node docs/demo/generateur/generer.js build/doc_img build/doc_out` (needs the `docx` npm package) and print the HTML to PDF with Chrome.

## Security notes

- **Google service-account private key** was bundled in the app (`assets/service-account.json`) and committed to git. It has been removed from the app and from the working tree, but **it is still in the git history: revoke/rotate it in Google Cloud IAM.** The app used it to mint an FCM OAuth token on the device and send it to the backend as `fcm_token`. It now sends the FCM registration token instead. **The backend must generate the FCM HTTP v1 token server-side** for push notifications to keep working.
- **TLS:** the "accept every certificate" override is now limited to debug builds.
- **Credentials:** hard-coded login/password pre-fill removed (only demo accounts are pre-filled, in demo mode).
- Remaining: auth is a plain `user_id` sent with each request (no token/session). Consider a token-based API before onboarding a new client.

---

## Known issues & roadmap

High-severity bugs were fixed in this pass (see the maintenance log). The items below are known and **not yet fixed**.

All high- and medium-severity issues from the 2026-12 audit are fixed (see the maintenance log). The issues still open are low severity:
- `Tools` is a large class of static globals (state, API, cache); it is hard to test.
- `flutter analyze` still reports ~140 infos/warnings (old style, `print` calls, deprecated APIs), with 0 errors.
- The call button dials a hard-coded routing number before the client's number (`tel://0665501780,…`); make it configurable per client.
- `assets/images/` contains ~39 MB of unused design files and zips (not bundled, but they bloat the repo).
- Release builds are still signed with the debug key.

**Roadmap (recommended before selling to a new client)**
1. Release signing, versioning from pubspec, CI build (GitHub Actions).
2. Server-side FCM token, token-based auth, HTTPS-only.
3. Fix the medium issues above; delete dead code; get `flutter analyze` clean.
4. Replace the abandoned `form_bloc` stack and move off Dio 4 / `google_sign_in` 5 / `flare_flutter` git fork; upgrade `permission_handler`, `package_info_plus`, `connectivity_plus`.
5. Extract an `ApiClient` + repository layer from `Tools` (static globals) and add unit tests (the demo backend is a ready-made test double).
6. Make branding and the base URL configurable per client (`--dart-define` / flavors).

---

## Maintenance log

### 2026-12 — Revival for new-client demo
- **Build:**
  - Gradle 8.5 → 8.14.3, AGP 8.3.2 → 8.11.1, Kotlin 2.0.20 → 2.2.20; NDK pin removed
  - `font_awesome_flutter` 11, `geolocator` 13 (`uuid` override for `form_bloc`)
  - `flutter_form_bloc` vendored and patched
  - `googleapis_auth` removed
- **Demo mode:** `--dart-define=DEMO=true`, fake backend, 26-demande dataset, placeholder photos.
- **Fixes:**
  - Offline queue never reached: geocoding failure no longer aborts the submit. Planification/Annulation now write to the real queue file. Write failures are reported.
  - Crash when re-submitting an order whose photos are already on the server (`MultipartFile.fromFileSync("")`).
  - Crash on `Text(state.failureResponse!)` with a null message.
  - Blockage photo validators checked the wrong fields.
  - `role_id` was saved as the user name, so supervisors lost the re-assignment UI after a restart. `user_list` is now persisted.
  - Concurrent offline-queue replays (double send / overwrite).
  - `connectivity_plus` 6 list comparison (offline was never detected from the stream). `emit` after `close`.
  - Supervisor dropdown assertion when the order is unassigned or the list is empty. The re-assignment now rolls back on failure.
  - Crash when the `commentaires` key is missing, or the offer id is empty or unknown. Malformed `date_rdv` is now handled.
  - Dropdowns were never required (empty-string ids).
  - Dates sent with single-digit seconds (`HH:mm:s` → `HH:mm:ss`).
  - Header showed MAC address under "Ville" and RDV date under "Créé le".
  - Signature no longer required when one is already on file.
  - HTTP timeouts added: the app previously hung on the splash screen when the backend was down.
- **Security:** service-account key removed from the app, TLS override limited to debug, hard-coded credentials removed.

### 2026-12 — Remaining bug fixes
- FCM listeners are cancelled on dispose and check `mounted`. They no longer stack up after re-login, and a push keeps the active filter and search.
- One shared `ConnectivityCubit`: one probe, one online/offline notice and one offline sync, instead of one per open screen.
- Intervention form:
  - `num_slimbox` is now sent (optional)
  - the plaque is pre-filled
  - the pre-fill is awaited before the form shows
  - the per-second full rebuild is removed
  - the animation controller is disposed
- Blockage form: the cable field is pre-filled from `cable`, not `cable_fibre`.
- Planification/Annulation:
  - the placeholder `commentaire_sup` is no longer sent
  - the same success check as the other forms
  - Annulation now reaches its success path, with a "Demande annulée" message
- MAC-address formatting after a scan now runs.
- Logout clears the session (user, role, user list, filters, cached list) but keeps the offline queue and "Se souvenir de moi".
- The list is no longer loaded twice on start.
- Removed dead code (`TestWatermark`, `UploadTest`, `NotificationExample`, `LatitudeLongitudeTextFieldsBlocBuilder`) and unused imports.
