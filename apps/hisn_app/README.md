# Hisn unified Android application

This Flutter entry point combines the existing parent and child experiences in a single installation. It depends on the sibling `firasah_parent` and `firasah_child` packages; keep those directories when building. The Android application ID is `com.hisn.app`.

The role selector does not grant a role: each experience authenticates against its own local account store. Cloud development uses the existing role-scoped sessions and continues to permit fictional fixtures only. Android usage access is available in the child experience after the existing disclosure and consent flow; it is not enabled by selecting a role.

The new package has its own Android application sandbox. It cannot directly read data belonging to the old parent or child packages, and does not import or merge their accounts, profiles, history or conversations. The old applications and their data are not removed. An authorized export/import migration has not yet been implemented; do not uninstall an old app to migrate its data.

Build and test from this directory with `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --debug`. The generated debug APK is intended for local testing, not release distribution.
