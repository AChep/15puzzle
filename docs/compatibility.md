# Upgrade baseline

The last repository release was `v2.2.2` (build 39, commit `d9b6597`). CI selected Flutter 2.8.x beta and then ran an upgrade with no committed lockfile. Android used Java 12, Gradle 6.1.1, AGP 4.0.2, Kotlin 1.4.10 and API 30. Reference screenshots show the [light](../screenshots/screenshot2.jpg) and [dark](../screenshots/screenshot1.jpg) layouts.

- Preserve the Play application ID `com.artemchep.fifteenpuzzle`, upload identity, `opensource` suffix `.os` and debug suffix `.debug`. Play Games scores are elapsed milliseconds on separate 3×3, 4×4 and 5×5 leaderboards.
- The legacy store treats `donation_1`, `donation_2`, `donation_5`, `donation_10`, `donation_20` and `donation_50` as non-consumable purchases. Check this against the store catalogs before enabling payments.
- Preserve the browser origin and `/15puzzle/` path, strict Linux Snap `fifteenpuzzle` and Apple bundle identifiers. An origin or bundle change may hide saved preferences.

## Legacy fixtures

[Six synthetic preferences snapshots](../test/fixtures/v2.json) exercise the original writer on Flutter 3.7.12 / Dart 2.19.6. We pinned the presenter's wall clock at 1650000012345 ms, created each solved size, tapped the bottom-left tile and sent the paused lifecycle event. The blank is at the lower left and the bottom row is shifted right. Tapping the bottom-right tile solves it. Timed fixtures start at 1650000000000 ms with seven steps, stopped games use zero for both fields. Speed run follows timed mode in this sample. The theme is system on size 3, dark on size 4 and light on size 5.

The fixtures test the stored values, including positional encoding, separately from the platform preferences backend. Also rehearse a real in-place upgrade from a signed build, keeping the same app ID and signing identity. Verify a running game, theme, speed run and a second restart after moving another tile. A backup of an old snapshot can only recover progress up to the migration.
