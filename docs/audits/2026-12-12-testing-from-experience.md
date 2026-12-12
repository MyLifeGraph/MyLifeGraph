# App blocking experience audit — 2026-12-12

The requested test window began at 02:05:20 CET. The starting revision was
`b5fe9c53793c7ff1ffb0141ebee9a30642794e45`. The [existing catalog](../testing/experience-catalog.md)
supplied the twenty regression categories. Test data and platform responses
in the Flutter runs are synthetic.

## What changed

* **Usage period mismatch (EXP-004/020).** Load Week, select Month and delay
  the Month read. The Week chart and app usage still appeared under Month.
  A permanent widget test reproduced the mismatch. Switching periods now
  clears the old figures. After a read failure, Load usage retries the current
  period. Refreshing the same period can keep its own previously loaded figures.
* **Error on the wrong tab (EXP-004).** Leave Insights for Plans while a usage
  request is pending, then fail it. A deterministic test found the Insights
  error in the Plans page. Leaving invalidates pending usage reads, and usage
  errors now belong to Insights. Returning starts a fresh read.
* **Requested presentation change.** The Add action, per-plan options and four
  bottom destinations share their respective parent surfaces. The selected
  destination keeps its indicator. Flutter rendered the before/after catalog
  using the same fixture, viewport, font files and theme.

## Test waves

| Historical categories | Tests and boundaries |
| --- | --- |
| EXP-001–006 | Status colors, permissions, immediate editor admission, delayed catalog, retry, stale responses, save and plan revisions |
| EXP-007–011 | Selected-first app/site lists and viewport anchors, icon identity, modal dismissal, horizontal swipes, ordering and menu actions |
| EXP-012–014 | Temporary and permanent Discipline unlock, focus/route transitions, NFC admission and cancellation, Phone Lock setup |
| EXP-015–019 | Native browser return, foreground changes, budget notification policy, recovery, interval boundaries and elapsed time |
| EXP-020 | Four theme palettes, compact and 200% text layouts, refresh recovery, selected semantics and visual comparison |

Physical Samsung power management and NFC radio behavior require a real device.
See [Verification](../verification.md#current-verified-baseline) for release evidence.

The exploratory window ended at 02:20:24 CET (15 minutes 4 seconds). Two
independently reproducible behavior defects were found and corrected. The two
new red-to-green regressions are in `blocking_stress_regression_test.dart`.
All 50 cases in the targeted Insights, refresh and stress suites passed. Release
gates and already running suites continued after the exploratory window.
The Windows aggregate encountered a missing `setsid` and the local Android
Gradle build encountered unreadable cached transform metadata. Neither
constitutes a passing gate. The release relies on fresh Linux CI for both.

On an isolated read-only Android emulator the existing November 8 debug APK
passed 32 foreground-app, notification-shade, Home and revisit cycles, with
sleep/wake on alternating cycles. This is native regression evidence for that
binary. The current Flutter UI was tested separately using the current source.

The final focused Flutter suite passed 334 tests. The broader Windows run
reported six component golden differences and could not start its backend
step with the available Python launcher. The Linux workflow passed the full
Flutter suite including the original goldens, the backend suite and Android
JVM/lint. Reference images were preserved.

The signed RC45 APK was also installed on a separate read-only emulator.
The initial package-only shell intent failed to resolve. Android resolved
the launcher activity, which cold-started to the sign-in screen. Reopening
through the launcher after Home restored the app without a crash. This smoke
test ended before sign-in. It did not repeat the older binary's 32 cycles.
