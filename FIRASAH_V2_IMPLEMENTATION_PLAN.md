# Firasah V2 implementation sequence

1. Establish and verify the Flutter/Android toolchain and baseline tests.
2. Introduce independently testable domain and persistence interfaces, then a local database and secure session handling; keep account roles isolated.
3. Replace backend-dependent flows incrementally with local repositories and persistent, explicitly fictional demo data.
4. Add parent and child screens, then transparent Android usage access and local analytics.
5. Add opt-in, guardian-authorized AI and privacy review; validate with mocks and real provider requests only when configured.
6. Verify accessibility, localization, tablet layouts, Android builds, and runtime behavior on available devices.

Each stage requires analysis, tests and a build when the toolchain is available. Never represent demo activity as real monitoring or share child conversations with parent accounts.
