# ADR-004: Memory Ceilings and Linux Allocator Tuning

- **Status:** Proposed (pending owner ratification).
- **Owner:** Jesús Piña
- **Scope:** Linux desktop memory ceiling. Android is recorded as open.

## 1. Context

`AGENTS.md` §1 sets 250 MB (desktop) and 120 MB (Android) without naming a
metric. Desktop active playback on a Pentium E5800 exceeded its ceiling, with
glibc arenas as a large share of anonymous memory.

## 2. Measurements (Pentium E5800, 2026-12-21, CI release builds)

PSS and RSS in MiB, read from `smaps_rollup` every 30 s.

| Configuration | Samples | PSS median | PSS max | RSS median | RSS max |
|---|---|---|---|---|---|
| Default glibc | 10 | 296 | 318 | 344 | 364 |
| `MALLOC_ARENA_MAX=2` | 11 | 277 | 314 | 323 | 360 |
| Arenas + mmap/trim thresholds (env) | 7 | 219 | 230 | 265 | 276 |
| Same tuning in `main.cc`, run 1 | 14 | 214 | 237 | 261 | 281 |
| Same tuning in `main.cc`, run 2 | 13 | 221 | 239 | 265 | 280 |

The owner reported normal playback and no perceived slowdown with the tuned
build.

## 3. Decisions

1. The desktop ceiling stays at 250 MB, measured as **PSS** during active
   playback.
2. `linux/runner/main.cc` sets `M_ARENA_MAX=2`, `M_MMAP_THRESHOLD=128 KiB` and
   `M_TRIM_THRESHOLD=128 KiB` before any thread is created.
3. The audio engine is neither rewritten nor unified (`AGENTS.md` §3).

## 4. Pending evidence

- The test library had 5 songs. Repeat with a large library.
- Library browsing peaks, idle with the UI visible and crossfade transitions
  were not measured separately.
- Windows is not measured. The `mallopt` calls do not apply to it.
- RSS remains above 250 MiB; the ceiling is met in PSS only.
- Record the commit and CI run of the tuned build.

## 5. Open: Android

Measured on TECNO KJ5 (2026-12-20): boot PSS 92.9 MB, active playback
156.7–178.5 MB, browsing peak 280.7 MB. The boot sample is taken before
`runApp()`, so it does not represent idle with the UI visible. The 120 MB
ceiling is unchanged until a separate decision.