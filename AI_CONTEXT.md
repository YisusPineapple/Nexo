# AI context

Project: Nexo
origin/main anchor: 73a91ac (0.0.12-beta+114, Task 0.2 PR #4 merged 2026-12-05).
Toolchain: Flutter 3.44.7 / Dart 3.12.2 (archive 3.6.1, drift 2.34.3, sqlite3 3.5.0). Drift schemaVersion = 17.
pubspec.lock is tracked; audio_metadata_reader resolves to 1.8.0 (matches the T9 spike).

Status:
- Task 0.1 complete (8f0bb87, Run #99). Hotfix phase closed.
- Slice B closed on main (9a1f503: ADR-001, B1/B2/B3/B4, Fix 5, F2, syncQueue(-1)).
- Task 0.2 — Restore Safety closed and merged (fca7306 → 73a91ac): honest backup contract, VACUUM INTO snapshot, streaming ZIP restore with allowlist/limits, two-phase rollback, cooperative background-work cancellation. 309 passed + 1 skipped; TECNO KJ5 verified; screencast on PR #4.

Open items:
- T9: formal P0 sign-off + readAllMetadata-during-covers bottleneck (840.7 s CPU on TECNO KJ5).
- T7 / preload error: UnrecognizedInputFormatException in _inactivePlayer preload aborts valid tracks via syncQueue. Engine work gated on ADR-002 (not yet written).
- N1: indexing error feedback regression.
- Notification channel v7 (main.dart) vs v8 (MainActivity.kt) mismatch — diagnostics inspect the wrong channel.
- Unverified: real GitHub Release publication (v* tag).

Next: Fase 0 — notification channel alignment (v7) and T9 fixture-generator hygiene. Then Fase 1 data fixes, Fase 2 T9 performance close, N1. See docs/state/NEXT_TASK.md.