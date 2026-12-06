# Next task

## Gate status

- Task 0.1 complete (Run #99; unified CI numbering in 8f0bb87). Hotfix phase closed.
- Scan profiling landed in 9202eb0. Slice B closed on main (9a1f503, PR #3).
- Task 0.2 — Restore Safety merged to main (fca7306 → 73a91ac, PR #4, 2026-12-05). 309 passed + 1 skipped; TECNO KJ5 verification; screencast attached to PR #4.
- Fase 0 step 1 (post-a55bb6b): `MainActivity.kt` aligned to `io.github.yisus.nexo.channel.audio.v7` with alignment test (`test/android/notification_channel_alignment_test.dart`). `flutter analyze` clean (0 issues); `flutter test` 311 passed + 1 skipped. Physical TECNO KJ5 verification via Notification Diagnostics still pending (`AGENTS.md` §10).
- Do not interpret CI success as a hosted release.

## Verified corrections (2026-12-05)

- test/fixtures/t9_amr/sample_with_metadata.mp3 IS committed (present in both remote and local packs). The T9 recovery test does NOT silently skip on a clean checkout. Remaining gap is hygiene only: tool/generate_t9_fixtures.sh regenerates 10 fixtures, not this one.
- pubspec.lock resolves audio_metadata_reader 1.8.0 — the version the T9 spike verified against. The lockfile is now tracked.

## Next engineering step (Fase 0 — instruments)

1. [code + test landed; TECNO KJ5 check pending] fix(android): `MainActivity.kt` aligned to `io.github.yisus.nexo.channel.audio.v7` (the ID `lib/main.dart` uses), keeping user settings on v7 intact. Verify on TECNO KJ5 via Notification Diagnostics (`AGENTS.md` §10).
2. test(data): make T9 fixture regeneration complete (reduced scope) — generate sample_with_metadata.mp3 from tool/generate_t9_fixtures.sh or point the recovery test at a generated fixture; a missing fixture must fail, not skip. Low priority: the committed fixture already prevents the silent-skip scenario.

## Then (fixed order, one active task at a time)

- Fase 1 (data): failed cover write keeps the song eligible for retry (hasNoCover semantics); THEN scanner upsert writes only scanner-owned columns (preserve lyricOffsetMs, dateAddedUtcMs, coverArtPath, hasNoCover on rescan). Order matters: reversing them removes the only retry path.
- Fase 2 (close T9 P0): skip ReplayGain re-read in the cover pass (explicit readReplayGain parameter, decoupled from extractCover); single-read scan pass only after measuring. Close with scan_profile before/after on TECNO KJ5.
- N1: indexing error feedback (widget test + 30s screencast).
- T7 engine work only after ADR-002 answers the four open questions (see CURRENT_BLOCKERS.md).

## Release readiness (when preparing a tag)

Verify v* GitHub Release publication and run the lib/arm64-v8a/*.so 64-bit check (AGENTS §7).
