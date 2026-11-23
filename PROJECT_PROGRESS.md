# Project progress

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
