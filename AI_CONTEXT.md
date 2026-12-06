# AI context

Project: Nexo
origin/main anchor: a55bb6b (0.0.12-beta+114; Task 0.2 PR #4 merged at 73a91ac on 2026-12-05).
Toolchain: Flutter 3.44.7 / Dart 3.12.2 (archive 3.6.1, drift 2.34.3, sqlite3 3.5.0). Drift schemaVersion = 17.
pubspec.lock is tracked; audio_metadata_reader resolves to 1.8.0 (matches the T9 spike).

Status:
- Task 0.1 complete (8f0bb87, Run #99). Hotfix phase closed.
- Slice B closed on main (9a1f503: ADR-001, B1/B2/B3/B4, Fix 5, F2, syncQueue(-1)).
- Task 0.2 — Restore Safety closed and merged (fca7306 → 73a91ac): honest backup contract, VACUUM INTO snapshot, streaming ZIP restore with allowlist/limits, two-phase rollback, cooperative background-work cancellation. 309 passed + 1 skipped; TECNO KJ5 verified; screencast on PR #4.
- Fase 0 step 1 (post-a55bb6b): `MainActivity.kt` aligned to `io.github.yisus.nexo.channel.audio.v7` with contract test (`test/android/notification_channel_alignment_test.dart`). `flutter analyze` clean; 311 passed + 1 skipped. Physical TECNO KJ5 verification via Notification Diagnostics still pending (`AGENTS.md` §10).

Open items:
- T9: formal P0 sign-off + readAllMetadata-during-covers bottleneck (840.7 s CPU on TECNO KJ5).
- T7 / preload error: UnrecognizedInputFormatException in _inactivePlayer preload aborts valid tracks via syncQueue. Engine work gated on ADR-002 (not yet written).
- N1: indexing error feedback regression.
- Notification channel alignment (v7): `MainActivity.kt` aligned in code + test; TECNO KJ5 Notification Diagnostics verification pending (`AGENTS.md` §10).
- Unverified: real GitHub Release publication (v* tag).

Next: Fase 0 — verify v7 Notification Diagnostics on TECNO KJ5 (`AGENTS.md` §10) and T9 fixture-generator hygiene. Then Fase 1 data fixes, Fase 2 T9 performance close, N1. See docs/state/NEXT_TASK.md.
