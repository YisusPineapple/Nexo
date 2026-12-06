# Current state

## Baseline anchors

- Current `main` `HEAD` anchor: `d134694` (following PR #4 `fix/task-02-restore-safety` merged at `73a91ac` on 2026-12-05, pre-Fase-0 `a55bb6b`, `9a1f503` PR #3, `9202eb0` PR #2 and `8f0bb87` PR #1), version `0.0.12-beta+114`.
- Task 0.2 commit: `fca7306`, merged via `73a91ac`. The branch `fix/task-02-restore-safety` is an ancestor of `main`; do not branch from it for new work.
- Toolchain pinned in `9669e61`: Flutter 3.44.7 / Dart 3.12.2 (`archive 3.6.1`, `drift 2.34.3`, `sqlite3 3.5.0`). Drift `schemaVersion = 17`.
- Dependency resolution verified on the dev box (2026-12-05): `pubspec.lock` resolves `audio_metadata_reader` 1.8.0 (constraint `^1.7.0`), matching the version the T9 spike verified against. The lockfile is now tracked so CI and fresh checkouts resolve identical versions.
- Verification baseline (`73a91ac`): `flutter analyze` clean (0 issues); `flutter test` 309 passed + 1 skipped (283 at `9a1f503` + 26 Task 0.2 tests).
- Current verification baseline (`d134694`): `flutter analyze` clean (0 issues); `flutter test` 311 passed + 1 skipped (309 + 2 in `test/android/notification_channel_alignment_test.dart`).
- Physical Android verification on TECNO KJ5 (android-arm64, Android 13 API 33, --profile): export inside SAF subfolder, invalid ZIP rejection (banner.webp), valid DB-only restore + restart, 30s screencast (nexo_task02.mp4) attached to PR #4.
- Physical Notification Diagnostics verification on TECNO KJ5 (commit `d134694`): `sdkInt=33`, `manufacturer=TECNO`, `model=TECNO KJ5`, `appLevelNotificationsEnabled=true`, `channelId=io.github.yisus.nexo.channel.audio.v7`, `channelExists=true`, `channelImportanceValue=3`, `channelImportanceLabel=DEFAULT`, `activeNotificationCountTotal=1`, `hasActiveAudioChannelNotification=true`.

## Task 0.1 — complete

- Release signing validation before APK/AAB/universal APK; quality gates in build.yml; least-privilege permissions; keytool validation; cleanup after publication. No debug-signing release fallback.
- Verified locally and via GitHub Actions Run #99 (375b30e); unified workflow/build numbering in 8f0bb87 (PR #1).
- Real remote GitHub Release publication remains unverified. CI artifacts are not a hosted release claim.

## Maintenance pending

- Node.js 20/24 warnings; setup-java v4→v5; ubuntu-latest→Ubuntu 26.

## Hotfix phase — closed

- +102: broken relative imports in for_you_screen.dart.
- +103: duplicate Hero tag crash (np_ prefix). Verification gap: no recorded screencast; not claimed device-verified.
- +104: Result contract in PlaybackRepositoryImpl, with regression tests.
- No schema/migration changes in the hotfix phase.

## Version reconciliation — closed

| Commit | Version | Note |
|---|---|---|
| 9a1e734 | +105 | State doc claimed +104; text was stale at write time. |
| 1520afc | +106 | B2 |
| ddce8bc | +107 | B3 |
| c2422f5 | +109 | +108 never committed (phantom working-tree build). |
| fa92796 | +110 | B4 part 2 |
| 2744227 | +111 | T2.1 closure |
| 9669e61 | +112 | Flutter pin |
| 038c8b4 | +113 | Queue-end fix (F1/F7) |
| bfbf42d | +114 | Documentation reconciliation |
| 8f0bb87 | +114 | PR #1: CI build numbering unification |
| 9202eb0 | +114 | PR #2: scan-timing profiling & Vorbis-only ReplayGain gate |
| 9a1f503 | +114 | PR #3: Slice B closure |
| 73a91ac | +114 | PR #4: Task 0.2 Restore Safety merged (fca7306) |
| d134694 | +114 | Fase 0 step 1: Notification channel alignment (v7) + alignment test |

AGENTS §9 satisfied: pubspec.yaml +114 stays unchanged as local-build fallback.

## Slice B — closed (9a1f503)

ADR-001 ratified (§10.1–§10.4, §10.7); B1/B2 closed; B3 accepted with documented pre-ddce8bc limitation; Fix 5 (Option 5A) + 4 tests; syncQueue(-1), F2, dispose() fixed via NexoAudioPlayerPort; [VERIFICAR] removed with evidence; TECNO KJ5 verification passed (screencast waived by owner).

## Task 0.2 — Restore Safety — closed (merged in 73a91ac, PR #4)

Full implementation and evidence record: ARCHITECTURE.md §3 and §2.6-era state docs. Summary: honest backup contract (includeCovers optional), VACUUM INTO snapshot, streaming ZIP restore with allowlist/limits on archive 3.6.1, pre-close SQLite validation, two-phase covers/DB swap with rollback (requiresRestart), residual WAL/SHM cleanup, <17 marker reset, cooperative cancelBackgroundWork(), DB-only cover_art_path clear. +26 tests. Post-merge process note: the merge initially landed WITHOUT updating these state docs; any AI reading the stale anchors concluded the merge was pending. Reconciled in the commit that introduced this revision.

## Fase 0 — Notification channel alignment (step 1 — verified on TECNO KJ5)

- `MainActivity.kt` `AUDIO_CHANNEL_ID` aligned from `io.github.yisus.nexo.channel.audio.v8` to `io.github.yisus.nexo.channel.audio.v7` to match `AudioServiceConfig.androidNotificationChannelId` in `lib/main.dart`, preserving user notification settings on `v7` and letting Notification Diagnostics inspect the active channel (`d134694`).
- Regression test added in `test/android/notification_channel_alignment_test.dart` (+2 tests).
- Local quality gates run: `flutter analyze` clean (0 issues); `flutter test` 311 passed + 1 skipped.
- Physical verification on TECNO KJ5 (`sdkInt=33`) confirmed via Notification Diagnostics: `channelId=io.github.yisus.nexo.channel.audio.v7`, `channelExists=true`, `channelImportanceValue=3` (`DEFAULT`), `activeNotificationCountTotal=1`, `hasActiveAudioChannelNotification=true`.

## Test-count reconciliation

- 038c8b4: 258 passed + 1 skipped.
- 9202eb0 (7a851f7): 260 passed + 1 skipped.
- 9a1f503 (Slice B): 283 passed + 1 skipped.
- main (73a91ac, Task 0.2): 309 passed + 1 skipped (song_repository_pagination_benchmark_test.dart under @Skip).
- main (d134694, Fase 0 step 1): 311 passed + 1 skipped (song_repository_pagination_benchmark_test.dart under @Skip).
