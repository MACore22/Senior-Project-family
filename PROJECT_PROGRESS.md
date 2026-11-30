# Project progress

## Synthetic background synchronization continuation

The child connected mode schedules network-constrained Android WorkManager
tasks after fictional-category consent, with a separate immediate task for
queued fixtures and a 15-minute periodic task. Manual retry, server consent
checks, relationship revocation, and local queue cleanup remain available.
Only the two fixed fictional fixtures can be sent. Android controls execution
timing; force-stop behavior and production use are not verified. A queue
database-handle regression was fixed and covered by a test.

On Android 15, a fictional fixture queued offline was sent by a WorkManager
background worker after the connected screen was closed and the network
returned. A second queued fixture was removed after the relationship was
revoked before reconnection; the backend row count did not increase. The
one-off worker was exercised; the 15-minute periodic run and force-stop or
reboot recovery were not independently observed. Local disable now stops work
before attempting to update server consent; that final offline-disable UI
change has not yet been exercised on Android.

The
connected parent screen displayed the server's last acknowledgement time and
marks missing history and app breakdowns unavailable. Alembic migration 0005
and six backend tests passed on isolated SQLite, including a concurrent
duplicate submission test; PostgreSQL was not installed or tested. The emulator
network was restored to its initial airplane-mode state. Real child-data
authorization remains unimplemented; see backend/GUARDIAN_AUTHORIZATION.md.

## Synthetic Flutter connection

Both apps now expose a separate connected-development screen using secure
storage, synthetic account sign-in, pairing, device consent and fixed-fixture
upload. The queue persists locally and retries with backoff while the child
connected screen is open; it is not a background worker. No real Android usage
or conversations are uploaded. On one Android 15 emulator, separate app
storage was used to create accounts, approve a pairing, upload 42 fictional
minutes, queue 84 minutes offline, restart the child app and retry after
reconnection. Both values appeared in the parent view; relationship revocation
removed the link. Backend tests cover rejected post-revocation uploads and
cross-parent isolation. The backend used isolated SQLite, not PostgreSQL.
Parent tests: 24 passed, one skipped. Child tests: 11 passed. Backend tests:
six passed. Final debug APKs built and were installed. Internet deployment,
production guardian authorization, background retry and real-data sync remain
unimplemented. Emulator airplane mode and Wi-Fi were restored to their prior
states after testing.

## Cloud pairing continuation — development only

Backend `/api/v1` contains default-off, synthetic-only account/session, pairing,
device/consent and fixed-fixture usage endpoints. A legacy endpoint now rejects
device-labeled ingestion. Synthetic tests cover roles, expiry, replay, owner
isolation, default-off consent, sequential duplicate uploads and revocation.
Six backend tests passed on SQLite in an isolated Python 3.14 environment with
newer dependencies than the pinned requirements. Alembic upgraded an isolated
SQLite database to `0004`; PostgreSQL was not available or tested. No mobile
cloud UI, secure token store, offline upload queue, deployment or two-device
test exists yet. Do not use real child data. See `backend/CLOUD_DEVELOPMENT.md`.

## Monitoring and report continuation

Optional timestamped app events now produce locally stored paired sessions and observed nighttime durations (22:00?06:00). A separate checkbox is required on each refresh; incomplete sessions are omitted. The Android 15 emulator returned sessions and resolved a visible app label; collection was disabled afterward, while Android Usage Access remained granted. The child dashboard displays a recorded-day average, daily chart, nighttime estimate and assistant shortcut. Android history remains subject to missing events, interval rounding and package visibility; physical screen-on time is not measured. App icons, detailed weekly/monthly app breakdowns and multi-day device verification remain unfinished.

The offline assistant now offers topic shortcuts and predefined fractions material, and unsupported questions no longer match the greeting substring hi. Parent reports support selection of a locally owned fictional demo profile, with profile ID recorded in exports. The Android 15 emulator showed the selected report and the assistant response. Both debug APKs built and installed; package IDs and signatures verified. Parent tests: 22 passed, one skipped. Child tests: 11 passed. No physical device was tested.

## Functional sprint continuation

The child monitoring channel now requests available daily buckets for the last 30 calendar days and upserts source-labeled app totals idempotently; Android can return incomplete or rounded buckets. The child home shows recorded Android totals for today, yesterday and the last seven days, separate from demo data. The multi-day import is covered by mocked platform-channel tests but has not yet been verified with a multi-day dataset on Android. Nighttime/session/event analysis, refresh timestamp, app labels and category detection remain unimplemented.

The child navigation now includes a local Offline Assistant with SQLite-backed account-scoped conversations, message timestamps, create/delete/clear controls, bilingual predefined answers and no network provider. It is not generative AI and does not support arbitrary answers; remote provider configuration and credentials are not implemented. An Android 15 emulator displayed the assistant, restored a conversation and returned a predefined online-safety response. Widget tests exercise the offline application flow and local persistence. Both apps were rebuilt, installed and launched on the emulator; package identifiers and APK signatures were verified. No physical device was tested.

## Flutter V2 continuation ? 29 November 2026

This section supersedes older status statements below. The parent app uses local accounts and SQLite demo usage; its dashboard, child profiles, activity, rule-based usage indicators, persisted alert history/read states and filters, local daily/weekly/monthly reports, CSV/PDF sharing, guidance, and per-parent indicator thresholds are connected to the UI. Indicators describe usage changes, not harm or diagnoses. Exports use fictional records and are labeled accordingly. On the Android 15 emulator, report sharing and saving a PDF, and alert read-state restoration after restart, were verified during the preceding work. PDF exports currently use built-in fonts and English report labels; full Arabic PDF support remains unfinished.

The independent child app has local login and sessions, fictional usage overview and history, wellbeing, privacy, settings, language and theme controls. Manual Android Usage Access collection is now connected to the child UI through a Kotlin platform channel. The app explains collection, requires an explicit prototype guardian self-attestation and system permission before enabling collection, rechecks permission on resume, and stores manually refreshed per-app totals separately from demo records in local SQLite. It does not collect message or screen content or share records with parent accounts. Data can be deleted by source. The self-attestation does not verify a guardian and is not a production authorization system.

Verification: parent flutter analyze passed and its tests passed (22 passed, one skipped); child flutter analyze passed and six Flutter tests passed, including mocked permission, revocation, manual refresh and a disable-during-query race. The child debug APK was built and installed on the existing Android 15 emulator without clearing app data. The disclosure, system Usage Access settings, explicit permission grant, collection enablement, manual refresh, locally displayed Android package totals and permission revocation were exercised. No matching fatal Flutter/Android runtime errors appeared in inspected logcat output. Screenshots: D:/firasah-sdk/screenshots/child-usage-disclosure.png, D:/firasah-sdk/screenshots/child-android-usage.png, and D:/firasah-sdk/screenshots/child-home-monitoring-status.png. Android permission was revoked and collection disabled after the test. No physical-device or manufacturer-specific verification was performed.

Monitoring limitations: manual collection currently covers today's available Android aggregate buckets only. Android may round bucket intervals, and summed foreground times are not necessarily exact device screen time. Historical backfill and nighttime analysis are not implemented. Missing permission, unavailable device data, and demo records must not be presented as real activity.

Gemini chatbot and AI settings remain unimplemented. Google's current Gemini API Additional Terms, effective 23 March 2026, prohibit use in applications directed at or likely to be accessed by under-18s: https://ai.google.dev/gemini-api/terms . A guardian self-attestation does not establish an exception. A provider and authorization approach suitable for a child-directed application must be confirmed before enabling external AI; no private conversations or activity are sent to Google. Offline chatbot history and demo interactions also remain to be built.

The working tree contains uncommitted work from several development stages. The configured Git author and authenticated GitHub identity do not match; no commit or push was made. Historical sections below document earlier states and should not be read as the current Flutter feature list.

Implemented: a Next.js/TypeScript/Tailwind application shell with English/Arabic controls, RTL layout, light/dark mode, authentication forms, child creation/deletion, category preference controls, activity listing, privacy explanation and responsive navigation. A FastAPI/SQLAlchemy API provides registration, Argon2 password hashing, short-lived bearer tokens, ownership checks, default-off preferences and consent-gated activity ingestion. A preliminary per-child Isolation Forest function is included. The manifest and icons are present but the service worker and complete installation flow are not implemented.

This is an early development implementation, not production ready. Missing: secure cookie sessions and revocation, password reset, rate limiting, migrations, full device and consent records, editing, demo generator, integrated AI/alerts, reports, exports, audit logs, retention, push notifications, service worker, browser testing and most requested pages. The AI is not wired to the API and has not been evaluated. PostgreSQL is supported by the database driver but has not been tested. Do not use real child data.

Python 3.12 was installed using winget. GitHub CLI and Docker have not been verified as installed. Git identity is configured locally through global settings, but its relationship to the GitHub account is unverified; no commits or pushes have been made.
Verification: frontend production build and ESLint passed. Backend pytest: 2 passed with one dependency deprecation warning. Browser and PostgreSQL end-to-end tests have not been run.

## Phase 0 verification — PASS

- Implemented: corrected navigation state on sign-out and added a repeatable Playwright/Edge browser journey (`frontend/tests/phase0.mjs`).
- Commands: `npm run dev`, `python -m uvicorn main:app --host 127.0.0.1 --port 8000` with a local test secret and separate SQLite database, `npm run build`, `npm run lint`, `npx tsc --noEmit`, `python -m pytest -q`, and `node tests/phase0.mjs`.
- Build/typecheck/lint: passed. Backend tests: 2 passed, one Starlette/AnyIO deprecation warning.
- API and browser: registration, login, child creation, default-off and persisted preference, disabled-category rejection, enabled-category ingestion, demo labeling, English/Arabic direction, light/dark theme, and 390px viewport navigation/no horizontal overflow passed in headless Microsoft Edge. No browser console or page errors were observed.
- Runtime issues: sign-out retained the previous navigation page; fixed by resetting navigation state. The initial test used a synchronous checkbox assertion although persistence is asynchronous; the test now waits for the response. Test lint initially rejected CommonJS import; converted to ESM.
- Git: no commits exist; global author configured, but GitHub identity and write authentication remain unverified. No commit or push made.
- Scope: Phase 0 uses SQLite and a development server, and does not verify production security, PostgreSQL, PWA installation, or other unfinished features.

## Phase 1 verification — BLOCKED

- Implemented: initial Alembic migration for the existing users, children and activities schema; application no longer creates tables implicitly. Run `python -m alembic upgrade head` before starting the API on a new database.
- Commands: `python -m pip install alembic==1.16.1`; `python -m alembic upgrade head` and `python -m alembic current` with a new SQLite database; `python -m pytest -q`; `winget install --id PostgreSQL.PostgreSQL.17 --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity`.
- Results: SQLite migration reports `0001 (head)`; backend tests 2 passed with one dependency deprecation warning. PostgreSQL installation failed because the installer download returned HTTP 403 (`0x80190193`). No PostgreSQL migration, persistence, API, browser, or regression verification on PostgreSQL was possible. Phase 1 is not complete.
- Fix: removed the UTF-8 byte-order mark from alembic.ini after Python configparser rejected it.
- Next: obtain a working PostgreSQL installation or instance, configure `DATABASE_URL`, run and inspect migrations and persistence, and repeat the full build/API/browser regression suite before proceeding to Phase 2.

## Local demo login verification

The separate demo database is `backend/firasah-demo.db` (ignored by Git). Demo seeding only runs when `FIRASAH_DEMO=1` and the dedicated SQLite URL is set. The fixed demo account is for local use only. The normal environment does not accept its reserved `.test` email as an exception and does not automatically seed it.

The original request returned HTTP 422 because email validation rejected the reserved `.test` domain; the UI rendered the validation array as a generic error. The demo account was not seeded, and sessions were stored only in React memory. The demo exception, a guarded seed, clearer validation errors, and an HttpOnly session cookie with session restoration and logout were added. Cookie transport is secure by default; `COOKIE_SECURE=0` is only for localhost HTTP.

Verification: headless Microsoft Edge via `node tests/demo-login.mjs` passed login, demo child and activity display, refresh, logout and login. No failed network requests or page errors in that test. The demo remains development-only and does not make the application production ready.

## Flutter environment investigation — incomplete

This workspace is Windows 11, not Fedora; WSL reports no Linux installation. Flutter was not initially on PATH. A Flutter stable checkout was installed in `C:\Users\patch\development\flutter`, and its first-run Dart download and package resolution started. The Android SDK command-line tools were downloaded to `C:\Users\patch\development\android-sdk`; their SHA-256 matched the checksum on the Android developer download page. A JDK 19 exists at `C:\Users\patch\.jdks\openjdk-19`. Android SDK package installation and Flutter tool initialization were still running at the time of this record. No Flutter project, Android application, APK, emulator run, or Flutter test has been completed. Existing backend endpoints do not yet implement pairing, device authorization, alerts, reports, or AI integration. Preserve the existing web application.

## Flutter mobile work — incomplete

Flutter 3.50.1 / Dart 3.14.0 and Android SDK 36 are installed locally. With JAVA_HOME set to JDK 19 and SKIP_JDK_VERSION_CHECK=1, `flutter doctor -v` reported the Flutter and Android toolchains healthy and all Android licenses accepted. `flutter devices` and `adb devices` found no Android device. Visual Studio lacks C++ desktop components, irrelevant to an Android APK.

`firasah_parent` contains an Arabic-default Material 3 app with language/theme switches, login and registration, child list/creation, activity and preference screens, and an explicit notice for unavailable features. Its token is held in memory; session restoration, secure storage and production security remain unfinished. `firasah_child` contains only a transparency screen explicitly stating monitoring is inactive; pairing, Android usage access and synchronization are not implemented. Neither app has been run on Android.

Verification: `flutter analyze` passed in both projects; one widget test passed in each. Parent `flutter test --dart-define=RUN_BACKEND_TEST=true --dart-define=API_BASE_URL=http://127.0.0.1:8000` passed two tests, including real demo authentication and retrieval of stored activity from the local backend. These checks are not Android runtime tests.

APK builds did not complete. The default Gradle wrapper download stalled; a manually downloaded Gradle 9.5.0 distribution matched its official SHA-256, but both debug builds subsequently remained in Gradle dependency resolution for several minutes and were stopped. Java thread inspection showed a Gradle worker reading an HTTPS response. No APKs were produced or verified. The wrapper configuration was restored to a portable official Gradle URL. Do not describe either app as complete.

## Android APK build verification

Flutter 3.50.1, Dart 3.14.0, Gradle 9.5.0, AGP 9.3.1, Kotlin plugin 2.4.20, JDK 19, Android SDK/build tools 36 and NDK 28.2.13676358 were used. Google Maven and Maven Central returned HTTP 200. The earlier silent builds were interrupted during downloads and compilation; no network failure was established. The first completed build failed AAPT linking because the manifest label contained question marks, treated as a resource reference. Replaced both labels with XML character references. The official Gradle binary was checksum-verified; wrapper URLs remain portable and now specify that checksum.

Parent: pub get, analyze, and test succeeded (1 passed, 1 optional backend test skipped); debug APK build succeeded. AAPT reported com.firasah.firasah_parent, min SDK 24, target 36 and arm64-v8a/armeabi-v7a/x86_64. Size: 148638656 bytes. Apksigner verified its v2 debug signature.

Child: pub get, analyze, test (1 passed) and debug APK build succeeded. AAPT reported com.firasah.firasah_child, min SDK 24, target 36 and the same ABIs. Size: 148621124 bytes. Apksigner verified its v2 debug signature. No Android device was detected; installation, orientation, tablet responsiveness, RTL rendering and runtime API behavior on Android were not verified. The child app does not implement monitoring or pairing. The parent APK uses emulator backend address 10.0.2.2 by default; a physical device build needs a reachable address.

## Android emulator attempt — BLOCKED

Installed Android Emulator 37.3.10 and `system-images;android-35;google_apis;x86_64`; created `Firasah_Tablet` using the 10.1-inch tablet device profile. Windows reports firmware virtualization enabled, 4 CPU cores / 8 threads, approximately 8 GB RAM and sufficient free disk. Flutter doctor reports the Android toolchain healthy, and flutter emulators lists Firasah_Tablet. `emulator -accel-check` reports code 6: Android Emulator hypervisor driver is not installed. Checking the Windows Hypervisor Platform optional feature with Get-WindowsOptionalFeature requires elevation; it was not enabled or altered by this task.

A normal software fallback (`-accel off`) reported that software CPU emulation is unsupported unless ANDROID_I_WANT_MY_TCG=yes. With that variable set, two visible-start attempts exited before adb registration; the host-GPU attempt exited with Windows status 0xC0000005. `adb devices` remained empty. The emulator did not boot; neither APK was installed or run and no emulator screenshots or logcat runtime tests were possible. Do not claim Android runtime verification.

Local backend health was OK; demo account login succeeded through the API and Amina and Omar each had 14 demo activity records. Both projects passed flutter analyze; parent flutter test passed one widget test with one optional backend test skipped; child flutter test passed one test. A usable Windows hypervisor requires user/admin configuration and likely restart before retrying.

## Firasah V2 local-first work in progress

A Windows x64 toolchain is being installed under `D:\firasah-sdk`. The Flutter 3.50.1 and Android command-line tool archives matched their published SHA-256 hashes. Java 21 and adb start successfully. The parent project now has account and usage repository interfaces, registration validation, descriptive usage analytics, and a SQLite usage repository with owner and source isolation. These pieces are not connected to application screens or authentication. Local authentication, sessions, child application integration, demo data, monitoring, AI, and reports remain unimplemented. Do not use the repository interfaces as a claim that these capabilities exist.

Toolchain for this Windows user: Flutter `D:\firasah-sdk\flutter`, Android SDK `D:\firasah-sdk\android`, and Microsoft JDK `D:\firasah-sdk\jdk-21.0.13.1+2`. Set `JAVA_HOME` and `ANDROID_SDK_ROOT` to those respective paths and add Flutter's `bin`, the JDK `bin`, and Android `platform-tools` to PATH in a shell. Flutter doctor reports the Android toolchain healthy and licenses accepted; Visual Studio's C++ desktop workload is missing but is not needed for Android. No Android device was detected. Both apps passed `flutter analyze`; parent tests passed eight with one backend test skipped, and child tests passed one. The SQLite repository and demo generator are tested but not integrated into either UI. Parallel APK builds hit a shared Kotlin compilation cache error, so builds must be retried sequentially.
The first parent build was stopped after several minutes without an APK; a sequential child retry was also stopped before completion. No APK or Android runtime verification was obtained in this session. The cause of the long builds is not established.

## Local account repository prototype

The parent project now includes a SQLite account repository with separate role records, salted PBKDF2-HMAC-SHA256 password verifiers, a persistent local session, sign-out and account deletion. It is not wired into application screens, is not shared with the child app, and is not production authentication. The SQLite session is local and does not protect against an attacker controlling the device. Parent and child account records do not establish pairing. The app still uses its existing backend-based login until integration is completed.

Verification update: both Android debug APKs built sequentially. Parent: `firasah_parent/build/app/outputs/flutter-apk/app-debug.apk` (154157224 bytes), package `com.firasah.firasah_parent`; child: `firasah_child/build/app/outputs/flutter-apk/app-debug.apk` (148619232 bytes), package `com.firasah.firasah_child`. Both passed apksigner v2 verification using debug signing. Parent analyze and 10 tests passed (one optional backend test skipped); child analyze and one test passed. These APKs retain the existing UI and parent backend dependency. No Android device runtime test was possible. Android toolchain and licenses pass flutter doctor.

## Offline application integration

The parent login and existing profile/activity screens now use local SQLite accounts, profiles, and source-labelled demo usage. The child app uses an independent local account and usage database with login, registration, activity and privacy/settings screens. Demo data is fictional and no monitoring or pairing is implemented. These are prototype credentials and sessions, not production identity. The old server API class remains for the optional backend integration test, but the Flutter parent entry point uses LocalApi. Automated widget tests block HTTP and exercise local login and session restoration.

Integration verification: parent analyze passed; 11 tests passed and one optional backend test was skipped. Child analyze passed; two widget tests passed. Widget tests block HTTP and cover both demo logins, child and parent registration, activity and session restoration; the parent test also adds a profile and checks it after reopening and re-login. Parent and child debug APKs were built sequentially, package IDs verified, and both v2 debug signatures verified. Parent size: 169608861 bytes; child size: 187514616 bytes. No Android device was available, so installation and runtime on Android were not verified.

## Parent local analytics increment

Added a SQLite-backed seven-day family demo chart, combined daily and weekly totals, comparison with the preceding week, application-category totals, a 30-day local report, a navigation entry for activity, offline guidance and settings controls. Added an explainable usage-increase indicator with 25% and 50% thresholds and a minimum 60-minute baseline; it is explicitly not evidence of harm. Thresholds are currently code-configurable, not user-configurable or persisted. Nighttime data is unavailable because existing demo records contain no times of day. Demo accounts and child profiles remain independent; no actual device monitoring is represented.

Verification: parent `flutter analyze` passed; `flutter test` passed 15 tests with one optional backend test skipped; debug APK built and installed without clearing data on Android 15 Firasah_Tablet. Activity, local report, guidance, settings and usage indicator were opened on the emulator. No matching fatal or Flutter overflow errors appeared in inspected logcat. These are incremental Phase 1 changes, not completion of Firasah V2; alerts history, configurable risk settings, export, monitoring and AI remain unfinished.

Threshold settings update: the parent can now edit the medium/high percentage and minimum baseline in Settings. Values are validated and stored per local parent account in SQLite; the activity indicator uses the saved values. Parent `flutter analyze` passed and 16 tests passed (one optional backend test skipped), including per-account persistence and a UI save flow. The debug APK was rebuilt, installed on the Android 15 emulator without clearing data, and its settings dialog was opened; logcat showed no matching fatal or Flutter overflow errors. This increment still does not implement a historical alert log, AI insights, PDF/CSV export, real monitoring, or the remaining application phases.
