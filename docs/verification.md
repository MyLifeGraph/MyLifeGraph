# Verification And Agent Automation

## Local Windows and blocking checks

Use the [Windows build](local-dev.md#windows-preview) and an empty workspace.
Run the setup EXE with `--smoke` to extract and verify the signed manifest
without installing shortcuts. Use the extracted `MyLifeGraph.exe` with
`--smoke`, `--smoke-account` and `--smoke-blocking` in separate fresh
directories. Check `ready.txt`, the actual `windows-smoke.png` and
`smoke-result.txt`. These isolated runs use empty preferences, no user
session and no real device rules. Test `MyLifeGraph.Auth.exe --smoke`
separately. In `apps/mobile` run `flutter test --no-pub --dart-define=MYLIFEGRAPH_WINDOWS=true --dart-define=WINDOWS_BLOCKING_TEST_HOST=<absolute-helper-path> test/windows_shell_test.dart test/windows_auth_test.dart test/windows_blocking_native_test.dart`.
The normal host suite runs without those defines. Verify the setup, update,
rollback and tamper fixtures with the offline installer tests.

For full acceptance, use the same test account on Windows and a phone, check
a saved change in both directions, restart Windows and verify sign-out.
Also run `windows_blocking_test.dart`
and `blocking_plan_setup_test.dart`. Native rule checks do not prove browser
address visibility, actual app minimization or OEM accessibility behavior.
On Android check a signed upgrade in place, whole-site and path-only rules,
timers, the two emergency entry points and the independent Discipline guard.
Use a physical device for NFC and system permission checks.

For Sol upgrades, run the VPS installer and profile tests, the Coach provider
and Flutter suites, plus `supabase/tests/coach_operator_sol61_standard_test.sql`.
Reproduce the reviewed profile with the pinned CLI. Capture a synthetic request
on loopback with empty credentials and verify the model, reasoning level, tier
and tool inventory, including nested tools in Responses Lite. A real synthetic
CLI turn checks account acceptance only. Verify a separate end-to-end turn
after promotion before claiming the hosted Coach works.

Coach V4 changes require mocked provider contract tests (including
`store:false`, tool replay, invalid credentials/output, rate limits, timeout,
no fallback, parallel key isolation, pre-stream admission, durable global
budget races, and strict executor framing), Flutter credential lifecycle tests,
the local Supabase migration/pgTAP gate, and the normal affected selector. A
provider live turn, remote migration, target-host permissions, OAuth dashboard
change, hosted staging smoke, and installed-device smoke are separate evidence
and must not be inferred from repository tests.
The checked current prompt is `free-coach-agent-prompt-v5`.

This is the current runbook for choosing and running repository verification,
recording checkout evidence, understanding CI, and tracking present automation
gaps. Dated superseded results are preserved in
[Verification History](verification-history.md) with explicit historical
status; they never prove a later checkout.

Before running or claiming a gate, inspect the affected boundary and its owning
contract. Test source or a historical pass is not current evidence.

The release sequence is centralized in [VPS Pilot Release Plan](vps-pilot-release-plan.md).
Published pilot, Supabase, VPS, Vercel and signed-APK evidence is recorded below;
repository definitions alone do not prove any live state. Every new candidate
must establish its own checks rather than inherit an earlier release's pass.

Run `node --test scripts/release_ship.test.mjs` for merge identity, exact
branch deletion, dirty or busy worktrees, open PRs, retries and Vercel status.
After an authorized operator merge verify the exact PR head is in protected
Main and its local, tracking and remote work refs are absent. A non-release
merge must not start signing. Check the resulting live app SHA separately.

For Vercel retention, run `node --test scripts/vercel_deployment_retention.test.mjs`
and `python3 -IB scripts/test_vercel_retention_vps.py` to exercise local guards
and the adapter with fake responses. On the authorized workstation run
`npm run vercel:cleanup` to check the actual fixed ops connection, Vercel
identity, two projects and protected inventory. After publication check the
combined finalizer's Vercel result or the standalone auto result and reconcile
the current live IDs, protected deployments and policy with a fresh preview.
An interrupted run requires a fresh inventory before retrying.
Staging and Pilot identities, current-key compatibility, synthetic-seed denial,
optional participation policy, deletion guards and release identity remain
fail-closed boundaries. `hosted-database-contract-v1` binds readiness/promotion
to the ordered migration-prefix head/count/digest and installed deletion guards.
Local migration tests never substitute for inspecting the actual Cloud project.

For a pilot alias change, test the team and short origins separately. Check the
same web bundle, OAuth return origin, Turnstile popup, native callback and API
preflights. Reject the guest archive and unrelated origins. A provider redirect
or loaded challenge alone does not demonstrate a completed login.

## Current Verified Baseline

### Native Windows release

From `791b6d4698a9f67471dc18cddc09460becccbe08`, Windows runner build
`53299472300` and local release AOT compilation succeeded. Flutter analysis,
173 shared tests and 17 native-configured tests passed. The packaged client
rendered the account, guest and device views. The isolated .NET tests covered
a signed version change, damaged transfers and fallback. Production checks
reached the API health endpoint, the hosted challenge and a Google redirect.
Mocked provider responses tested session exchange and restoration. No real
user sign-in, phone round trip or live app minimization was exercised.

### Prior Windows account EXE

From `78a432e8c7a68e02affd3ac1817bb8029b3ab17b`, Flutter analysis,
136 targeted Flutter tests, native rule and loopback tests and four portable
EXE scenarios passed. The separate Flutter browser test runner stalled
while loading the OAuth suite on Windows. The EXE exercised the production
Google button and the SDK exchange with a synthetic code intercepted locally.
No live user session or cross-device write was used.

### Android blocked-app playback

Local changes based on `75aaa292` passed 163 Android JVM tests across
23 suites and app-scoped debug lint with zero errors and 121 warnings.
The 29 Flutter files for blocking, Focus Protection and Phone lock passed
364 tests. Coverage includes superseded window callbacks, missing receivers,
per-visit handling, countdown continuity and changed browser hosts.
No connected Android device or configured local emulator was available.
Reels, background players, browser navigation and Home transitions on Samsung
remain physical acceptance checks.

### Today timeline and shared appearance

On the local candidate based on `557c4c88`, Flutter analysis reported no
issues. A combined run passed 304 tests across Today, capture, routing, shell,
Planner, Coach, Settings, themes and visual components. Coverage includes
one revealed timeline row at a time, hover, keyboard and touch, direct
destinations, reduced motion and responsive metric layouts.

Separately, 26 local capture cases produced 64 Flutter images with fixture
data, including all five appearances at 390 and 1360 logical pixels and
Liquid Glass at 320. These are local review images. Browser journeys and
physical Android devices were not exercised in this check.

### Settings navigation and Setup editor

On the local candidate based on `4124f582`, guest Flutter captures at 390
and 1280 logical pixels show the Settings list, Profile and the Setup editor.
The phone journey opened Profile, used the back arrow and opened Setup.
Widget checks also covered the edge gesture, system Back, search retention,
and Website launch requests for guest and authenticated fixtures. The public
tour returned HTTP 200. This does not verify installed Android browser handling.
The Windows affected run selected Full and stopped at the missing `setsid`
command in the supervisor test. Linux verification is separate.

The desktop Today browser journey exposed a merged heading and explanation
in the accessibility tree. A Flutter regression reproduced the changed
button name before the fix and checked the open heading, hint, bounds and
separate progress heading at 320, 390 and 1360 logical pixels afterward.

### Local first-run flow

On the working tree based on `4124f582`, the Flutter auth recovery, repository,
router deep link, pilot participation, Setup controller, widget, theme effects,
notification delivery, backdrop and theme preference suites passed (143 tests).
Checks cover trailing menu alignment at 320, 390 and 1280 logical pixels,
retaining edits during menu selection, semester and commitment disclosures,
ritual swaps with and without motion and a snackbar action after resizing.
At 390 and 1280 logical pixels the tests check the landscape bounds,
intermediate sun position and reversal while navigating between the first two
questions. This included switching among five routine drafts, removing one,
checking retained edits and flagging an incomplete semester without writing.
Local widget captures at 320, 390 and 1280 logical pixels covered
the four optional editors and measured no displacement of the mode selector
or email field when switching modes. These checks use test doubles and do
not verify external mail delivery, Google OAuth or installed-device behavior.

### Ops release path and VPS storage — 2026-12-20

Local changes over `68661ebe` check the effective SSH user and hostname on
each command. Windows planning and a WSL transfer preview both returned
`unchanged` for RC48 against RC47 (283 files, CI run `50600383964`).
WSL checked the incoming pair against the sealed manifest and created no
transfer folder. The installed project check reported API and Coach ready.
RC46 was still the fallback. No upload, activation or model turn was run.
These host checks preceded the isolated workflow PR. The PR contains only
the release tooling and related documentation from that larger checkout.

The RC47 baseline comes from the operator's archived `.tools/rc47/vps-fin.log`
on the same 80,307,429,376-byte root filesystem. It predates the broad
maintenance work. The exact start of each earlier cleanup was not recorded.
Columns use allocated and available bytes. Reserved filesystem blocks are
excluded from availability. The home is part of the root filesystem.

| Measurement | Root used | Root available | Matthias home |
| --- | ---: | ---: | ---: |
| RC47 finalization, 2026-12-14 | 60,831,297,536 | 16,153,518,080 | unknown |
| Before personal cleanup | 21,391,069,184 | 55,593,746,432 | 5,800,562,688 |
| After first pass | 18,357,477,376 | 58,627,338,240 | 2,766,835,712 |
| After second pass and fresh check | 16,152,567,808 | 60,832,247,808 | 561,635,328 |

Net additional space since RC47 was 44,678,729,728 bytes across all host
activity. The two personal passes reduced home allocation by 5,238,927,360
bytes. These figures overlap. User Docker was inactive and disabled. Both
development volumes, backups, the retained RC48 store and local work remain.
Reactivation is a separate recovery operation.

### Local release cleanup and app Return — 2026-12-14

Over `d551a3e2`, the Windows retention fixtures passed 41 tests. All six
Windows component references matched the previous failure captures byte for
byte. The separate comparison run passed all ten visual system tests with
no tolerance change. Linux reference files are unchanged. The local stack
supervisor fixture passed with Linux setsid under WSL. Git Bash alone lacks
setsid and resolves python3 to a Windows Store alias on this machine.
Use Linux CI for the complete source and backend gates. Device transition
timing and OEM foreground behavior require separate installed-device testing.

### Local startup and tab navigation — 2026-12-14

Working copy over `dddd742e` passed Flutter analysis and 287 targeted
tests across 14 files. Ten simultaneous restores of one synthetic SDK
session made one recovery check and one profile read. A later restore
repeated both. Coverage includes logout during recovery, signed-out
routing, tab switching, read-only re-entry, day changes and load failures.
These checks do not measure installed-device startup or live network latency.

The follow-up passed 587 Flutter tests, then 89 overlapping tests after
isolating the Today check-in and exam health subscriptions. The latter run
includes a regression that previously recreated the task list on refresh.
In the same synthetic 72-switch pager harness, tracked page builds fell
from 361 to 145 with 73 mounts and 72 disposals in both runs. Ten cancelled
drags caused zero extra source builds, down from 20. These are widget build
counts, not frame-rate measurements. No installed Android run was performed.

### Local follow-up on weekly goals and Insights — 2026-12-12

On the same working copy over `25c4f078`, the 23:36 CET continuation passed
217 Flutter tests across eleven files. A previously empty one-day Trend
plot now paints one marker and no path. The observation projection scanned
input three times in a mixed sleep/study case. It now needs at most two
passes and the two fallback cards share the result for that build.

A long weekly Habit streak read each date 55 times. The regression test
now observes one read per log, including a history beyond the 53-week
cap. A local Dart replay of 420 histories returned identical progress,
skips, open count, target, missed count and streak before and after.
SHA-256 of both replay files was
`d616483b4d20e1a21824355c18dee3f7a193a5eb8126fdd6f9916e0227901796`.
On this Windows host with concurrent local checks, the median of seven
batches of 36 calculations after two warm-ups for a completed weekly
target of one took 3.52 to 0.89 ms for seven logs, 75.62 to 4.89 ms for
90 logs and 828.31 to 19.90 ms for 365 logs. These are isolated synthetic
calculation timings. The Habit rules, wire formats and backend are unchanged.
The six previously documented Windows component comparisons remain open.
Two further App Blocking test files passed 32 tests. Duplicating a plan
with a multi-code-unit emoji across the existing prefix boundary previously
produced a broken name. The widget test now verifies the intact original,
complete copied characters, suffix and retained target. This checks the
Flutter save payload through a fake gateway.

### Local calendar, Insights and editor pass — 2026-12-12

The [local review](audits/2026-12-12-2226-testing-from-experience.md) started
at 22:26 CET on the working copy over `25c4f078`, including earlier uncommitted
work. This is local evidence only. No migration or external service was run.

- FastAPI under Linux as a normal user in a temporary environment with
  38 hash-checked development packages passed **2,085 tests**. Two explicit
  Coach integrations were skipped (the prepared analysis image and the live
  subscription smoke). The Windows Capture selection passed 317 tests.
  Windows also passed 57 account/personal-pattern tests with three POSIX
  journal cases deselected. The Linux suite covers those platform cases.
  Ten malformed V4/V5 request replays that raised unexpected exceptions
  now return 422 with no repository write. Ruff passed for the touched code.
- The UI catalog passed **641 tests** in 28 files with two workers. An
  earlier four-worker attempt exhausted local memory. Both previously failing
  320 × 900 Series tests pass with real fonts. Compared with the earlier
  cleanup output, 126 of 127 catalog PNGs matched byte for byte. Only the
  running Focus start time changed (610 pixels in a 91 × 10 rectangle).
  An additional calendar probe covered seven viewports at 100%, 150% and
  200%. Android offline Java 21 debug unit tests passed 152 cases in 22
  suites. Debug lint reported 117 warnings and no errors.
- In the main local Flutter run, `flutter test --no-pub -r expanded
  --concurrency=3 --name "^(?!.*component reference golden).*"` passed
  **2,158 tests** before the final targeted performance pass. The targeted
  runs and the UI catalog overlap this suite. Do not sum those counts.
- Later, two regressions reproduced unnecessary work. Replacing an
  equivalent search list read 500 old IDs and a recovery tick recreated
  the end-time label. The final targeted Flutter run across twelve files
  passed **248 tests**, including zero old-ID reads without anchor padding,
  stable end-time widget identity and countdown changes across one minute.
  The updated tests cover both check-ins, month boundaries, Series,
  editor selection and typed values. Flutter analysis passed. Documentation
  consistency and the frontend visual contract passed.
  A separate Dart comparison of 248 occurrence lookups from draft and
  active Series matched the old per-series maps, including missing plans,
  empty feeds and last-value selection for duplicate feed IDs.
- All six previously failing Windows component reference tests still differ
  from their checked-in images. An isolated run produced 24 diagnostic
  PNGs byte-identical by SHA-256 to the earlier failures. No stored baseline,
  renderer tolerance or required check was changed. The separate calendar
  renders passed all four theme checks. These are local Flutter test images.
- A Windows Dart JIT comparison covered 128 seeded fixtures and four
  windows. All 512 serialized reports (14,611 metric pairs, evidence
  labels, order, coefficients, ranking and check-in points) matched across
  two before and two after runs. SHA-256 of each 4,187,206-byte output was
  `d22d1c8a0d5871349d64ac9e798bd984777cffaefc17006ca55fffb4b6d7dec0`.
  Each timing is the median of nine batches of 240 operations after four
  warm-up batches, in microseconds per report. This measures calculation
  only and does not establish a phone, network or whole-app speedup.

| Days and fixture | Before (two runs) | After (two runs) |
| --- | ---: | ---: |
| 90 complete | 586.23 / 546.74 | 150.22 / 141.33 |
| 90 sparse | 363.98 / 323.61 | 146.04 / 143.52 |
| 30 complete | 225.38 / 223.15 | 52.33 / 57.14 |
| 14 complete | 62.27 / 62.57 | 29.70 / 29.75 |
| 7 sparse | 57.26 / 41.30 | 38.51 / 32.78 |

With 250 catalog entries and one remaining Games selection, distinct
rendered row keys per tap fell from 250 to 18 and then zero on a repeated
tap. Tests check the scroll anchor and submitted IDs. These are counts of
work, not elapsed times. No physical device, real NFC, FCM, database or
hosted delivery is attested by these checks.

### Local Android debug and cache maintenance — 2026-12-12

The local working copy over `25c4f078` included the earlier uncommitted
cleanup. These comparisons used JDK 21, the pinned Gradle 8.14 and local
debug defaults. An initial run with the shared Gradle home had failed
reading transform metadata. The test builds succeeded offline using a
project home and read-only access to the shared dependency cache.

- Universal debug APK 274,220,179 bytes, ARM64 124,792,911 bytes and x86_64
  114,632,645 bytes. The single-ABI APKs contained the Flutter engine and
  both required speech libraries. The last ARM64 build also passed an
  independent comparison with Flutter's install checksum. Repeated Gradle
  builds took 12–15 seconds. No Android speedup is established.
- Logical size of `apps/mobile/build` went from 4,195,681,826 bytes after
  the universal build to 2,446,976,999 during the ARM64 run. This includes
  changes in test data and excludes Gradle's separate working cache.
  Two old generated kernels accounted for 157,236,968 bytes. A second
  maintenance pass reported zero eligible bytes.
- The local verification Web bundle took 89.84 seconds to build from
  scratch and 1.70 seconds on immediate reuse. The cache hit preserved
  the modification time of `main.dart.js`. Two independent fresh builds
  produced identical `main.dart.js`. Flutter's hook runner flagged
  `package_config.json` during initial compilation on this Windows host.
  A direct rebuild in the same disposable folder emitted no warning.
  Only `flutter_bootstrap.js` differed between those successive passes.
  These times compare a build with reuse of verified output.
- Flutter analysis and 51 tests across app brand, Morning and Evening
  passed. The six local Node suites for build storage, Web cache, fast
  verification, Android configuration, release identity and release retention
  passed 60 tests. The standalone Android release configuration check passed.
  No AVD or phone was started, and this did not exercise signed releases,
  application installation, hosted services or the full CI matrix.

### Local project cleanup and before/after comparison — 2026-12-12

The [cleanup audit](audits/2026-12-12-1833-testing-from-experience.md)
started at 18:33 CET on the uncommitted tree over `25c4f078`. Local comparison
included the earlier performance and Flutter work. The snapshot counted
physical lines including blanks, normalized to LF, and includes new helpers.
Flutter production went from 99,006 to 98,270 lines and FastAPI production
from 59,948 to 59,860. Six new Planner cases add 143 test lines.

- The six replay cases passed before and after the Planner extraction.
  Targeted post-change runs passed 206 and 379 tests respectively. The full
  run with `flutter test --no-pub -r expanded --concurrency=5 --name "^(?!.*component reference golden).*"`
  passed 2,134 tests. Flutter analysis and the visual contract passed.
  The six component comparisons run separately still failed. All 24 diagnostic
  images matched the existing failures by SHA-256. No reference was updated.
- The opt-in UI catalog ran 28 test files on each tree with separate output
  directories. Each run passed 627 tests and failed the same two new Series
  cases at 320 × 900 and 200% text with a 27-pixel bottom overflow.
  Both cases pass normally. The catalog-font variant reproduced the overflow
  separately. Of 127 captures, 126 were byte-identical. The only differing
  region in the live Focus capture was the start time, 403 pixels within a
  74 × 10 rectangle. The elapsed value and controls matched.
- Offline Java 21 `:app:testDebugUnitTest --rerun` passed 152 tests in
  22 suites. The environment's Java 25 could not configure Gradle 8.14.
  Both local FastAPI runs as a normal Linux user passed 2,070 tests and
  skipped the prepared Coach analysis image and subscription smoke tests.
  The Windows selection passed 315 before and after. Linux covered the
  executor socket tests. Ruff passed. The differential probe matched 24,862
  synthetic V4/V5 checks, including issue order and exception behavior.
- The storage dry-run protected the oldest, pinned and current releases.
  The normal Windows run of `npm run verify:release-cleanup` passed all 36
  tests after sandbox restrictions affected link and Git fixtures. Real
  historical downloads were checked separately with streamed GitHub hashes.
  No remote systems, migrations, installed devices or live providers were tested
  by these code checks.

### Local Flutter refactoring — 2026-12-12

The broad local run on the final Flutter sources passed 2,128 tests using
`flutter test --no-pub -r expanded --concurrency=4 --name "^(?!.*component reference golden).*"`.
The six excluded image comparisons were checked separately below. Additional
local differential probes compared the initial and final Dart logic for
10,000 seeded inputs each for tasks, websites, budgets and metric fallback,
99,840 Coach input combinations and 5,000 successive synthetic package
catalogs (45,000 searches and 214,764 icon lookups). All results matched.
These probes are checks against extracted logic with test doubles. They
are separate from the maintained Flutter and Android suites.

The [refactoring audit](audits/2026-12-12-1623-testing-from-experience.md)
compares the uncommitted Flutter tree at 16:23 CET over `25c4f078` with
the refactored tree. Targeted runs passed for navigation and list behavior
(111), Coach (140), Insights and feature boundaries (133), and Today (87).
These selections overlap. The opt-in UI catalog run passed 259 tests. Its
73 synthetic renders and 10 additional local Coach and Today renders matched
their pre-edit counterparts byte for byte. The six component reference
goldens still differed from the stored references when run separately.
All 24 diagnostic images matched the existing failures by SHA-256.

Offline Android `:app:testDebugUnitTest --rerun` passed 152 tests in
22 suites without skips. Flutter analysis and the visual contract passed.
This is local verification with synthetic inputs. It does not certify
installed hardware, production data, or end-to-end network timing.

### Local Flutter performance and regression pass — 2026-12-12

The [timing and regression audit](audits/2026-12-12-1536-testing-from-experience.md)
compares local changes over `25c4f078` with the earlier working tree.
The broad Flutter run passed 2,118 tests using
`flutter test --no-pub -r expanded --concurrency=6 --name "^(?!.*component reference golden).*"`.
The six excluded component reference goldens failed in a separate isolated
run. All 24 diagnostic images match the pre-existing files by SHA-256.
The tracked baselines and prior diagnostics were left untouched.

After two lint-only edits and adding the Liquid Glass guest router probe,
362 tests passed across 16 files covering the affected pages, app router,
shell, pager, Coach, Insights, daily capture, dashboard and Blocking.
An earlier targeted invocation had a missing Size import in the new test,
corrected before this final selection. The full suite preceded that addition.
Offline Android `:app:testDebugUnitTest --rerun` passed 152 tests in
22 suites, with zero skipped. Flutter analysis, documentation consistency,
the visual contract and the whitespace check passed.

Separate deterministic probes compared the before and after reports for 256
data sets, including 19,141 pair results, and exercised 72 direct tab changes
followed by 256 more changes in longer cycles with the guest app router.
The Android tests exercise JVM logic. No installed-device frame trace, physical
NFC test, signed APK, remote deployment or live service timing was attempted.

### Local App blocking and Focus performance pass — 2026-12-12

The local changes on top of `25c4f078` passed 484 targeted Flutter tests.
The selection includes blocking, Focus, Phone lock, Discipline and root
navigation. It covers staggered and failed usage reads, a 30-second timeout
with a late result, 120 tab changes, repeated variable-height selections,
bulk moves in a 250-row picker and both timer modes across the planned end.
Five extra taps on a pending Week read previously issued six reads in total.
The regression now requires one read and a working retry after failure.
Flutter analysis, the documentation and visual checks, and 152 Android JVM
tests passed. A fresh Android lint run reported zero errors and 117 warnings.
The Windows run used Java 21 and an isolated Gradle home after the shared
transform cache failed to load. Local SDK paths used escaped drive separators.

The 390 × 844 Liquid Glass widget test mounted six checkbox rows on first
display of a 250-app catalog, down from 250. This measures a synthetic
Flutter viewport. Package discovery, Android frame timing and OEM behavior
still need installed-device evidence. This local pass does not publish an APK.

The second pass compared the local first-pass code with the revised picker.
Two taps before the next layout in a scrolled 250-row list built 21 tiles
instead of 500. A 236-row group move built 250 instead of 500. Eight extra
fixed-seed runs exercised 400 steps with uniform and mixed row heights,
including return to the first row. The regression tests also cover
stale status reads after pause and discarding old charts on access loss.
In a simulated gateway trace, 18 taps cycling through Insights, Customize
and Plans issued 18 visibility calls instead of 54. Returning from inactive
on Plans kept the status read without an extra visibility call. These are
counts of Flutter work and bridge requests, not on-device speed estimates.

### Published RC45 — App blocking controls and Insights — 2026-12-12

[PR 79](https://github.com/MyLifeGraph/MyLifeGraph/pull/79) merged at 01:36:29 UTC
to `6c882a02808d7f1b9c80a566b8dbd2c537619f7a`. Its Git tree matches tested
head `648588dc93b324c602a6cce44a013c88656d90c6`.
[Verification 48912289235](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/48912289235)
passed **2,106 Flutter tests**, Android JVM tests and lint, the web build,
documentation and visual checks, and **2,070 backend tests with 2 skipped**.
The path selector skipped migrations/pgTAP and browser E2E. No backend, schema
or deployment code changed from RC44. The [focused audit](audits/2026-12-12-testing-from-experience.md)
records two reproduced regressions, local limitations and emulator coverage.

[Signed build 48913965520](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/48913965520)
and independent Android build tools confirmed `com.mylifegraph.app`, versionCode
**10000151**, certificate SHA-256
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
[Release 479061879](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.45)
was published at 01:49:09 UTC as Latest, with draft and prerelease flags false.
The APK has **153881261 bytes** and SHA-256
`1d1215fde0344117cdd301d2d5e9dde7fb31ffce1fb136b22c9f17dd47806699`.
The CycloneDX SBOM SHA-256 is
`f533c2555dc060ff2d06bd0d548ae656bbe2420af9b5178a4f22fd58dc62e260`.
GitHub sizes and digests matched all four uploads. Laptop, development VM and
VPS finalizers verified downloaded bytes and each rotated **154256116 bytes**
of managed RC44 artifacts into an equally sized RC45 bundle. The oldest
registered outputs and the laptop's pinned RC40 were retained.

Vercel production `dpl_HKcT84KX5nx8p8asrtM5rzZWxtYg` served the release SHA
on both existing aliases with HTTP 200 and CSP. Bounded retention removed two
obsolete app deployments after the target became ready. The installed VPS
helper promoted the sealed RC45 bundle. The host check reported API and Coach
ready. Public health and readiness returned 200 with the expected release and
the 85-migration identity
`6115290ea09c2092ebb186c5771fe8c9f55cd2d3621363d9f0234962664ea307`.
This covered provider readiness. A live authenticated Coach message and a
physical Samsung/NFC session remain separate acceptance checks.

The approved VPS cleanup removed three unused compiler snapshots, twenty
staging archives reproduced byte-for-byte from published Git tags, and seven
duplicate web verification files. The three measured disk deltas totaled
**376799232 bytes**. After preparation and artifact rotation, the host check
passed with **16344412160 bytes** free. Separately, removing 24 temporary
download copies after fresh GitHub byte verification freed **924622848 bytes**
on tmpfs. Release installations, fallback versions, repositories, credentials,
backups and signing material were protected. Evidence is under the ignored
`.tools/blocking-20261212/` directory.

### Published RC44: No limit Focus and Streak reminders — 2026-11-14

PR [77](https://github.com/MyLifeGraph/MyLifeGraph/pull/77) merged normally at
18:26:25 UTC to `24f169d111bbbe4a870657afadd0b9e33dab2036`, with exactly the
tested tree of `4f5e2544e629c48ea776091a62cfb5bd67f4447a`. Final required run
[43625278189](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/43625278189)
passes all seven gates: **2104 Flutter tests**, original reference goldens,
**2070 backend tests passed / 2 skipped**, Android JVM/lint, web build,
**38 pgTAP files / 766 assertions**, PG15/PG17 transition checks, full PG17
restore/deletion replay, and **8 serial browser E2E**. The same app tree also
passes **152 local Android JVM cases**. Initial CI exposed two stale migration
identity test snapshots; only exact expected head/count/digest values changed.
No assertion, golden, safety threshold, applied migration or dependency was relaxed.

Annotated tag `v0.1.0-pilot.1-rc.44` names that exact Main commit. Protected signed
build [43626697545](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/43626697545)
passes; independent laptop `apksigner` and `aapt` confirm package
`com.mylifegraph.app`, versionCode **10000149**, APK **153881261 bytes**, SHA-256
`86679f233bf676fa5a283f07242409094e9883f3587384c245d882f5af40e4b2` and unchanged
certificate `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
Source SBOM SHA-256 is
`869421fa3ff6a41ce3b36870beba2e18b4ba3bad820afd802c4e45252f0d8f87`.
[Release 445502037](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.44)
is published at **19:24:09 UTC**, non-draft, non-prerelease and Latest. All four
uploaded asset sizes/digests match before publication; byte-download proof is
required by each finalizer after publication.

The production Cloud project `oscrunlndfrecjilojja` initially had 83 migrations.
The fresh pre-rollout dry-run already finds both reviewed additive migrations
installed; no duplicate apply is run. Applying actor/time is not established by
this observation. The independent attestation confirms **85**, head
`20261114163504_streak_push_reminders.sql`, identity SHA-256
`6115290ea09c2092ebb186c5771fe8c9f55cd2d3621363d9f0234962664ea307`, unchanged
69-entry recovery prefix and true deletion guard. **All 13 function-body SHA-256
values** from the two migrations match the reviewed source exactly; both new RPCs
remain service-only and the Streak preference is not automatically enabled.
The normal local database is untouched.

The existing fixed helpers prepare/seal and promote the exact tagged VPS source;
public `/v1/health` and `/v1/ready` return 200 with RC44 source and the expected
85-migration identity. Full project check passes with Coach ready. The analysis
image revision remains
`4d47a6a1688e4706587f85027a6ebc35a98041e4a15b9b92aa7401e11c067ca9`.
No provider/configuration, OAuth/Auth callback, signing identity or unrelated
service change is made. Automatic Vercel production
`dpl_HSN4nKtjG5WRodyXhL7XNFcaLq4P` is READY for the same Main source; both
existing public aliases return 200, CSP and the exact compiled source identity.

The user explicitly approves removal of only the old original RC11 APK download.
Its fresh hash matches published asset 589315746; **149714095 bytes** are removed,
with **149721088 bytes** observed free-space increase. No other original download,
runtime/rollback version, source, backup or signing material is removed. Laptop,
VM and VPS finalizers pass: each registers the verified new bundle and removes
**154256116 bytes** of managed RC43 copies after fresh GitHub and downloaded-byte
proof. The VM independently completes both full verification rounds before apply;
its slower public GitHub transfer does not waive any hash, freshness or retention guard.
Initial VPS post-finalizer check passes with **16215457792 bytes** free, above the
15-GiB reserve. Bounded Vercel cleanup refuses the in-flight target, then safely
removes **3 obsolete app deployments** after READY; live plus two rollback
sources and other protections remain.

Evidence: ignored `.tools/release-20261114/`, separate VM release directory
`~/.local/share/mylifegraph-release-rc44.2zLxPjy2`, and signed-source directory
`~/.local/share/mylifegraph-rc44-signed.UcfQstWY`. This is automated/native-build,
public identity/readiness and provider-capability evidence. Physical Samsung NFC
RF, notification-shade/Doze, actual FCM receipt and a real authenticated Coach
turn are not claimed. Streak reminders remain optional under Settings → Push
reminders; both master consent and Android permission are required separately.

### RC44 release candidate and migration-identity test correction — 2026-11-14

Release of the current Focus/Streak candidate is explicitly authorized. PR 77
starts at `6cff7a4bb9182a4e2573fcdb04da3316cf65789e` on the captured Main base
`628aa1e234f5fbf0c0b84aef7189bc6da5f3205c`. Its first fresh CI database job
reproduces three stale exact-identity assertions: the test still expects the old
83-migration head/count/digest, whereas the complete new chain correctly has 85.
Only those expected values (and the missing-intermediate count) are corrected;
full digest equality, prefix, missing-history and privilege assertions remain.
The subsequent run passes all 38 pgTAP files/766 assertions and then exposes the
same stale 83-migration fixture in the PG17 restore precondition. Its exact
head/count snapshot is also updated to 85; the pinned server version, role-safe
flag, membership count, restored-source equality and real deletion replay stay
unchanged. This is test metadata maintenance, not a relaxed recovery check.
No production code or applied migration changes. Fresh hosted CI must pass on
the corrected candidate before protected merge and deployment.

### Local Streak catch-up Push extension — 2026-11-14

Uncommitted local candidate on base
`628aa1e234f5fbf0c0b84aef7189bc6da5f3205c`, preserving the preceding No limit
Focus changes. No PR, merge, new APK, publication or production migration was
requested for this addition. The following is local verification, not live delivery.

The optional default-off Streak preference adds ten/five-hour catch-up reminders
without changing Today streak credit or its 48 elapsed-hour deadline. Fixed copy,
Today tap routing, old-server capability hiding, old-client fingerprint preservation,
quiet hours, independent caps and fresh strict Capture evidence are covered.
A narrow/large-text test also reproduced a 108px quiet-hours control overflow;
responsive wrapping fixes it while keeping ordinary-size composition unchanged.

- **92 backend tests pass** across Streak windows/evidence/worker races/settings,
  existing Push routes and Today grace regressions; affected Ruff checks pass.
- **13 Flutter tests pass**, including migration-gated visibility, saving without
  enabling master consent and Liquid Glass at 320px/200% text. Flutter analysis
  is clean; Android lint also passes without rule/baseline changes.
- Android compiles and **152 JVM tests pass**, including both new receipt kinds,
  owner/session/expiry rejection and the central legacy/new destination allowlist.
- A physically separate network-disabled, read-only-root, RAM-only PG17 container
  accepts **85 migrations** under the non-superuser migration role. **29 Streak,
  15 existing check-in Push and 32 existing Android Push pgTAP assertions pass**.
  They include DST/skipped/repeated midnight, service-only privileges, exact due
  windows, no catch-up, dedupe/revision/timezone, independent rolling caps and
  completion between reservation and dispatch. The owned container is removed;
  normal/hosted databases and the pre-existing VM checkout are untouched.
- Docs consistency tests/registry/98-route inventory, visual guard and diff checks
  pass. The exact prescribed task-base affected npm selector first fails at
  host WSL `Bash/E_ACCESSDENIED`. An approved Git Bash rerun reaches the full
  selector: **2098 Flutter tests pass, 6 existing component reference goldens fail
  on Windows** (dark/light/space, mobile/desktop). Those component sources and
  reference images are unchanged by Streak. Source startup tests lack `setsid`,
  and the workflow's `python3` resolves to the unavailable Store alias. No current
  full-selector/Linux/E2E pass is claimed; no golden or threshold is regenerated.

Evidence: ignored `.tools/streak-push-20261114/` and the separate VM test folder
`~/.local/share/mylifegraph-streak-push.4cH5dRCx`. A shell wrapper's post-test exit
expression was incorrectly escaped; all three test plans and no failing assertions
were subsequently verified directly from their individual SQL logs. No product
assertion, historical migration, rule or golden was relaxed. Physical Samsung/FCM
background delivery, hosted migration, worker activation and production remain
unverified for this local addition. Rollout must use migration → API → updated APK
before explicit opt-in.

### Local No limit Focus and notification-shade resume — 2026-11-09

Local working-tree candidate on task base
`628aa1e234f5fbf0c0b84aef7189bc6da5f3205c`, branch
`codex/focus-no-limit-and-resume`. No commit, PR, signed APK, GitHub publication,
normal-database migration or production rollout is claimed. RC43 below remains
the published baseline. Explicit user consent permitted only a source copy to a
separate `vm-ts` development test folder and isolated RAM-database verification.

The original inactive→resumed shade regression fails before the lifecycle fix
and passes after it; genuine background refresh, terminal identity, delayed writes
and stale-state guards remain tested. The true `focus-open-end-v1` mode preserves
nullable planned time, measured duration, authenticated capability/no fallback,
request retry identity, Finish/Abandon, recovery and optional protection. Existing
timed starts retain their strict V2 reader. Additional 320px/200%-text tests
reproduce a 14px open-end heading/badge overflow in all four themes; the responsive
badge layout fixes it without changing the approved ordinary-size composition.

Evidence, with no weakened assertion, reference golden, threshold or dependency:

- Full Linux Flutter snapshot: **2096 tests pass**, including all unchanged
  component reference goldens; analysis is clean. Final mode-validation and
  responsive-header deltas are subsequently covered by **164 affected Flutter
  tests** on both the laptop and the isolated Linux VM, including all four
  themes at 320px/200% text; final VM analysis is clean.
- Complete isolated backend: **2036 passed, 2 skipped**, with clean Ruff and
  unchanged hash-locked requirements in a separate test venv. The complete suite
  and Ruff pass again after final strict timed-response validation.
- Android compilation and **150 JVM tests pass**. Lint passes after correcting
  the ignored, Flutter-generated local SDK path escaping and rerunning only
  `lintAnalyzeDebug` with its documented `--rerun` option. No baseline/rule change.
- A network-disabled, read-only-root, RAM-only Supabase PG17 container accepts
  the entire **84-migration chain**, then passes **22 new open-end pgTAP cases**
  and **51 unchanged scheduled Focus cases**, including owner/RPC privileges,
  exact retry/conflict, single-active protection, measured terminal duration,
  audited correction and deletion order. Migrations run under a separate
  non-superuser `postgres` role; the owned test container is removed afterward.
  Normal local/hosted databases and the existing VM checkout stay untouched.
- Docs checker tests, the registry and 98-route inventory, the visual contract,
  and `git diff --check` pass. The prescribed task-base affected selector was
  attempted through npm and remains failed/closed on this Windows host:
  WSL access is unavailable; Git Bash reaches the unchanged checks but lacks
  `setsid` and a working `python3` entry. Original unrelated untracked output/tmp
  also force full selection. Windows reference-image mismatches are not accepted
  as new goldens; the complete Linux run verifies the original references.

Real Flutter-renderer captures with synthetic data are locally available under
`.tools/ui-catalog/focus-no-limit-final-20261109/`: setup and running stopwatch.
They are actual widget renders, not ImageGen concepts or physical-device photos.
No installed Samsung notification-shade trace, NFC RF, reboot/Doze or background
notification delivery is claimed. There is no release-ready full-selector/E2E or
live-service acceptance claim for this local task.


### Published RC43: Phone Lock setup and compact Focus — 2026-11-09

PR [75](https://github.com/MyLifeGraph/MyLifeGraph/pull/75) merged normally to
`bca944023bb3efe986bad79d9a9c43b77281f87d` at **13:12:45 UTC**, with exactly the
tested tree of `1b9a884581ac3299b66cc6f64ac75dbb26e72337`. Required checks and
administrator enforcement remain enabled. PR run `42621314132` passes; full
manual CI [`42621310950`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/42621310950)
passes all seven gates, including fresh migrations/pgTAP and **8 browser E2E**.
**2083 Flutter tests**, all reference goldens, Android JVM/lint, source/docs/visual
and web build pass; backend **2031 passed / 2 skipped**. No assertion, golden,
threshold, security gate or dependency was relaxed. Local targeted verification
separately passes 73 Flutter and 147 Android JVM tests.

The additive native readiness diagnostics retain the same start authorization.
Manual and Focus setup lead to existing permission setup when required, reread
readiness on return/pull-refresh and preserve the draft. Focus uses its compact
header/row and pull-refresh; duration, linkage, canonical start/finish, recovery,
NFC and phone/emergency enforcement remain unchanged. Actual renderer captures
are in ignored `.tools/phone-lock-refine-20261109/index.html`.

Official signed workflow `42623574505` passes. Release
[`v0.1.0-pilot.1-rc.43`](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.43),
id `439151564`, published **2026-11-09 13:23:29 UTC**, is independently confirmed
non-draft, non-prerelease and GitHub Latest. Package `com.mylifegraph.app`,
versionCode **10000147**, APK **153881261 bytes**, SHA-256
`3c7200167705825a5c782641581ead9cea5a76c8f557357bf4309d928b7c33af`.
Independent laptop apksigner/aapt verification passes with unchanged signing
certificate `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
SBOM SHA-256: `386de880f4697f991c39efdf2e5313f5710616a8bd8c104d9943f596c9abade0`.
All four uploaded asset sizes/digests match before publication.

VPS immutable preparation, unchanged analysis-image verification, atomic RC43
promotion and complete project check pass, including Coach capability. Public
health/readiness return RC43/source `bca9440`, the unchanged **83** migrations,
head `20261006135421_coach_operator_sol61_standard.sql` and digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
The matching automatic Vercel deployment `dpl_DRfVPohBdyuzrazboikFEpUSkXLS` is
READY; public checks at **13:25 UTC** confirm both established app origins return
HTTP 200, retain CSP and serve that exact Main source. Initial bounded Vercel
cleanup removes two obsolete app deployments while retaining live, rollback,
active-preview, domain and recent-output protections in both allowlisted
projects. The closing documentation-only Main merge uses the same product code;
its automatic web build and repeated bounded cleanup are checked separately in
the delivery logs. No duplicate production deployment was created. No schema,
Auth, Google, domain, provider or configuration changes were made.

With separate exact owner approval, four original RC39 download copies are
freshly matched to published GitHub SHA-256/asset identities, then individually
removed: **153993804 logical bytes**, observed free-space increase **154005504
bytes**. No other original was removed. Laptop, VM and VPS publication finalizers
each verify the tag, non-draft release, uploaded identities and freshly downloaded
hashes before bound cleanup. Each registers **154256116 bytes** of RC43 and removes
the same size of managed RC42 output; this is replacement, not net space savings.
Oldest/newest, pins, original downloads, dirty VM checkout, user data, signing
material and active/rollback installations remain protected. VPS verification
downloads use RAM. Final project check passes with **16149307392 bytes** available,
above the unchanged **16106127360-byte** reserve. A wrapper-only CRLF error in the
last disk-display command was corrected by a fresh successful read-only check;
retention and runtime checks had already completed successfully.

Evidence: ignored `.tools/phone-lock-release-20261109/`, including publication,
three-host finalization, protected cleanup and public live proofs. Physical
Samsung/NFC RF, Doze/OEM and authenticated real Coach-turn acceptance remain
separate gaps; this release does not claim those tests.

### Local Phone Lock readiness / compact Focus — 2026-11-09

Local task based on `6838c27494e9abf44c77431ed7a7fabc1891e9b5`, not a
publication or installed-Samsung claim. Three new regressions fail before the
fix: both manual/Focus missing-readiness setup journeys have no actionable setup
button, and inactive Phone lock has no pull-refresh. After the fix, **73 targeted
Flutter tests pass** across Phone Lock, Focus page/lifecycle and the Focus timer
gateway. Coverage includes returning from permissions without losing the draft,
native prerequisite hints, missing NFC blocking, narrow/large-text setup in all
four themes, canonical start/retry and foreground timer retention. Optional native
diagnostics are additive; older status payloads retain the generic setup hint.

Android Kotlin compilation and **147 JVM tests** pass with zero failures/errors.
Fresh Android debug Lint passes after correcting two pre-existing SDK-path
escaping errors only in ignored `android/local.properties`; no tracked build
configuration or dependency changes. Targeted Dart analysis reports no issues;
docs (19 tests), visual contract and `git diff --check` pass.

Actual Flutter renderer captures with synthetic data pass and are visually
inspected in ignored `.tools/phone-lock-refine-20261109/index.html`. They are not
generated mockups or physical-device evidence. The Focus start controls fit at
390×844 from the page top. Native enforcement and canonical Focus semantics are
unchanged. No production, Auth, schema or provider changes are made.

The mandatory affected command uses the recorded task base. Pre-existing unknown
untracked `output/`, `tmp/` and failure artifacts select the full gate; Windows
source startup tests cannot proceed because `setsid` is unavailable. The blocked
local test runner was interrupted; this is not a full CI pass. The existing
untracked artifacts are preserved. Evidence logs are in the same ignored folder.

### Published RC42: Phone Lock and Focus reminders — 2026-11-08

PR [73](https://github.com/MyLifeGraph/MyLifeGraph/pull/73) merged to
`c26a67532da1c5eaf2aa874a41c47235c64d6216`, with the exact tested tree of
`116d0c48f062afd323578b06b38bcd5c592c084f`. Full Linux manual CI
[`42432397047`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/42432397047)
passes all seven gates; PR run `42432400073` also passes. **2074 Flutter tests**,
all reference goldens, Android JVM/lint, source/docs/visual, web build, fresh
migrations/pgTAP and **8 browser E2E** pass. Backend: **2031 passed / 2 skipped**.
No reference image, assertion or tolerance was relaxed.

The final actual-emulator journey passes Phone Lock timer/Home/sleep/wake,
dialer access, synthetic saved-chip proof, rejected replacement proof, recovery,
notification shade retention, delayed-alarm expiry and stale-session isolation.
Before the last correction, two exact cases fail: a batched OS alarm leaves the
Focus end reminder late, and requesting notification permission after Phone Lock
takes focus leaves the request pending. Both pass on the corrected APK. A second
real emulator reboot restores lock and countdown before opening MyLifeGraph;
the unchanged five-minute timers then naturally release Phone Lock and post the
Focus end reminder without opening the app. The task-owned emulator is stopped.

Signed tag workflow `42433615480` passes. Release
[`v0.1.0-pilot.1-rc.42`](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.42),
id `437959181`, published **2026-11-08 01:28:57 UTC**, is non-draft,
non-prerelease and independently verified as GitHub Latest. APK package
`com.mylifegraph.app`, versionCode **10000145**, **153881261 bytes**, SHA-256
`2aeee72f08641d49025cea39010591d483e28d4e9e677de9f7e6f2bb3100741a`.
Independent laptop apksigner/aapt checks pass, retaining certificate SHA-256
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
SBOM SHA-256: `b7927e123e9dfd577d9cec0141e5ecfabde94843b4fe8af2dc57df18cebbbdf5`.

VPS immutable preparation, unchanged analysis-image verification, atomic promotion
and the complete project check pass. Public health/readiness return RC42 and the
unchanged **83** migrations, head `20261006135421_coach_operator_sol61_standard.sql`,
digest `4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
Coach capability is ready; no authenticated live Coach turn is claimed. Vercel
`dpl_6dEgM5vHqnA79bTnijPE1nEAY5DH` is READY on the existing production project.
Both established public app origins return HTTP 200, retain CSP and serve the
RC42 source. The matching automatic deployment was reused. A separate blocked
GitHub deployment status in the other account scope is not the live project.
No schema, provider, Google login, domain or Auth configuration changed.

Laptop, VM and VPS finalization each independently verify publication, tag,
four uploaded identities and freshly downloaded SHA-256 before their bound
dry-run/apply. Each removes **154059340 bytes** of managed RC41 output and
registers **154256116 bytes** of RC42 output: this is retention replacement,
not a claim of net freed space. Oldest/newest, pins, original downloads, dirty
VM checkout, signing material and active/rollback server installations remain
protected. VPS downloads use RAM; final project check passes with **16120942592
bytes** available, above the unchanged **16106127360-byte** reserve. Vercel
bounded cleanup removes two obsolete app deployments while preserving live,
rollback and other protections; the separate website retains its protected
insufficient-history outputs.

Evidence: ignored `.tools/phone-lock-implementation-20261108/`. Actual local
screenshots are in its `index.html` gallery. Physical Samsung/NFC RF acceptance,
real emergency calls and Doze/OEM delivery remain separate gaps. Phone Lock is
consumer app protection; no device-owner kiosk or unconditional delivery claim
is made. This documentation-only follow-up does not require another APK.

### Local Phone Lock and Focus countdown candidate — 2026-11-08

Task base `f9a83295ea499a5303efd95461e01ed21f2194e0`. This additive candidate
introduces independently persisted Android Phone Lock and device-local normal
Focus countdown/end notifications. It does not change schema, canonical Focus
completion, Discipline rules, provider configuration or existing plan data.

Local Flutter analysis is clean. The combined Phone Lock/gateway/Focus/lifecycle
selection passes **64 tests**; the expanded native-decoder status selection
passes **14 tests**. Existing lifecycle/status fixtures now scroll to their
real controls before acting; their behavior assertions are retained. Android
`:app:assembleDebug :app:testDebugUnitTest :app:lintDebug` passes with the
installed Java 21 toolchain. Docs checks pass **19 tests**, and the visual-source
policy passes. The captured-base affected dry-run selects Full. The Windows
source gate stops because `setsid` is unavailable; no Full-gate pass is claimed.
The complete local Flutter run finishes **2068 passed / 6 failed**. All six
failures are unchanged Windows dark/light/space mobile/desktop component-reference
goldens, also recorded for the preceding release. No reference or tolerance is
changed. The canonical Linux candidate run must still prove these tests and the
Full release gate before promotion; historical Linux success is not a waiver.

An isolated Pixel 10 Pro Android emulator runs the actual debug APK, SHA-256
`a998f0b659a381449a0cf5063c0ab54051b5d56b834690982a447ec9ce75a8ab`.
Repeated native instrumentation passes timer expiry, Home/sleep/wake relock,
actual dialer opening, rejected replacement-chip proof, non-resetting recovery,
and unchanged existing plans. It also passes ongoing Focus notification,
shade collapse retention, one-time end reminder, dismissed-alert deduplication,
and stale-session clear isolation. Focus expiry does not unlock an NFC lock.
The NFC proof is synthetic; no RF chip scan, physical Samsung behavior, real
emergency call or Doze deadline guarantee is claimed.

An actual emulator reboot completes and restores both the lock and Focus
notification before opening MyLifeGraph, with the elapsed deadline correctly
rebased and Phone/Emergency visible. The natural expiry test then exposes a
delayed inexact Android alarm: Phone Lock ends correctly but the end reminder
does not appear within the observation window. A deterministic delayed-alarm
case reproduces the missing reminder on the previous APK. A separate real
Activity test reproduces a pending permission request becoming stuck after
Phone Lock takes window focus. The candidate adds one cancellable local deadline
alongside the unchanged alarm fallback and forwards pending permission UI to the
focused Activity; this does not add exact-alarm, wake-lock or service permissions.
The same delayed-alarm regression and complete native journey now pass on the
corrected APK. The identical Activity/permission reproduction also passes
(`pendingPermissionStuck=false`, `permissionPromptOnPhoneLock=true`). The
observer waits for asynchronous Android notification posting before inspecting
it and separately verifies that a stale clear retains the newer stored ID.
Fresh Linux acceptance is still required for this final native correction.

Actual unchanged Android screenshots and Flutter-renderer captures are in the
ignored `.tools/phone-lock-implementation-20261108/` gallery and
`.tools/ui-catalog/phone-lock-implemented-20261108/`. Instrumentation remains an
ignored emulator/debug-only harness and is not part of the production APK.
This paragraph records local evidence only, not publication or production state.

### Published RC41 and bounded release-download correction — 2026-11-05

PR [71](https://github.com/MyLifeGraph/MyLifeGraph/pull/71) merged to
`87a278711c663c8b59a71338dcf8e156ca80072f`, with the exact tested tree of
`14cf724b56dbede54963864649afbb2da72989a4`. Full Linux manual CI
[`42101138480`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/42101138480)
passes all seven gates; PR run `42101141846` also passes. All Flutter tests and
reference goldens, complete Android JVM/lint (including dependency-owned tests),
web build, source/docs, fresh migrations/pgTAP and **8 browser E2E** pass. Backend:
**2031 passed / 2 skipped**. The six Windows golden and twelve dependency-test
failures from the local audit do not reproduce on canonical Linux. No reference
image, assertion or tolerance was relaxed.

Signed tag workflow `42103362560` passes. Release
[`v0.1.0-pilot.1-rc.41`](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.41),
id `435695658`, published **2026-11-05 20:38:55 UTC**, is non-draft,
non-prerelease and verified GitHub Latest. APK package `com.mylifegraph.app`,
versionCode **10000143**, **153684485 bytes**, SHA-256
`22baf838dcccbb3ea55ff431affaa171317d885b32ba9bb6e7425074696f30b7`.
Independent laptop apksigner/aapt checks pass and retain certificate SHA-256
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
SBOM SHA-256: `6d4f98efd7d454bea0b0074219d80f8ef1c3f7a6e328a02744af640a71d158b1`.
The first download wrapper incorrectly assumed a sequential RC versionCode;
the repository's first-parent identity derives **143** and the wrapper was
corrected. No artifact or versioning rule changed.

VPS immutable preparation, unchanged analysis-image verification, atomic promotion
and full project check pass. Public health/readiness return the RC41 SHA/tag and
the unchanged **83** migrations, head
`20261006135421_coach_operator_sol61_standard.sql`, digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
Coach capability is ready; no authenticated live Coach turn is claimed. No schema,
provider, authentication, permission or native Blocking policy changed.
Vercel `dpl_CYHQMYi2cgEn22iAXcUdL2y9hEJt` is READY; both public app origins return
HTTP 200, retain CSP and serve the RC41 source. The automatic deployment was reused.

Four specifically approved RC40 original download copies were reverified against
fresh GitHub asset identities, then removed: **153993804 bytes**. Runtime and
rollback installations were not touched. VPS bounded finalization independently
verifies publication/tag/upload/download SHA-256 and removes **153993804 bytes**
of managed RC40 output. The final VPS project check passes with **16258428928
bytes** available, above the unchanged **16106127360-byte** reserve. Laptop
finalization passes with zero removals because its RC40 copy is pinned; oldest,
newest and protected copies remain. Vercel bounded cleanup removes two obsolete
app deployments while preserving current/live and rollback sources; the separate
website retains its insufficient-history outputs.

VM finalization with the reviewed standalone tool also passes fresh publication/tag/upload/download proof and removes **153993804 bytes** of managed RC40 output. The new helper fingerprint is `5416d29515ba94c15ef418e13a51342c9a1fbb6b330c2f56976020b5facf791c`; older helpers and VM checkout changes remain intact.

Actual VM finalization with the old tool fails at its fixed two-minute asset
deadline. A deterministic controlled 130-second stream reproduces this; the
already prepared local correction was reviewed and is included in the separate
workflow follow-up. All **36 retention tests pass**: API/header limits remain
30 seconds; each asset uses one size-aware **2–10 minute** deadline across
redirects/body. Fresh downloaded-byte proof, bounded size/origins, pins, locks
and fail-closed cleanup remain enforced. Earlier helper copies and the dirty VM
checkout remain untouched. This tooling-only follow-up needs no new APK.

Evidence: ignored `.tools/release-20261105/`. Physical Samsung/NFC, OEM background
behavior and preserved whole-day device usage across reboot remain separate
acceptance gaps. Focus foreground refresh is included in the signed APK; cold
starts still require a canonical read.

### RC41 publication preparation — 2026-11-05

The user authorizes publication of the local Focus foreground, confirmation and
reflection fixes. Remote protected Main is independently confirmed at
`c583d65f9183e8673dc45f00b3f60db100c90c16`; latest public release is RC40.
Existing unrelated retention edits and media remain outside the candidate.
Canonical Linux checks must establish the final candidate's result; Windows
golden/dependency-test findings below are not waived or silently hidden.
No new schema, native enforcement or provider configuration is proposed.

### Local 40-minute experience audit — 2026-11-05

Base `c583d65f9183e8673dc45f00b3f60db100c90c16`; local working tree with
pre-existing Focus foreground-refresh and unrelated retention edits. The audit
adds two independently reproduced Focus bug groups: stale Abandon/emergency
confirmation after resume, and delayed history reads overwriting confirmed
reflection save/delete. Thirteen new permanent cases cover their negative and
positive variants. See the [run report](audits/2026-11-05-testing-from-experience.md)
and [experience catalog](testing/experience-catalog.md).

- Focus page/controller/domain/reflection/lifecycle selection: **107 passed**.
- Final complete Flutter run: **2053 passed / 6 failed**. Failures are the existing
  dark/light/space mobile/desktop component reference goldens on Windows; inspected
  images show no new task layout change. References/tolerances remain unchanged.
- Additional ignored Insights probe: **64 passed**, covering 320 seeded variants
  of sparse/invalid/duplicate observations, windows and sparse Focus availability.
- Fresh Java-21 `:app:testDebugUnitTest --rerun-tasks` (excluding unchanged Flutter
  compilation) executes **141 tests, zero failures/errors**. App debug lint also
  passes. The broader dependency-owned suite fails twelve DataStore rename tests
  in `shared_preferences_android`; this is not a clean whole-Gradle-suite claim.
- Selected fake-repository backend Focus/learning/pattern/Today/streak/sleep tests:
  **110 passed**. No database or live provider calls.
- Flutter analysis: **no issues**. Documentation consistency **19 passed** and
  visual-source policy **1 passed**; diff hygiene passes. Captured-base affected **dry-run** selects
  Full because of unrelated retention/media paths; no full release gate claimed.

Actual isolated emulator Blocking checks pass three 20-second usage measurements,
32 shade/Home/revisit cycles (16 with sleep/wake), permission revoke/restore,
service rebind and explicit-dismissal behavior. The old QA debug APK has unchanged
Blocking/native code; it does not prove this task's new Focus Dart fixes. The
reboot harness times out at 100 seconds, then boot eventually completes and the
service is already running before opening MyLifeGraph. A later visual capture
confirms the countdown after System UI recovers from an ANR. Android's own history
has lost earlier QA events after that emulator reboot; the remaining 70.501-second
source agrees with native `usedMs`. Whole-day reboot preservation and physical
Samsung/NFC acceptance remain unverified. No claim of immediate startup.

Evidence: ignored `.tools/experience-20261105/`. No commit, push, PR, new signed
APK, production deployment or schema change. Final editor gesture acceptance is
inconclusive because the emulator UI tree disappears intermittently; no crash
is logged. The test window ran 18:30:16–19:10:17 UTC (40 minutes 1 second);
the isolated emulator was stopped. Closing records are in the linked run report.

### Local Focus foreground refresh — 2026-11-04

Task base `c583d65f9183e8673dc45f00b3f60db100c90c16`. Three delayed-resume
widget regressions reproduce the disappearing countdown before the fix. After
the fix, the Focus page/controller/domain suites pass **79 tests**, including
retained timer/action locking while a read is pending, canonical removal of an
ended session, explicit error handling and an injected-clock suspension jump.
Docs checks and diff hygiene pass. Affected dry-run selects Full because the
checkout also contains pre-existing unrelated retention edits and untracked
media; no Full-gate pass is claimed for this local change. No physical Samsung,
cold-process restoration, new APK or remote publication is claimed.

### Published RC40 experience fixes — 2026-10-29

PR [69](https://github.com/MyLifeGraph/MyLifeGraph/pull/69) merged to
`3f69b3124bed5b5e1b9053a0de8340b76ebe531c`, with exactly the tested candidate
`7c13417081b237eb82b590734916ca26b35a5794` tree. Full Linux manual CI
[`40941764818`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/40941764818)
passes all seven gates: **2042 Flutter tests**, clean analysis, Android JVM/lint,
**2031 backend tests passed / 2 skipped**, fresh migrations/pgTAP and **8 browser
E2E tests**. PR run `40941777919` also passes. No golden references were changed;
the earlier six Windows differences do not reproduce on canonical Linux.

Signed tag workflow `40944250754` passes. Release
[`v0.1.0-pilot.1-rc.40`](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.40),
id `428344492`, was published at **2026-10-29 20:15:53 UTC**, non-draft,
non-prerelease, and is verified as GitHub Latest. APK package
`com.mylifegraph.app`, versionCode **10000141**, **153618949 bytes**, SHA-256
`c86a54807671a1831b5b6435a2933c8b66a000f3676b4885bc5bb42d613b8eb1`.
Independent local apksigner verification passes, retaining certificate SHA-256
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`;
aapt confirms package/version. The temporary test JDK was incomplete; this
verification used the existing complete Android Studio runtime. This is not a
dependency change. The SBOM SHA-256 is
`609ea2631643f65f35e3cd63a263bcf5702fffccc292b4c5049233c9bb4a439e`.

The slow laptop upload was stopped before any asset appeared in its unpublished
draft. The VPS then downloaded the same successful official Actions artifact,
matched the independently checked APK/SBOM bytes, uploaded all four assets,
verified their uploaded identities/digests, and published the existing draft.
The ignored emulator entry/APK was never used for distribution.

VPS preparation, immutable analysis image, promotion and complete project check
pass for RC40/Main SHA. Public health/readiness confirm that identity, migration
count **83**, head `20261006135421_coach_operator_sol61_standard.sql`, and digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
Coach capability is ready; no authenticated live conversation is claimed.
No schema, provider configuration, signing identity or dependency changed.

Vercel production `dpl_8x5VhaMurUsvMKP5QeT8Kyt5R4zm` is READY. Both existing app
origins return HTTP 200, retain CSP and serve `main-3f69b3124bed5b5e1b9053a0de8340b76ebe531c`
in main.dart.js. An automatic same-source build and a manually started duplicate
overlapped. Cancelling the duplicate left Vercel's project target pointing at the
cancelled output while the actual public aliases worked. Retention stopped safely;
promotion of the current live output returned 409. A fresh same-source production
deployment completed READY and restored a consistent target. The subsequent
bounded cleanup succeeded: **four obsolete deployments removed**, live/current
outputs and two trustworthy rollback sources retained; the separate website
project retained its insufficient-history outputs. No safety gate was relaxed.

Post-publication finalization on laptop, development VM and the publishing VPS
verifies the non-draft release, annotated tag, uploaded assets and actual
downloaded SHA-256 bytes before removal. Each primary store removes **153993804
bytes** of registered RC39 output, retaining oldest/newest and protected copies.
These are removed registered bytes, not a claim of net disk gain after new
release copies/builds. Original downloads, other repositories and historical
foreign stores remain protected. The separate explicitly approved eight-file
legacy deletion below removes **308053144 bytes**. After all VPS finalization,
the complete project check still passes and disk availability is **16209965056
bytes**, above the unchanged **16106127360-byte** build reserve.

Evidence: `.tools/release-20261029/`, including signed artifact, apksigner,
database/backend/browser logs, live proof and all three finalization logs.
Physical Samsung/OEM behavior and NFC acceptance remain separate device checks.
This follow-up records delivery only; it requires no new APK or application
rollout. The preceding candidate failure notes remain historical context.

### RC40 publication candidate — 2026-10-29

PR 69 publishes the local experience fixes. Candidate `b66e845` passed complete
Linux Flutter, analysis, Android JVM/lint, backend, web build and docs/visual
checks. Full runs `40938542906` and `40938545029` encountered repeated public
registry rate limits before database/browser assertions; those gates are not
waived. The database and browser jobs now authenticate GHCR downloads with the
ephemeral GitHub job token and job-local `packages: read` permission. Docker
credentials stay on the disposable runner and are not cached or uploaded.
No image tag, CLI version, schema, database assertion or release gate changes.
A fresh exact-SHA full CI run must verify this correction before Main/release.
The authenticated CLI-start attempt still fails pulling its existing
`ghcr.io/supabase/postgres:17.6.1.136` runtime image. Both jobs now explicitly
preload that same image through the authenticated Docker client before starting
Supabase; the original PostgreSQL compatibility-image matrix remains in place.
This is not yet pass evidence and does not authorize skipping either gate.

Authorized VPS capacity preparation removes exactly eight original RC37/RC38
download files after fresh size/hash checks against published assets:
`/home/mylifegraph-matthias/mylifegraph-rc37-signed.0J93mwEz` and
`/home/mylifegraph-matthias/mylifegraph-rc38-signed.elkmdUss`.
Removed bytes: **308053144**; active/rollback installations and RC39 are retained.
The explicit eight-file user approval is separate from automatic retention.

### Local experience continuation — 2026-10-29 18:37

Base `8805ab6867f84fbfedeb5cc246c4a8bf89751efd`, same local working tree;
no commit, push, release or deployment. Existing unrelated release-retention
edits remain untouched. This continuation adds one confirmed native defect:
Chrome's English unfocused address-bar security annotation caused a configured
host to be rejected by strict URI parsing. Actual Android failure and a red JVM
regression precede the narrow address-bar-only fix. Domain-entry validation,
rule authority and other browser adapters are preserved.

Evidence in `.tools/experience-20261029-1837/`:

- Full Flutter suite after final Dart behavior changes: **2036 passed, 6 failed**
  in 6m29s (`flutter-full.log`). The same six pre-existing Windows component
  goldens have exactly unchanged pixel-difference counts. This is not a green
  full gate. Subsequent production changes are Kotlin only.
- Two seeded picker-sequence tests pass (fixed/variable heights, fifty steps
  each); two new Coach keyboard/late-reply cases pass. These are included in the
  full Flutter count above, not additional full-suite passes.
- Final `dart analyze --fatal-infos` passes (`analyze-final.log`). Its isolated
  process-local LOCALAPPDATA avoids the preceding Windows analyzer-cache failure.
- Native JVM after the complete browser fix: **141 tests, 20 suites, zero failures**.
  Android lint initially fails only on two generated local SDK property escapes;
  the corrected local configuration passes. `native-complete.log` records the
  successful combined JVM, lint and debug build. No lint baseline or diagnostic
  is suppressed.
- Planner/Deadline fake-repository group **109 passed**; terminal Focus, Weekly
  Review and shared Today-read context group **26 passed**. No database changes.
- Fresh debug builds run on the isolated read-only/no-snapshot Android 17/API 37
  emulator. Five-case status matrix, thirty-two shade/Home/sleep/wake cycles,
  permission/rebind recovery and three timed foreground intervals pass. The
  twenty-second intervals measure 19.843, 19.914 and 20.024 seconds.
- Actual reboot recovery passes without opening MyLifeGraph; the timer appears
  14.77 seconds after launching the target. Recovery is not instantaneous.
  Ten app Return/Home cycles pass with detection taking up to 4.702 seconds.
  Explicit notification dismissal is invoked through its native delete Intent.

Installed-browser recheck passes three denied-tab/Return/reopen cycles, an
allowed-host visit and three app Return cycles, with plan and Discipline state
unchanged (`browser-neutral-complete.log`). Chrome's annotated neutral address
is recognized as completed without waiting for the old timeout. Documentation
consistency passes after the audit updates (`docs-closeout.log`); the visual
contract and `git diff --check` also pass. The affected selector dry-run uses the
captured base and selects `verify:full` because this checkout includes unrelated
retention edits and old untracked artifacts. It is not a passed full gate.

Actual Android UI also verifies selected-target viewport anchoring and site
deselection order, editor/Customize section swipes, reverse-scroll retention,
Save/reopen, keyboard Save and cancelled-title restoration, native preview and
the configured delayed block overlay. A Home press with one second remaining
retains the overlay; ready Return
exits safely. Three-plan handle drag changes only order, with identical per-plan
payload hashes through refresh and edit cancellation. Discipline's default
three-minute background permanent unlock completes before app reopening;
optional thirty-second stay-on-screen mode preserves shade countdown, resets on
tab leave, supports Stay focused cancellation and prevents policy edits while
locked. Selected temporary unlock completes automatically and survives sleep/wake
with its persisted deadline unchanged. Full fifteen-minute device expiry is not
claimed. Evidence: `ui-journey.jsonl`, `discipline-native-proof.jsonl`, and the
named native screenshots/proofs in the same ignored run directory.

The emulator-only direct BlockingPage entry is an ignored test fixture with
production widgets/native gateways and synthetic local plans; it bypasses the
account navigation entry and proves neither Auth nor real backend integration.
Its debug APK is a test artifact, not a distribution candidate; a later release
must rebuild the normal production entry using the standard signed workflow.
Physical NFC, Samsung/OEM power management, live providers and production state
remain unverified. See the [continuation audit](audits/2026-10-29-1837-testing-from-experience.md).
The isolated emulator is stopped; final execution/shutdown verification completed
at 20:09:13 CET, before the requested 20:10 cutoff. All changes remain local.

### Local experience-based regression run — 2026-10-29

Base `8805ab6867f84fbfedeb5cc246c4a8bf89751efd`, uncommitted local fixes only.
Two reproduced picker defects are fixed: stale bottom anchoring space after a
short search, and rapid taps choosing an already-moving row as scroll anchor.
No native/backend behavior, persistence, schema or provider configuration changed.
Existing unrelated release-retention edits remain separate and untouched.

Current evidence in `.tools/experience-20261029/`:

- Initial full Flutter run: **2028 passed, 6 failed**, before the new fixes.
  Failures are the existing Windows dark/light/space mobile/desktop component
  reference goldens. References were not regenerated to hide the differences.
- Final focused list/editor/icon regressions: **20 passed**, after both fixes;
  includes 25/250 targets, short search, two real WidgetTester taps before layout,
  and custom website insertion while preserving the reading anchor.
- Adjacent correlation/calendar/Coach tests: **56 passed**, including four new
  seeded source-order tests (160 permutations across short/long, Focus/no-Focus
  fixtures); stored evidence/ranking must not depend on input arrival order.
- Fresh Android JVM execution: **137 tests, 19 suites, zero failures**;
  `:app:testDebugUnitTest --rerun :app:assembleDebug` succeeded. Earlier Android
  lint also succeeded. The local debug APK is not a signed release or installed
  device acceptance, and predates the second Flutter picker fix.
- Selected Python streak/Today/learning/sleep tests: **86 passed** with fake
  repositories; one pytest cache permission warning. No database was changed.
- Opt-in widget render capture: **1 passed**, eight actual synthetic-fixture
  editor/Customize images; not screenshots from an installed user's device.
- Final full Flutter run after both fixes: **2032 passed, 6 failed** in 16m49s;
  the same six pre-existing component goldens, with unchanged difference counts.
  No new functional test failure. Log: `flutter-final.log`.
- Visual contract, documentation and `git diff --check` passed. Dart formatting
  passes for all three changed Dart files.
  `dart analyze --fatal-infos` exits 4: the analysis server fails during shutdown
  deleting its own local `AppData/Local/Dart/perf/21588` file (Windows error 1920).
  This is incomplete analysis, not an application diagnostic or a passed gate.

The affected-selector dry-run used the captured base above and selected
`verify:full` because the checkout also contains unrelated retention changes and
untracked artifacts. It is selection evidence, not a passed full gate. No database
or browser integration gate is claimed for this local widget change. The isolated
read-only emulator did not finish boot and was stopped cleanly. Physical NFC,
Samsung startup/battery behavior, real notification shade, provider turns and
production state remain unverified by this run. Dated execution detail:
[run audit](audits/2026-10-29-testing-from-experience.md).

### Published RC39 Blocking status colors — 2026-10-27

PR [66](https://github.com/MyLifeGraph/MyLifeGraph/pull/66) merged to
`0cafd3b7b8934326fc24d20370da21464851765b`, with the same tree as tested
candidate `d5b923c799bd1d7e3dda07e2e5569c02b1fe6806`. Full Linux manual run
`40510578954` passes all seven jobs, including **2034 Flutter tests**, clean
analysis, Android JVM/Lint, backend, fresh migrations/pgTAP and full browser E2E.
PR run `40510595335` also passes. These Linux checks supersede the Windows
golden/prerequisite failures in the local audit below; its hardware limits remain.

Signed tag workflow `40512972423` passes. Release
[`v0.1.0-pilot.1-rc.39`](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.39),
id `425518935`, is published, non-draft/non-prerelease. Package
`com.mylifegraph.app`, versionCode `10000138`, APK **153618949 bytes**, SHA-256
`730495600e039360ce92b205b94401c73fd4c41f28755a47198a4bf1efb000dd`.
Uploaded asset identities/digests and downloaded APK bytes were checked.
Independent apksigner verification passes with unchanged certificate SHA-256
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`;
aapt confirms package/version identity.

VPS promotion and its initial complete project check pass. Public health and
readiness subsequently still report RC39/Main SHA, migration count **83**, head
`20261006135421_coach_operator_sol61_standard.sql`, inventory digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
API, Coach executor/socket and Caddy are active. Vercel production deployment
`dpl_6ZatqDSHJ6kHyyZ16h1eD6kvqs8F` is READY; both existing app origins serve
the RC39 Main identity in main.dart.js and retain CSP. No schema, model,
dependency, signing identity or native production source changes.

Post-publication local finalization verifies GitHub publication/tag/assets before
cleanup. Laptop and development VM each remove **153993804 bytes** of registered
RC38 outputs; oldest/newest published copies remain. The publishing VPS registers
RC39 and removes **0 bytes**. Originals, active/rollback releases and unrelated
retention edits are untouched. Vercel's bounded cleanup removes two obsolete
deployments while protecting live/rollback/current preview outputs.

Initial host-capacity caveat: after finalization, free disk was **16046370816 bytes**,
below the unchanged **16106127360-byte (15 GiB)** build reserve by **59756544
bytes**. The repeated project check stopped in its host preflight (`env`); that
preflight explicitly rejects this capacity. Public health/readiness remained good,
but that complete host check was **not green**. No check was weakened and no
protected files were deleted to mask the shortfall. This initial capacity
limitation is resolved by the explicitly authorized cleanup below.
No physical Samsung/NFC acceptance or authenticated live Coach conversation is claimed.

Subsequent authorized VPS cleanup on 2026-10-27 previews and revalidates exactly
the four signed download files in each of
`/home/mylifegraph-matthias/mylifegraph-rc22-signed.cRL7dN/signed` and
`/home/mylifegraph-matthias/mylifegraph-rc23-signed.BeY8Ui/signed`. Existing
publication-proof code verifies tag/source identity, uploaded digests and streamed
downloaded SHA-256 for every file before individual deletion. Local inode/size/
mtime and publication identities are freshly checked against the preview.
The oldest local published output RC11 is additionally registered and verified
beside newest RC39 in the managed store. Removed **305297642 bytes**, copied
**150087378 bytes**, net file reduction **155210264 bytes**. RC11/RC39 originals,
RC37/RC38 downloads, repositories, runtime/rollback releases, signing, backups
and user data remain untouched. Exact preview/result records are retained on the
VPS and locally under `.tools/vps-capacity-*-20261027.json`.

After cleanup, free disk is **16201306112 bytes**, above the unchanged 15-GiB
reserve. The complete installed `mylifegraph-project check` returns
`state: passed, public_api_and_coach_ready: true`; API, Coach/socket and Caddy
remain active with unchanged process identities. Public health/readiness retain
RC39 and the same migration inventory. No service restart, new deployment,
application behavior change, or lowered safety threshold was needed.

### Local Blocking status colors and experience-based audit — 2026-10-27 (unpublished)

Task base `309d66be7ffecb9f0b32b46c41b67f0022b1680c`. The approved change
uses existing semantic success for native budget Tracking and danger for native
Active blocking, with Active taking precedence over a simultaneous remaining
budget. Rim/icon/pill agree; layout, labels, enforcement, permissions, native
production source and stored/channel formats are unchanged.

The initial approved-color UX suite passes **26 tests**. A complete local
Flutter run, launched before the new channel regression file was added, passes
**2014 tests** and fails **six unchanged component-reference goldens** on Windows.
Those failures are in `visual_system_v2_test.dart`, which imports unchanged core
widgets/themes rather than Blocking. Expected images were not rewritten. The new
production MethodChannel/render suite subsequently passes **14 tests**, including
four themes, enlarged text, budget threshold, mixed OR precedence, denied access,
paused plans, transient failure recovery and obsolete delayed replies. The final
focused rerun also passes all **14**, including rim/icon/pill color agreement.
The fresh base-bound affected run completes its Flutter branch with **2028 passed
and the same six golden failures**, plus clean analysis. Its source branch fails
on missing Windows `setsid`; its backend branch cannot find `python3`. Therefore
the Full chain stops before DB/web/E2E and is explicitly **not green**.

App-module JVM verification passes **137 tests**, including a seeded independent
foreground-interval oracle over 300 chronological traces and a circular-week
oracle over 500 schedules. App Debug Lint passes. Studio Java25 initially fails
the pinned Gradle setup; a checksum-verified temporary official Java21 runs these
checks and the current guest/mock debug APK build. No project dependency upgrade.
The completed standalone Flutter analyzer reports no issues; documentation
consistency (19 tests), visual guard and whitespace checks pass. A pixel comparison
of actual before/after Glass captures finds no changed pixels outside the three
recolored status cards, and no changed name/rule/time/count pixels inside those
cards. The inspected Light and 200% text renders retain existing layout behavior.
Broad affected verification is separately recorded above, not inferred from
these focused results.

Actual native status was inspected on the isolated, headless, read-only QA Pixel
API37.1 emulator with no snapshot load/save. With actual Usage Access and bound
Accessibility, Games returns Tracking with measured foreground usage. Master-off
preserves historical usage but returns neither Active nor Tracking; denied usage
returns unavailable/no Tracking. Restoring access returns Tracking; an exhausted
one-minute QA allowance returns Active. The native matrix is independently
asserted in `.tools/blocking-status-20261026/verify-native-matrix.mjs`.
The real Android budget notification remains present through shade expansion and
collapse, then clears on Home. The emulator was stopped after the tests.

No incorrect Scheduled state under verified native tracking was reproduced.
Master-off with retained historical usage is a reproduced explanation for that
appearance, not proof of the user's Samsung state. No newly confirmed product
bug is claimed. Initial missing service binding in the instrumentation harness
and an invalid enlarged-text height assertion are test setup/expectation issues,
not product bugs. No physical Samsung/NFC or authenticated Blocking acceptance is
claimed; guest Setup/navigation was local and the normal synced-account gate held.
Real before/after widget captures and inspected Light/large-text variants are in
`.tools/blocking-status-20261026/implemented.html`; no generated mockup is used
as implementation evidence. See the [audit](audits/2026-10-27-testing-from-experience.md)
and [experience catalog](testing/experience-catalog.md) for scope and timing.
The requested experience window lasted 34m57s (00:22:12–00:57:09 Europe/Berlin),
excluding initial implementation/preflight and final bookkeeping.
Everything remains local; no commit, push, PR, release or deployment was requested
for this follow-up. Pre-existing retention edits and media remain untouched.

### Published RC38 Blocking editor gestures and opening — 2026-10-25

PR [64](https://github.com/MyLifeGraph/MyLifeGraph/pull/64) merged to
`d129cb1d63955218fb221a502ae93cd5ae2a724b`, with the same tree as tested
candidate `1d84043be04f4dcdc3cc8c9d30f127414975711e`. Full Linux run
`40137069269` passes all seven jobs, including **2020 Flutter tests**, clean
analysis, Android JVM/Lint, backend, fresh migration/pgTAP and full browser E2E.
PR run `40137069641` also passes. The final local rerun passes **88 focused
Flutter tests**; docs (19 tests), visual-contract and whitespace checks pass.
These completed Linux checks supersede the local analyzer/prerequisite gaps
recorded in the historical unpublished entries below.

Signed tag run `40138086850` passes. Release `v0.1.0-pilot.1-rc.38`, id
`423016093`, is non-draft/non-prerelease. VersionCode `10000136`, package
`com.mylifegraph.app`, APK 153618949 bytes, SHA-256
`8ef5ffa6092a3b586047add0a19860a1af0b51ba81451757483ef388d4cb7d13`.
Local apksigner independently verifies v2 and the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
All four uploaded asset sizes/digests are matched before publication; laptop
and VM finalizers independently verify downloaded bytes and resolved tag identity.

VPS promotion/check passes with API and Coach ready on the exact RC38 SHA.
Cloud readiness retains 83 migrations and digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
Vercel deployment `dpl_Hohwd3ucxAn2oyhRpEFbusAhjEpF` is READY; both existing
public app origins expose the exact Main source and CSP. Bounded Vercel retention
removes five obsolete app deployments, preserving live/two rollback sources;
the separate website has no removal candidates. Laptop and VM finalizers each
remove 154059340 bytes of registered RC37 copies, keeping oldest/newest RC38.
Original downloads and active/rollback server versions remain protected. These
removed-byte counts are not a net free-space measurement. The VM verified source
remains `.tools/rc38-published.Fc2QrDUQ` in its existing checkout.

Pre-existing retention source/docs edits and local media remain unpublished.
No physical Android/OEM/NFC acceptance or authenticated end-user Coach turn is
inferred from CI or readiness. The signed release contains no native, schema,
provider, dependency or signing-identity changes. Documentation-only follow-ups
do not change its APK or deployed source identity.

### Local editor section swipes and Customize pull-dismiss — 2026-10-24 (unpublished)

The pending local Blocking fix now also covers Rules/Apps/Websites and Customize
Content/Style/Delay swipes. Both use the unchanged root pager rather than a second
gesture implementation; existing focus, directional, nested-scroll and reduced
motion behavior remain its authority. Kept-alive sections retain independent
scroll positions and drafts. A shared editor-only pull guard also covers Customize;
moving into a list and reversing in the same gesture cannot dismiss it.

**87 focused tests pass** across Blocking page/picker/stress/sections/polish,
target identity/order and root pager. One additional focused text-editing regression
passes. After the final reversal guard, all **20 editor-section/picker tests** pass
again. Coverage includes bidirectional swipes, tab selection, far-section return,
top-only dismissal, four themes/large text/keyboard, pending Save and original
enforcement/revision guards. Before implementation both editor swipe tests failed
because only tab taps changed sections. No core pager/native/schema change.
The existing Windows full/analyzer limitation below remains; these are local
Flutter-widget results, not installed-device or release evidence.

### Local Blocking editor opening and pull-dismiss — 2026-10-24 (unpublished)

Base `263fe702cef6970a012f81512bd52a2d49c4d1fc`. A delayed catalog reproduced
the opening stall: no editor after 300ms before the fix. The same fixture now
opens while enumeration is pending and retains edits on completion. Apps loads
asynchronously after consent; failure/retry, close with a late failure and the
original save-revision rejection remain covered. No Android native change.
The original automatic dismissal report was not reproduced in the first fixture;
the requested top-only gesture policy is now explicitly tested. A gesture that
starts mid-list cannot dismiss even after reaching the top, while a fresh top-edge
pull can dismiss without saving. The sheet retains 92% height rather than resizing
with content drags. Save still blocks Back/scrim/drag and freezes input.

**71 focused Flutter tests pass** across Blocking page, picker layout, stress,
editor sections/polish, target ordering and actual-icon identity. One additional
opt-in capture test passes; inspected real Flutter-widget renders with synthetic
data are under `.tools/ui-catalog/blocking-editor-smooth-20261024`. Docs, visual
contract and whitespace checks pass. The base-bound affected selector chooses
Full due to the dirty checkout's other retained paths, then encounters missing
Windows `setsid`; its remaining parallel run was stopped. No full/Linux/DB/E2E,
physical Android, commit, publication or deployment is claimed for these changes.
The local Flutter analyzer produced no completed result and was stopped; static
analysis is not claimed green for this local follow-up.

### Published RC37 UI refinements and Coach scrolling — 2026-10-23

PR [62](https://github.com/MyLifeGraph/MyLifeGraph/pull/62) merged to
`7701dbdad093fd115582806fcc0f719ebdfcca04`, with the same tree as candidate
`d2f5c0a8c5645a981bdf9bb353d875430d77ac5e`. Full Linux run `40021031752`
passes all seven jobs, including **2008 Flutter tests**, clean analysis,
Android JVM/Lint, backend, fresh migrations/pgTAP and full browser E2E.
The first candidate exposed two stale Settings-copy assertions and a comment
matched by the copy guard; these were corrected without changing product behavior.
The twelve focused account/copy tests also pass locally.

Signed tag run `40023022424` passes. Release `v0.1.0-pilot.1-rc.37`, id
`422309456`, is published non-draft/non-prerelease. VersionCode `10000134`,
package `com.mylifegraph.app`, APK 153684485 bytes, SHA-256
`ebe550e57c42f89500bd0854dbf9ab012f900cbd918f595a1bbfd9896425f0d4`.
Local apksigner independently verifies v2 and the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
All four uploaded asset sizes/digests are matched before publication; downloaded
bytes and tag identity are independently reverified by the retention finalizers.

VPS promotion/check passes with API and Coach ready on the exact RC37 SHA.
Readiness retains 83 migrations and digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
Vercel deployment `dpl_Eaut2QvY3hd2QFqFVWbVqwDfmMzk` is READY; both existing
public app origins expose the exact Main source and CSP. Bounded retention
removes three obsolete app deployments, preserving live/two rollback sources.
Laptop and VM finalizers each remove 153780584 bytes of registered RC36 copies,
retaining oldest/newest RC37 and protecting originals/runtime versions. The VM
verified source remains `.tools/rc37-published.QiVJyDVp` in its existing checkout.
Pre-existing retention source edits/media remain uncommitted and unpublished.
No hardware NFC/OEM or authenticated end-user Coach turn is inferred from CI or
service readiness. This entry records the published application release;
documentation-only follow-ups do not change its APK or deployed source identity.

### Local Coach scroll and Blocking tab icons — 2026-10-23 (unpublished)

Base `e6cdb4369fe13640fe2679a6522646306afbb3e0`. Before the fix, delayed
completion moved a reader from offset 1634 to 5297 despite scrolling up; resizing
the viewport during the latest-arrow animation left 150px below the viewport.
Both are reproduced in `coach_page_test.dart` and pass after the local fix.
**100 focused Flutter tests pass** across Coach page/controller/app-lifecycle/domain
and Blocking editor sections/polish/picker/target-list/target-icons. Six scroll
regressions include long/short replies, reading-position preservation, reply or
viewport changes during the arrow animation, and gesture interruption. Existing
explicit refresh, notices, drafts, four themes, narrow/enlarged-text/keyboard
layouts and target identity/order checks remain covered.
One opt-in catalog test passes; fresh real Flutter-widget renders with synthetic
data are in `.tools/ui-catalog/blocking-tab-icons-20261023` (not device captures).
Docs, visual-contract and whitespace checks pass. The base-bound affected gate
selects Full but its source prerequisite fails on missing Windows `setsid`;
the remaining parallel run was stopped. No full/Linux/DB/E2E or installed-phone
verification, new APK, commit, push or deployment is claimed.
The Flutter analyzer did not finish; a focused direct-Dart retry crashed in the
Analysis Server's performance-witness shutdown (Windows filesystem error 1920
under the local Dart perf directory). Static analysis is therefore not claimed
green for this follow-up; the compiled widget/domain tests above did complete.

### Local compact UI refinement — 2026-10-23 (unpublished)

The five approved follow-up designs are now locally implemented: Task planning
switch, visible Habit cadence choices, Calendar status/date presentation, Coach
phone consent categories and the grouped speech-model catalog. **136 tests** pass
across `compact_editor_presentation_test`, `planner_page_test`,
`planner_habit_optional_duration_test`, `calendar_integration_page_test`,
`calendar_integration_test`, `calendar_preparation_route_test`,
`coach_phone_data_sheet_test` and `speech_settings_test`. Tests cover all four
themes at narrow/enlarged text, no default Habit cadence, optional minutes,
draft retention, Setup-owned definitions, preview/retry authority, exclusive dates
over DST/leap-day/year boundaries, consent and speech source/download rules.
Five opt-in catalog scenarios pass and produce fresh production-widget captures
under `.tools/ui-catalog/more-ui-after-20261023`; before/after gallery:
`.tools/ui-review-more-20261023/implemented.html`. They are isolated synthetic
Flutter renders, not generated concepts or physical-device evidence.
Flutter analyze reports no issues; docs/visual/whitespace checks pass. The affected
selector again selects the full pipeline and stops at missing Windows `setsid`,
so no full/Linux/DB/E2E gate is claimed. No commit, push or deployment occurred.

Follow-up metric-icon correction: **84 Insights tests**, including four opt-in
catalog scenarios, pass after adding decorative metric icons. Narrow 320px/200%
coverage checks Energy, Mood and both sleep icons across all four themes;
all original text and values remain. Flutter analyze, docs/visual and diff
whitespace checks pass. Fresh isolated captures are in
`.tools/ui-catalog/overview-icons-20261023`; the original five generated UI
suggestions remain beside their separately labelled implementation captures.
The full Windows/Linux gate limitation below still applies.

Task base `e6cdb4369fe13640fe2679a6522646306afbb3e0`; local presentation-only
changes cover Settings grouping, Setup editing introduction, Exam Study settings,
Overview evidence disclosure and Compare layout. Required/Optional Setup cards,
data rules, coefficients, persistence and confirmation gates are preserved.
The six focused Flutter files (`settings_page_test`, `setup_controller_test`,
`preparation_budget_control_test`, `deadline_plans_page_test`,
`insights_page_load_state_test`, `widget_test`) pass **226 tests**. Coverage includes
large text, narrow layouts, all themes, route/account gates, draft values retained
when groups collapse, capacity/preview flows, evidence and Compare states.
Flutter analyze reports no issues. Docs consistency, visual contract and
`git diff --check` pass. Seven opt-in screenshot scenarios also passed.

The affected selector was invoked with the captured base above. Existing unrelated
untracked artifacts/retention edits selected the full pipeline; on this Windows
host its local-stack prerequisite stops because `setsid` is unavailable. This is
not a completed full/Linux/DB/E2E gate. Unrelated work was retained unchanged.

Fresh local-browser Settings, Setup and Compare captures and real Flutter-renderer
Overview/Exam captures are collected in `.tools/ui-review-20261023/implemented.html`.
They use guest/demo or isolated synthetic data, not a user's account. Browser
inspection confirms Setup navigation and Compare disclosure; the Exam and sparse
Overview captures use the production widgets through their test harnesses.
No physical Android test, remote mutation, commit, publication or deployment is
claimed by this local review. Existing published evidence below is separate.

### Published RC36 Blocking editors — 2026-10-20

PR [60](https://github.com/MyLifeGraph/MyLifeGraph/pull/60) merged normally after
candidate full run `39469824147` and PR run `39469824595` passed. Release Main
`d0c36c04026fb85be37ef67daebacd3c9a9ff44c` has the same tree as candidate
`8ac7d3ef87d206da432cc355900ddf543bf539b2`. Exact-Main full run `39471977220`
passes all seven jobs: **1986 Flutter tests**, Android JVM/Lint, **2031 backend
passes / 2 skips**, docs/visual, debug web, fresh migrations/pgTAP and **eight
browser journeys**. Database evidence includes **715 assertions / 36 files**,
isolated compatibility harnesses and restore/deletion replay. Focused local
release probes pass 30 tests and a subsequent 32-test icon-vocabulary follow-up.

Tagged signing run `39472014307` passes. Immutable annotated tag
`v0.1.0-pilot.1-rc.36` names the release Main above; the configured actor's tag
creation restriction bypass was reported, with no protection/rule changes.
[RC36](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.36)
is normal/non-draft/non-prerelease, release id `418724519`, published
`2026-10-20T18:23:57Z`. Package `com.mylifegraph.app`, versionCode `10000132`,
APK **153405729 bytes**, asset id `660115576`, SHA-256
`b736a967b2f640b8427eb383c7bd868f310ab8f1a80fc2b3b4624f4593cdb74e`.
Independent local `apksigner` verifies v2 signing and the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`;
`aapt` independently confirms package/version identity. Existing Android Studio
JBR supplies Java for this check. Four-file metadata/checksum validation passes;
source CycloneDX SHA-256 is
`ee4ef16df8183d2a6f274bddb75421c98754c08a0d1f877b8cfbed3462d06637`.

The installed VPS helper prepares/promotes the exact tagged source without
reserve failure and reports Coach ready. Public health/readiness and both
production web origins independently pass with this exact source. Database
identity remains **83 migrations**, head
`20261006135421_coach_operator_sol61_standard.sql`, digest
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
One additional immediate helper check failed at `health_check.py`; two subsequent
checks passed with `public_api_and_coach_ready: true`. No authenticated end-user
Coach turn or physical Android/NFC/OEM test is inferred from readiness.
Vercel app deployment `dpl_G55pTGnPoA2NmQrmcSHmDii2SGwq` is READY for release
Main. Both public app origins return HTTP 200/CSP and embed the exact Main SHA.
Website source/configuration, login connections, provider model/reasoning and
database schema are unchanged. The owner explicitly accepted automated tests
without an attached phone.

Bounded Vercel auto retention removed exactly two obsolete app deployments
(`dpl_BSvRQ5imofGBDVBcPariwGyCUQia`, `dpl_57oBby1SLnrSkfTHcN8aVJX6QpfD`),
preserving live/two trustworthy prior sources and all website deployments.
Laptop and VM finalizers independently verify the non-draft publication, tag,
all uploaded asset identities/digests and downloaded SHA-256 bytes. Their fresh
dry-run/apply removes only the registered RC35 bundle, **153681211 bytes on each
machine**. Laptop retains oldest RC6/newest RC36; VM oldest RC21/newest RC36.
Original download/source copies, unknown files and server active/rollback
versions are not deleted. VM verified source copy remains at
`/home/codex/code/MyLifeGraph/.tools/rc36-published.F3Dm6THQ`.
The pre-existing unrelated retention source/docs edits were not published or
used for cleanup; the laptop runs an isolated copy of the committed tool.

### Local Blocking editor sections — 2026-10-20

Implementation verified against base `590ec88d02b7359bbe76b7bf801ae7ac293c7da6`:
Plan editor Rules/Apps/Websites and Customize Content/Style/Delay reuse the
existing draft/save/native seams. These local checks introduced no database or
native policy change. Prior unrelated retention edits and output
folders remain untouched.

The complete local Blocking suite passes **253 tests** after the icon follow-up. New checks cover stable
selected-first/original-restoration order and pixel-anchored single/bulk changes
at 25/250 targets; all four themes at 320px/200% text with keyboard; retained
drafts, all delay values, icon/appearance choices, unknown appearance keys and
unchanged combined plan rules. Existing failure/retry, consent revocation,
pending-write, Discipline/NFC lifecycle and navigation checks also pass. The
name retains input focus when the keyboard opens. Scoped Flutter analysis of
the feature and Blocking tests reports no issues. Documentation checks pass.

Six icon follow-up checks additionally verify original native PNG byte identity
through app selection/reorder, identical website selection/restoration behavior,
six pinned local brand paths at the unchanged 24px size on all four themes, and
neutral fallback for unknown/lookalike hosts. Android's catalog continues using
PackageManager's installed drawable, never a website-logo substitute. Missing
or undecodable app image data has a safe fallback. No runtime favicon/network
request is introduced. Website icon before/after is also available locally in
`.tools/blocking-editor-sections-20261020/icons.html`; its app sample catalog
explicitly lacks Android icon bytes and is not a native launcher-icon screenshot.
The final Flutter feature/Blocking-test analysis passes with no issues. A
redundant direct-Dart diagnostic attempt encountered the known Windows
performance-witness shutdown filesystem error 1920, not a source diagnostic;
it does not replace the successful Flutter analysis evidence.

The release preflight reproduced a visual-contract failure from two Material
Icons in Customize. Both now use matching regular-weight Phosphor aliases in
AppIcons (palette/expand), without changing labels, geometry or behavior.

Opt-in `blocking_editor_route_catalog_test.dart` renders the real local Flutter
route with synthetic device state on the Windows target. Its ten new 390x844
captures and eight original pre-change captures are compared in the ignored
`.tools/blocking-editor-sections-20261020/index.html`. The gallery checker
verifies dimensions, all referenced files and unchanged original SHA-256 values;
selected images are visually inspected. These are not physical Android shots,
and the labelled desktop preview is not proof of native preview composition or
real NFC/background behavior. No physical device was used for this task.

The exact-base affected selector selects Full, including pre-existing unrelated
retention/output paths. It was attempted through installed Git Bash and stops
at the existing Windows `setsid` prerequisite in the source harness. This is
not a passing full/Linux/release gate. Logs and screenshot fixtures are retained
under the local task folder. Those local checks did not publish a GitHub release,
APK or deployment. Subsequent delivery needs exact-commit CI/signing/live proof.
The owner subsequently authorized release delivery and explicitly requested
focused automated checking without a connected phone; physical-device/NFC/OEM
acceptance therefore remains an acknowledged, unclaimed release limitation.

### Published RC35 reliability and Streak grace — 2026-10-17

PR [58](https://github.com/MyLifeGraph/MyLifeGraph/pull/58) merged normally after
complete candidate `39069657205` and PR `39069648608` passed. Candidate
`9d0ae80f1ebb87c7fab3ace360b3b080afd44420` and release Main
`1f853c356932c02aedfcc38f111dcd861fef142b` have identical trees. Exact-Main full
run `39070730900` passes all seven jobs: **1973 Flutter tests**, Android JVM/Lint,
**2031 backend passes / 2 skips**, web, docs/visual, fresh migrations/pgTAP and
**8 browser journeys**. Database proof includes **715 assertions / 36 files**,
isolated compatibility harnesses and PG17 full restore/deletion replay. The six
Windows-only golden differences recorded below do not reproduce on this Linux
run; no golden reference was overwritten. Native focused evidence remains the
**134 App-module JVM passes** recorded in the second audit.

Tagged signing run `39070728172` and automatic Main APK run `39070704686` pass.
[RC35](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.35)
is normal/latest/non-draft/non-prerelease, id `416079035`, published
`2026-10-17T21:39:09Z`. The annotated immutable tag names the Main source above.
Configured actor tag creation reports its creation restriction bypass; no rule
or Main protection was changed. Package `com.mylifegraph.app`, versionCode
`10000130`, APK **153306356 bytes**, SHA-256
`f26e698481e2b68188770c21663fbf7e00f73800c2fb8112e831de0c3a9f1b80`.
Independent local `apksigner` verifies the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
All four asset identities, sizes, GitHub digests and newly downloaded bytes
verify. APK asset id is `651669988`; source SBOM SHA-256 is
`a5e4f8360157debf490ba43c3c54019cccf44fcca376abbfa136e70aa13e8fb7`.

VPS RC35 was prepared from the exact tagged archive, then promoted through the
installed rollback-capable helper. Public health reports RC35/Main above and
readiness reports **83 migrations**, head
`20261006135421_coach_operator_sol61_standard.sql`, identity
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
No schema migration was required. Promotion reports `coach_ready:true`.
An immediate additional operator check stopped at `health_check.py`; independent
public probes still passed and a subsequent complete operator check passed
(`public_api_and_coach_ready:true`). No service restart, security weakening or
unproven product fix was used to hide the transient failure. This capability
evidence is not an authenticated real Coach-turn proof.

At publication, Vercel production `dpl_3qtdWS4tACvoqWQ9T2hCLMQAxqT7` is READY
at the same Main source. Both existing app aliases pass HTTP 200/CSP and serve
its `main-<SHA>` identity. Bounded retention removes two obsolete app deployments,
keeping live plus two prior production sources; marketing-site outputs remain.

Before preparation, nine explicitly authorized obsolete VPS APK downloads were
matched to published asset identities/sizes/digests and freshly downloaded hashes,
then rehashed/stat-checked and individually removed: **1355719140 bytes** freed.
Oldest RC11 and newest RC22/23 downloads remain. Free space afterward was
**17475375104 bytes**. Active/rollback server versions, repositories, secrets,
signing and backups were untouched; deleted downloads remain recoverable from
GitHub. Laptop and VM publication finalizers also complete downloaded-byte proof,
each removing four managed RC34 files (**153681207 bytes** per host), keeping
RC6/RC35 and RC21/RC35 respectively. This is managed-copy removal, not a net
free-space claim after copying RC35. VM originals remain under
`/home/codex/code/MyLifeGraph/.tools/rc35-published.AcZn9jj3`.

The fixes and deterministic reproductions are described in the two audits and
Streak entry below. No new physical Samsung, hardware NFC, other-blocker
coexistence or authenticated production Coach-turn test is claimed. Read-only
ADB inventory found RC31 installed; no personal-account data or device settings
were changed. Evidence/logs are under `.tools/release-20261017/`. Unrelated local
retention edits and output/failure captures remain outside the release commits.

### Authorized reliability release candidate — 2026-10-17

PR 58 contains the two local reliability audits and the Streak grace correction.
Candidate `c1147b6d1d4ac8c8dff6e095b757e6b73fb778e6` passes Linux Flutter/Android,
source/docs/visual, web, **2031 backend tests / 2 skips**, and **8 full browser
journeys**. The dedicated database job twice stopped before tests on ECR's
`toomanyrequests: Rate exceeded`. CI now falls back to the already allowlisted
official GHCR namespace at the exact same PG15/PG17 tags, retagging only after a
successful pull. Both mirror manifests were inspected successfully. Database
verification, isolation, CLI versions and SQL are unchanged; the final candidate
requires a fresh complete run. No publication is implied by this entry.

### Local internal-gap streak grace — 2026-10-17

Task base `182ac9446ef41d1c712688ea54a65f941509c5a8`, with all preceding local
audit/retention changes preserved. The authenticated Today calculation now
protects the longest contiguous completed segment across unexpired internal
gaps. It does not count missing dates or add separated segments. Timely backfill
joins them; the first expired gap excludes older segments. Receipt queries,
validation, IANA deadlines, Capture writes, wire shapes and Habit streaks are
unchanged. Guest-demo parity was not part of this narrow backend correction.

Eight new controlled cases failed before the accumulator fix. Final focused
verification: **194 backend tests pass**, covering Streak/Today service/API,
Daily State validation and Capture sleep compatibility. Regression cases include
missing/partial/malformed gaps, 5→5→7 preservation/backfill, multiple pending
dates, newer longer runs, 125-day pagination, late server receipts, and one
microsecond before/exactly at/after deadlines in UTC, Berlin spring/fall DST
and New York. Scoped Ruff and `git diff --check` pass.

Only the calculation, its tests and owning documentation changed in this slice;
no UI, database, remote account, release or deployment was changed. Evidence is
under `.tools/streak-grace-20261017/`. The task-base affected dry-run selects the
full mixed gate because of the pre-existing dirty checkout; this is not a claim
that the Windows-blocked full gate or the earlier six golden failures are green.

### Second local reliability audit — 2026-10-17

Local, uncommitted follow-up on the same task base
`182ac9446ef41d1c712688ea54a65f941509c5a8`, preserving the earlier audit below
and unrelated retention/output work. Three independent reviewers examined shell
navigation/lifetime, Blocking admission/lifecycle, and Capture/Insights races.
No release, remote mutation, migration or personal-account write was performed.

New controlled reproductions and minimal fixes:

- A delayed Unlock/NFC visibility reply could start an action after leaving and
  returning to Discipline, or after opening Permissions. Five red widget cases
  established the stale-admission defect. A separate screen-visit identity and
  originating-route check now reject those starts. Normal refresh and enrollment
  from the current Unlock method route remain allowed; native background countdown
  policy is unchanged.
- Capture fields, keyboard input and footer Back remained active during Save,
  allowing edits to be lost when the submitted snapshot became the clean draft.
  Four red cases preceded a shared input/focus/semantics and footer lock. Failure
  restores editing and retry submits the corrected draft; controllers/labels stay.
- After an initial read error, two Retry taps before a rendered frame started two
  reads. Their out-of-order completion could replace a newer selected date in both
  Morning and Evening. Both red cases preceded an independent single-flight load
  guard; delayed date-change and retry tests preserve the intended date/draft.

No new Insights or shell defect was reproduced. A controlled 14/30/90-day
out-of-order Insights response test keeps the current Compare/Top patterns window.
Navigation tests cover interrupted swipes, route-button taps during dragging,
subroute/Back during transition, and repeated root-tab lifetimes. Across **72
settled switches**, 73 test pages mounted, 72 disposed and one remained active;
1440 virtual 16-ms frame pumps were used. This is deterministic test-renderer
work, not device FPS, a network benchmark or proof of phone smoothness. No cache,
provider lifetime or animation timing was changed without a demonstrated defect.

The final complete Flutter suite reports **1967 passes and six failures** in
172 seconds of test execution. The six dark/light/space mobile/desktop component
goldens have exactly the same differing-pixel counts as the first audit's final
run (14682, 14640, 14727, 14719, 14718, 14684 respectively); no reference was
overwritten. Actual/reference dark mobile captures were reinspected. All 23 new
widget regressions pass, including the eight admission cases and six root-tab
stress cases. The separate 62-test Capture/save/date regression run also passed.
Documentation consistency (19 tests, 66 Markdown files, 96 routes) and the visual
contract check pass. Final Flutter analysis reports no issues (176.5 seconds),
and `git diff --check` is clean. The six golden failures remain open, not waived.

Four additional native sequence tests exercise 1000 app transitions, duplicate
events/late pauses, screen-off stops, 23/24/25-hour day bounds and 1000 stale
foreground-evidence sequences. All **134 App-module JVM tests** passed. These
traces verify reducers/decisions, not Samsung/OEM event delivery. Actual rendered
390-pixel Capture idle/saving screenshots were inspected: content/layout remains
stable, Save shows progress and no overflow was found. No new physical-device,
hardware NFC, other-blocker coexistence or production test is claimed.

Current-run logs and rendered captures are in
`.tools/reliability-round2-20261017/` and `.tools/ui-catalog/round2-after/`.
The task-base affected dry-run selects the full gate, including unrelated opening
dirty paths; it is selection evidence, not a full-gate pass. The Linux-only full
gate limitations recorded in the first audit below are not waived.

### Local reliability audit — 2026-10-17

Local, uncommitted follow-up to task base
`182ac9446ef41d1c712688ea54a65f941509c5a8`; no new release, push, migration or
production change. Three independent reviewers covered native recognition/usage,
NFC/Discipline/return navigation, and Flutter editing/partial-data races.
Confirmed reproductions and fixes:

- Morning/Evening Save acquired a fresh database identity instead of the reviewed
  draft identity, allowing a stale edit to overwrite a concurrent capture. Both
  adapter regressions failed before the fix. Owner/date/branch-bound in-memory
  baselines now preserve CAS, known absence and exact retries. HTTP 409 retains
  answers with review/reopen guidance, never an automatic rebase.
- Legacy Focus usage recovery remembered a blocked foreground app but skipped
  overlay enforcement. The same synthetic Android service scenario failed with
  `recovered=true, overlay=false` before and passed with `overlay=true` after.
  Four JVM regression cases cover recovered, unchanged and rejected transitions.
- Compare/Top patterns retained correlations while concealing an upstream
  personal-pattern refresh failure. Both red widget cases now pass. Advanced
  exposes Retry without clearing results/selection; Overview keeps its independent
  compact error card. An initial overly broad banner was caught by the existing
  Overview test and corrected before handoff.

Focused results: **102 Capture Flutter tests**, **82 Insights Flutter tests**,
**151 affected backend tests**, and **130 App-module JVM tests** passed. Debug APK
assembly succeeded. No backend implementation, schema, permissions, public wire
shape or correlation algorithm changed. The Daily Briefing owner remains accurate;
the stabilization owner records the client enforcement of its existing CAS rule.

The final complete Flutter suite reports **1944 passes and six failures**. All six
are the same pre-existing dark/light/space mobile/desktop reference-golden failures
seen in the before-change baseline (1929 passes, six failures); no golden was
regenerated or suppressed. The reference and actual images were inspected. Final
Android debug Lint passed after correcting escaped Windows SDK paths in ignored
`android/local.properties`; no Lint rule, baseline or dependency was changed.
Final Flutter analysis passed with no issues (217.2 seconds). Documentation
consistency passed (19 tests, 66 Markdown files, 96 routes), the visual-contract
check passed, and `git diff --check` is clean. These do not waive the six golden
failures or the platform-specific full-gate limitations below.

Android 36 emulator evidence uses synthetic plans and a separate QA app: three
Chrome denied-tab/neutral-page/reopen cycles, an allowed `example.org` page, and
three app Return/Back/reentry cycles passed without changing rules or Discipline.
Five budget-notification cycles passed on the rebuilt native candidate: opening
and closing the shade preserves the countdown; Home removes it; explicit delete
callback suppresses only the current visit; a later visit restores it. The delete
case invokes the Android callback, not a physical swipe gesture. After a real
emulator reboot and first unlock, the service rebound and blocked the QA app
without reopening MyLifeGraph. Actual overlay screenshots were inspected. The
two freshly installed QA packages were removed afterward and the emulator stopped.

The full task-base affected selector was attempted with both system Bash and
installed Git Bash. WSL lacks Node; Git Bash's full source harness lacks `setsid`.
The complete Windows backend collection also stops on missing `socket.AF_UNIX`;
the affected 151-test subset passes with a fresh isolated temporary directory.
No database reset, remote test login, personal-account mutation or security
workaround was used. Physical Samsung/OEM behavior, simultaneous AppBlock use,
hardware NFC scans and authenticated live Coach remain separate device/live gates.

Audit logs and actual emulator captures are local under
`.tools/reliability-audit-20261017/`. Pre-existing retention work and unrelated
untracked outputs were preserved. This local evidence does not supersede the
published RC34 deployment identity below.

### Published RC34 — 2026-10-14

Native fix PR [55](https://github.com/MyLifeGraph/MyLifeGraph/pull/55) and
test-only PR [56](https://github.com/MyLifeGraph/MyLifeGraph/pull/56) merged
normally after their complete candidate checks. Final candidate full run
`38608523860` and PR run `38608523012` succeed; candidate/Main trees match.
Immutable tag/APK source is `1f797dfcc4355be839b65e257285a7180bf840d7`.
Exact-Main run `38610711894` passes all seven jobs, including Flutter/Android,
**2011 backend passes / 2 skips**, fresh migrations/pgTAP and browser E2E.
Signing run `38610804472` and automatic Main APK run `38610709186` succeed.
Local evidence is **126 App-module JVM passes**, Lint/debug build, **92 focused
Flutter passes**, clean analysis and docs/visual gates. Repeated Android 36
emulator browser/App Return/Back/reentry journeys preserve rules and Discipline.
The optimized signed DEX also contains the new native browser action path.
No physical Samsung, other-browser or authenticated real-Coach proof is claimed.

[RC34](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.34)
is normal/latest/non-draft/non-prerelease, release id `413042119`, published
`2026-10-14T18:21:10Z`. Package `com.mylifegraph.app`, versionCode `10000128`;
APK **153306352 bytes**, SHA-256
`a4772cd861aa775a110ea42bb66118b1e69a7d1b3ba742a8a7baac7229f0d314`.
Independent `apksigner` verification confirms the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
The four uploaded asset identities, sizes and GitHub digests match local bytes.
RC33 remains a held, unpublished signing candidate; its erroneous E2E block-count
assumption was fixed without changing App/Planner behavior. Tag creation reports
the configured actor's creation restriction bypass; Main protection/admin
enforcement and all rules remain unchanged.

At publication, production `dpl_yL7AgFBimkMo9VLgBcBZGQfFWUMT` is READY at that source; both
existing app aliases return HTTP 200/CSP and serve its exact source identity.
Public VPS health/readiness pass. Backend remains unchanged RC27 source
`e7b5f9c55182fb28de98538efc92d45ec7f78119`, with **83 migrations**, head
`20261006135421_coach_operator_sol61_standard.sql`, identity
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
No service/schema differences require installation or migration. The additional
operator preflight remains failed: observed free space **16096256000 bytes** is
below its installed 15-GiB release reserve. No server promotion or reserve bypass
was attempted; this is an operational warning, not a claimed passing preflight.

Laptop publication finalization verifies downloaded public SHA-256 bytes, keeps
registered RC6/RC34 and removes only four managed RC32 copies (**153681211 bytes**).
Originals, signing, backups, repositories and unrelated changes remain protected;
removed copies are recoverable from GitHub, not a net disk-space-saving claim.
Vercel cleanup deletes six obsolete app deployments after fresh bound dry-run/
apply, preserving live plus two production fallback sources and recent output.
Marketing-site deployments remain untouched. VM finalization also verifies
publication/downloaded SHA-256, keeps registered RC21/RC34 and removes four
managed RC32 copies (**153681211 bytes**). Its public originals remain at
`/home/codex/code/MyLifeGraph/.tools/rc34-published.DothgDQo`. Both hosts preserve
unpublished/unknown outputs and all active/rollback server versions.

### Preparation E2E workload assertion — 2026-10-14

The exact-Main browser run observed a valid 30-minute Preparation proposal as
two 15-minute blocks and failed the helper's `toHaveLength(1)`. The helper now
checks nonempty unique block identities, positive bounded durations, the complete
30-minute workload, and unchanged identities/intervals/minutes after explicit
confirmation. It still starts one selected source, checks its provenance and
tracked credit, and preserves the parallel-start conflict/reflection journey.
No Planner, Focus, availability, session size, API, schema or user behavior changes.
Current availability may legitimately partition preferred session lengths.
The native RC33 tag remains held and unpublished; the final, fully checked
publication is RC34 above.

### Local browser/app return candidate — 2026-10-14 (not published)

Task base `dac8612237dda72e44e3a6d76d74ed9edbe12a1e`. Website blocking
attempts a bounded current-window `about:blank` navigation through known
address-bar IDs and advertised IME actions before the existing offline page.
No domain permission, plan pause, Focus/Strict mutation, remote destination,
keyboard injection or page-content inspection is introduced. Unsupported actions
retain the existing block/Home fallback; automatic tab replacement is not a
browser-universal guarantee. App Return requests Home before opening MyLifeGraph,
keeps failed navigation retryable and prevents queued origin events from
resurrecting the completed attempt. No force-stop permission is claimed.

Local Android App module JVM coverage is **126 passes**, including finite
timeouts, user/context changes, unsupported actions, 1000 repeated state-machine
sequences, return delay/Home failure/retry, queued origin events until confirmed
Home and 1000 app reentries. App Lint and
debug APK build pass on the existing Java 21/Android 36 setup. Focused Flutter
coverage is **92 passes** across Blocking pages, stress, Strict request, consent
and Focus Protection/lifecycle tests; docs and visual source gates pass.

The isolated Android 36 emulator uses synthetic device-local plans and no
MyLifeGraph account. Three Chrome deny → offline page → Return home → reopen
cycles confirm the same tab at non-editing `about:blank`; new denied visits still
block. Three synthetic app → native Return button → Back cycles remove the
overlay and return to Home, never into the denied app; reentry blocks again.
Saved Strict and plans remain unchanged. Actual emulator screenshots were
inspected; an unblocked domain remains usable in the same browser. Flutter
analysis reports no issues. This does not prove Samsung/OEM behavior or other
browser adapters.

The broader root Gradle run encounters Windows plugin DataStore filesystem
failures; App-module tests are not a substitute for the full Linux CI gate.
The captured-base affected selector cannot finish under local WSL because Node
is unavailable. Full exact-candidate GitHub verification remains required before
promotion; no release or deployment is claimed by this candidate entry.

### Published RC32 — 2026-10-14

PR [53](https://github.com/MyLifeGraph/MyLifeGraph/pull/53) merged normally after
candidate full run `38555641765` and PR run `38555642429` passed. Immutable
APK/tag source is `7a37858b733b50e5056718bf5cfb3fda799a0274`; candidate and
Main trees match. Exact-Main run `38557274915` passes all seven jobs, including
full Flutter/Android verification, **2011 backend passes / 2 skips**, fresh
migrations/pgTAP and **8 browser passes**. Immutable signing run `38557327672`
and automatic Main APK run `38557271739` succeed. Local focused coverage is
**139 tests**; release-retention fixtures report **36 passes**.

[RC32](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.32)
is normal/latest/non-draft/non-prerelease, release id `412654239`, published
`2026-10-14T11:45:56Z`. Android package `com.mylifegraph.app`, versionCode
`10000125`; APK size **153306356 bytes**, SHA-256
`ca091ef0b3b65df3f96b7573dc287fd8153d95b2b2dc9a9990818b85c83579a5`.
Independent `apksigner verify` confirms the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
All four uploaded asset identities, sizes and GitHub digests match local bytes.
Tag creation reported the configured actor's creation restriction bypass;
Main checks/admin enforcement and all rules remained unchanged.

App production `dpl_7UxPmPfMRj76Kthf6YWakA8GknxW` is READY at that source.
Both existing app aliases return HTTP 200 and CSP and serve the exact source
identity and new Compare explanation. Public VPS health/readiness and the
project operator check pass. API remains unchanged RC27 source
`e7b5f9c55182fb28de98538efc92d45ec7f78119`; no backend/schema differences
require reinstall or migration. Readiness observes **83 migrations**, head
`20261006135421_coach_operator_sol61_standard.sql`, identity
`4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
No physical-phone, private-account correlation or real Coach-turn proof is claimed.

Laptop publication finalization verifies public downloaded SHA-256 bytes,
keeps registered RC6/RC32 and removes only four managed RC31 copies
(**153681207 bytes**). Originals, signing and unrelated local edits remain.
Vercel cleanup deletes three obsolete app deployments after fresh dry-run/apply
checks, retaining live plus two production fallback sources and current preview.
Marketing-site deployments remain untouched. Removed local copies are recoverable
from GitHub; removed bytes are not a claim of net filesystem or Vercel-meter savings.

### Local per-pair Insights fallback — 2026-10-14 (not published)

Task base `d10daffccce702cf273e0585ba464a214afaaa06`. Check-in fallback is now
selected per comparison instead of disabled by any rated Focus point. Existing
computable Focus pairs keep their coefficients, samples, statuses and ranking
thresholds; added check-in results carry their own source/confidence and scatter
points. Disabled analysis explicitly returns no observations, even with stale
Focus data in a supplied report. No backend, schema or Planner changes.

The focused Flutter run passes **139 tests** across `checkin_correlations_test`,
`correlation_analyzer_test`, `overview_observations_test` and
`insights_page_load_state_test`. Coverage includes no Focus, sparse/mature Focus,
out-of-window sessions, missing/constant/invalid data, consent, original result
equivalence, and mixed-result source selection. Four-theme 320px/200% journeys
exercise Overview/Advanced/Top Patterns and the tappable Compare explanation.
Docs and visual source gates pass. This is synthetic local evidence, not a
diagnosis of the owner's private data or proof of an installed APK update.
Overview's 90-day history and Advanced's default 14-day window remain distinct;
changing the display period does not manufacture shared observations.

### Published RC31 — 2026-10-13

PR [51](https://github.com/MyLifeGraph/MyLifeGraph/pull/51) merged through
the normal checked path. Immutable APK/tag source is
`24de9feb8ad2c59c58e21df8fc629d50cb616566`; candidate and merge trees match.
Complete candidate run `38392701422` and exact-Main run `38394687759` pass
all seven jobs: source/docs/security boundaries, full FastAPI suite, Flutter
analysis/tests, Android JVM/lint, debug web build, fresh migrations/pgTAP and
full browser regression. The suite reports **1931 Flutter tests**, **2011
backend passes / 2 skips**, and **8 browser passes**. Local native evidence
below covers **117 tests**. The signed immutable-tag run `38394696957` passes.

The normal, latest, non-draft/non-prerelease GitHub Release is
[RC31](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.31),
release id `411640024`, Android build number `10000123`. All four uploaded
asset identities, states, sizes and GitHub SHA-256 digests match the downloaded
local files. APK SHA-256 is
`80af21e0fa3d53df3996fb658ca77ef6b0ae4bdd2c1b7f7ace863599030d82bc`.
Independent `apksigner verify` succeeds with the unchanged certificate
`9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
Signing material remains outside the bundle. GitHub reported the configured
actor's tag-creation restriction bypass on the annotated tag push only; no
rules were changed and no Main check/admin bypass was used.

Existing app Vercel production `dpl_GdWEgDXvLwYERB5rYkdRuwvXWb2y` is READY
at that source. Both existing app aliases return HTTP 200, a CSP and a web
bundle containing the expected source SHA and new Insights copy. The marketing
site was not redeployed. VPS `/v1/health`, `/v1/ready` and the authorized project
check pass; deployed backend source remains
`e7b5f9c55182fb28de98538efc92d45ec7f78119` (RC27). There are **no** service or
Supabase source differences from that deployment, so no unnecessary server
reinstall or migration was performed. Readiness is not a real Coach-turn proof.

Focus-only supplemental local regression uses 28 rated Focus dates, no check-ins
and null sleep/energy inputs: existing valid Focus pairs/rankings remain
available, with no fallback. Mature 14/28-day fixtures additionally prove exact
Focus coefficient, metric, summary and ranking equivalence. Check-in-only
associations use the documented additional path; no missing data is fabricated.
No physical Samsung/MobileSoft AppBlock/NFC acceptance is claimed. The five-minute
cross-blocker accounting difference remains unconfirmed.

Laptop publication finalization verifies downloaded GitHub bytes before its
dry-run/fresh-bound apply. It keeps registered RC6/RC31 and removes only the
four managed RC30 copies (**153664823 bytes**), recoverable from GitHub.
Original build folders, signing material and unrelated dirty working-tree files
remain untouched. Post-deployment `vercel:cleanup:auto` removes two obsolete
app deployments (`dpl_EETNmG7CXgV3XQzaZnAgcn5gea5c`,
`dpl_95KoYeWoEDrwB6jqUFBS9ozmySsN`) after a fresh content-bound inventory and
provider acknowledgments. The new live app output, two trustworthy rollback
sources, current targets/recent previews and all four marketing-site outputs
remain protected. This is not a claimed Vercel byte-meter reset.
VM finalization also completes: the independently downloaded RC31 bundle is
validated on `codex-devbox`, registered RC21/RC31 remain, and only the four
managed RC27 APK/SBOM/manifest/metadata copies are removed (**153550139 bytes**).
These are not the VPS's active RC27 server files; active/rollback installations
remain outside the managed artifact store and untouched. Removed copies on
both hosts remain recoverable from their verified public GitHub Releases.

### Check-in-only Insights correlation candidate — 2026-10-13

Base `1ade7b3d6156c67c6098cdf7190bf29c434dd5ba`. The authorized additive
Flutter fallback uses existing consent-gated Skillset points only when the
entire rated-Focus correlation list is empty. Any rated Focus point preserves
the original calculation/metrics/thresholds/rankings; backend learning,
fingerprints, Planner and sleep-window authority remain unchanged.
Overview and Advanced use per-pair shared-day/variation gates, amber early
associations and a 28-day/two-half consistency gate for semantic green.
No causal or statistical-significance claim is made.

Focused regression checks cover source precedence, absent/invalid values,
duplicate/future dates, sparse windows, constant signals, ordinal zero, disabled
analysis and inconsistent halves. Rendered UI journeys exercise Overview →
Advanced → Top Patterns → 90d → evidence explanation → Close in four themes
at 320px/200% text. Synthetic Liquid Glass captures were inspected, not presented
as physical-device or real-account evidence. An initial navigation fixture tapped
before scroll layout settled; waiting for layout fixes the test, with no product
navigation change or weakened assertion. Flutter analysis is clean; docs/visual
checks pass. This paragraph records the initial local candidate; subsequent
signed publication and production evidence are recorded in the RC31 entry above.

### Local foreign Blocking overlay correction — 2026-10-13

Task base `1ade7b3d6156c67c6098cdf7190bf29c434dd5ba`. On an isolated read-only
API37 emulator, the retained guest/mock RC30 debug build and a second synthetic
Accessibility service reproduce the reported kind of conflict with **real**
`TYPE_ACCESSIBILITY_OVERLAY` windows: three show/remove cycles replace the
remembered target with the foreign package and leave its budget notification
absent. A first exploratory run lacked a stable initial notification; the
accepted repeat explicitly establishes and checks that prerequisite.

The locally rebuilt correction classifies window ID/type metadata without
reading roots, sources, titles or contents. In the identical three-cycle test,
the target remains remembered and its real Android notification remains present
both during and after each overlay. Normal shade open/close retain the display;
actual Settings exit clears it, target return restores it, the explicit delete
callback suppresses it for that visit, and the next visit restores it. The
delete callback test is not a physical sideways-swipe acceptance assertion.

The owned native suite passes **117 tests / zero failures**, including seven
new metadata-cache/foreign-window regressions. Local mock debug APK assembly
and Android Lint pass. Docs and visual contract checks pass, as does whitespace
checking. The captured-base affected dry-run conservatively selects Full for
the combined dirty tree (including prior unrelated workflow/media changes);
no full-product/remote CI run is claimed for this local Android-only fix.

There is no package-specific AppBlock exception, new permission request, budget
arithmetic, wire/storage format, Focus/DND or backend/schema change. User-named
MobileSoft AppBlock, Instagram, the user's installed APK/version and Samsung
window/shade behavior were not tested physically: no handset was connected.
Unknown/unavailable OEM window metadata and the five-minute cross-app accounting
difference remain unconfirmed. This paragraph records the initial local-only
check; subsequent checked promotion is recorded in the RC31 entry above.
Ignored fixtures and before/after logs are in
`.tools/blocking-conflict-20261013`; the temporary emulator was closed.

### Authorized Vercel deployment cleanup — 2026-10-13

The owner authorized cleanup and recurring retention for both existing Vercel
projects in `my-life-graph-s-projects`. Fresh scoped inventories, project targets,
aliases/open PRs, READY rollback outputs and a content-bound dry-run preceded
individual deletion guards and provider acknowledgments. No project, domain,
environment variable, Auth connection, database or source deployment was changed.

- `my-life-graph`: **127 → 4**, **123** obsolete deployments removed. Live output
  `dpl_8GLPqVU8vp1GB3iczG9k5ExfS3Xb` retains Main source
  `1ade7b3d6156c67c6098cdf7190bf29c434dd5ba`. Rollback outputs
  `dpl_FruBvQaaUQLPa6x48gBednYbT2u6` and `dpl_95KoYeWoEDrwB6jqUFBS9ozmySsN`,
  plus current preview `dpl_EETNmG7CXgV3XQzaZnAgcn5gea5c`, remain protected.
- `mylifegraph-website`: **12 → 4**, **8** obsolete deployments removed. Live
  `dpl_J2fUCvWZNh72mEnLmZqBEwVzMRxD`, rollbacks
  `dpl_EfTxP4U7Dptm8qBooj7toX4ijVNT` / `dpl_AUYdoDZbDgr1WyzU31DXkLPQGj1g`,
  and additional recent output `dpl_29DxtdQwgtSG3VyaJ4xhGL2ERAoD` remain READY.
- **131 total** confirmed deletions. Fresh repeated inventory finds zero further
  deletion candidates. Both app aliases return HTTP200/CSP and the unchanged Main
  SHA; the marketing website returns HTTP200 with the expected product title.
- Dedicated native retention API applied and independently reread: Production
  **7 days**; Preview/Canceled/Errored **1 day**, both projects. Existing provider
  `deploymentsToKeep:10` was preserved, not reduced. Provider recent/alias rollback
  exceptions remain. The fixed minimum is a background safeguard, not the manual
  cleanup count. Vercel usage CLI returns `Costs not found (404)` for this Hobby
  account; no reclaimed-GB or immediate usage-percentage reduction is claimed.
- Local recurring operator command and AGENTS publication workflow now use the
  same bounded protections. **18** new safety tests pass. Actual new-command
  dry-run succeeds; repeating `vercel:cleanup:auto` reports **0** removals and
  verifies native policy. Windows native environment casing was corrected without
  forwarding application secrets. Existing combined Vercel tests have three
  Linux `/bin/bash` prerequisites unavailable on native Windows; installed WSL
  lacks Node. No assertion/dependency was weakened or replaced, and no full Linux
  CI result is claimed for these local workflow edits. Documentation checks pass.

Successful built deployments enter Vercel's documented recovery period; retained
source and GitHub releases are untouched. Dated provider output and deletion
receipts are in the ignored local `.tools/vercel-retention-20261013` audit folder.

### Published RC30 native foreground recovery — 2026-10-12

- PR [#49](https://github.com/MyLifeGraph/MyLifeGraph/pull/49) merged candidate
  `4fcefd793da852f19c7a78e63ce98d266ce62f9b` into Main
  `eeb27d97e323b08170f035d21ea5d31f0da2acf5`; both source trees are identical
  (`da8c20a9d4d3c6c749010e1493964029c0ba20ee`). Annotated
  `v0.1.0-pilot.1-rc.30` resolves to that Main source.
- Full manual Linux CI
  [38265097504](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38265097504)
  passed all seven jobs: Flutter **1,911**, backend **2,011 passed / 2 skipped**,
  browser **8**, fresh migrations/pgTAP, web build, native JVM/Lint and source
  gates. PR run **38265101320** also passed, including native verification.
- Signed workflow
  [38266872530](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38266872530)
  passed. Independent verification of downloaded bytes retained certificate
  `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
- [RC30](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.30)
  published **2026-10-12T15:09:13Z**, non-draft, **not prerelease**, latest.
  Version `0.1.0-pilot.1-rc.30`, versionCode **10000121**, APK **153,289,968 bytes**,
  SHA-256 `61a1df02439f1a574c84f181cc4f5b5998eab344ce9f49adac83ea51c85bedd4`.
  All four uploaded APK/SBOM/metadata/SHA256SUMS asset identities, sizes and
  GitHub SHA-256 digests match the independent local files.
- Existing production app deployment **dpl_EJsoNqsPPpzaVXaotwtVT8uBFZef** is
  READY at the same Main SHA. Both existing app aliases returned HTTP200, CSP
  and JavaScript containing the exact source SHA and existing calendar/Insights
  copy. Marketing hosting, accounts, redirects and automatic-deployment settings
  were unchanged.
- Existing VPS health/readiness remain `ok`/`ready`, RC27 API source
  `e7b5f9c55182fb28de98538efc92d45ec7f78119`, **83** migrations, head
  `20261006135421_coach_operator_sol61_standard.sql`. This Android-only fix
  requires no API reinstall or SQL mutation. A real authenticated Coach turn
  is not inferred from readiness or mocked CI.
- Local retention tests passed **36**. Laptop finalization verified the streamed
  public asset bytes, printed its dry-run, rechecked the exact plan and removed
  only four verified managed RC29 files (**153,664,827 bytes**). Original copies,
  signing material, unpublished/unknown files and active/rollback server releases
  remain protected. VM retention is incomplete: the current authenticated LAN VM
  SSH attempt timed out; no network settings or VM files were changed.

Task base `75f4ca9ede67d8f8b7eb4c1b94e8cfdfdfe900c9`. A guest/mock debug build
on an isolated read-only Pixel emulator (Android API37) reproduced a connected
Accessibility service with Usage Access, an already active synthetic app,
null remembered foreground and no budget notification after controlled rebind.
The recovery fixes that exact case: same fixture reports the synthetic package
and a real active Android notification. Shade open/close retains it, actual
app exit clears it, return/new visit restores it, and deliberate dismissal stays
dismissed for that visit. A full emulator reboot automatically bound the persisted
service; opening the probe produced one budget notification without manual service
reenabling. Denied Usage Access does not recover or publish a timer.

Owned app JVM suite: **110 tests / zero failures**, including six new recovery
tests and a finite500-iteration stale/source-policy check. Ten controlled emulator
rebinds passed. Local app Lint passes after fixing ignored Windows SDK-property
escaping and rerunning analysis. Initial root Gradle plug-in DataStore tests failed
with Windows filesystem IO; no third-party dependency/assertion was changed.
Checksum-verified temporary Java21 was used because local Studio Java25 could
not run this pinned Gradle setup. Docs/visual and whitespace checks pass.
Full Linux CI, signed release and live publication passed as recorded above. No wire, storage,
consent, website-node, DND/Focus or backend/schema change. Samsung/OEM/hardware
acceptance is not inferred from this generic emulator; force-stop/disabled access
and first-unlock startup limitations remain explicit.

### Published RC29 — 2026-10-12

- PR [#47](https://github.com/MyLifeGraph/MyLifeGraph/pull/47) merged candidate
  `8463a9a353a07416d5e6a8645959b567d21f2b61` into Main
  `d561fc9af8f74be99068e68e985d0fddccdce047`. Their source tree is identical
  (`50ab766370825764cc05dc31500c11fb0af17a91`). Annotated tag
  `v0.1.0-pilot.1-rc.29` resolves to that Main source.
- Full manual Linux CI
  [38239287179](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38239287179)
  passed all seven jobs: Flutter **1,911**, backend **2,011 passed / 2 skipped**,
  browser **8**, fresh migration/pgTAP, web build, native JVM/Lint and source
  gates. PR run **38239288482** also passed. The final local combined targeted
  suite passed **175 tests**, with no Flutter analyze issues.
- Signed tag workflow
  [38240792079](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38240792079)
  passed. Independent verification of the downloaded APK retained certificate
  `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
- [RC29](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.29)
  published **2026-10-12T11:19:11Z**, non-draft, **not prerelease**, latest.
  Version `0.1.0-pilot.1-rc.29`, versionCode **10000119**, APK **153,289,972 bytes**,
  SHA-256 `5c2c1fde8e070a7ef3316dd10cd9cf7f6e46ff48f2d6e857c01cb8ad5fe08bad`.
  All four uploaded APK/SBOM/metadata/SHA256SUMS asset identities, sizes and
  GitHub SHA-256 digests match local files; streamed published bytes were checked
  again by the mandatory local finalizer before bounded cleanup.
- Existing production Vercel deployment **dpl_DSMaEFwLWH1YMtYEGv4qaV1K6XDk**
  is READY for the same Main source. Both existing app aliases return HTTP 200,
  CSP and JavaScript with that exact SHA plus new calendar/evidence-dialog copy.
  The marketing website, Auth redirects and hosting setup were untouched.
- Existing VPS API health/readiness remain `ok`/`ready` on RC27 source
  `e7b5f9c55182fb28de98538efc92d45ec7f78119`, **83** migrations, head
  `20261006135421_coach_operator_sol61_standard.sql`. No backend/schema changes
  exist in RC29; no server reinstall or database mutation was necessary.
- Laptop finalization succeeded: only the four verified managed RC28 output
  files were pruned (**153,632,055 bytes**). Originals, signing material,
  unpublished/unknown files and server active/rollback versions remain protected.
  VM retention remains incomplete: the current authenticated SSH attempt to the
  known LAN VM timed out; no firewall/routes or VM files were changed.
- Physical-device acceptance remains pending; generated/actual widget captures
  do not prove NFC/OEM behavior. An authenticated live Coach turn remains the
  earlier CAPTCHA-gated gap, not inferred from health/capability or CI.

The local checkpoints below describe pre-publication evidence; RC29 above
supersedes their unpublished delivery status. Unrelated retention edits and
generated local media were excluded from the release candidate.

### Local Insights evidence explanations — 2026-10-12

General/early icons now open a theme-owned explanation dialog on tap while
retaining the long-press tooltip and existing inline geometry. The focused
copy identifies the displayed source, seven-day general-to-personal thresholds,
and existing 20-rating/28-day-span or 30 eligible sleep/Focus-day floors with
actual counts. A supported comparison is explicitly still required for green.
No new floor or maturity algorithm is introduced. The focused
observation/page suite passed **106 tests**, including four themes at 320px/200%,
dialog Close and unchanged heading/icon coordinates. Three opt-in catalog
scenarios passed, capturing actual dialogs, tooltips and Details with synthetic
fixtures. Flutter analyze, docs/visual guards and diff whitespace checks pass.
No calculation, backend, consent or data-write change; local only, not released.

### Local Capture calendar and date drafts — 2026-10-12

Uncommitted local task based on `5da4209599712cd6f4a124bc6ae9b38d4347dfce`.
The focused calendar, Morning, Evening, reversible-flow and voice-review suite
passed **69 tests**. Coverage includes direct selection without confirmation,
eight-day read/bounds, independent complete branches, failed/mismatched reads,
month/DST boundaries, cancelled late responses, all four themes at 320px/200%,
note/sleep/step restoration, and saving one date while retaining another dirty
date. Existing voice/account guards remain covered. An intrinsic-dialog layout
failure and a large-text footer overflow in the new widget were reproduced and
fixed before the final pass; neither is a released app regression.

Flutter analyze reports no issues. The final calendar catalog render passed.
Two additional opt-in flow catalog tests pass and capture eight actual Flutter
page/dialog renders, using taps through Morning/Evening date selection and
asserting the restored Morning note. These are local synthetic fixtures, not
screenshots of an installed Android package or a live user account.
The approved Liquid Glass calendar is rendered from the actual widget with
synthetic status fixtures, not photographed from an Android device. Doc/visual
guards pass (**19** / **1**); `git diff --check` passes. The base-bound affected
dry-run selects Full because the checkout also contains protected unrelated
retention edits and untracked media. Full Linux/browser/database CI and installed
device checks are not claimed. No schema, backend, capture wire version,
completion/streak formula or cloud data is changed. No push, release or deployment
was performed at that local checkpoint; publication was subsequently authorized
for the RC29 candidate above.

### Published RC28 — 2026-10-12

- PR [#45](https://github.com/MyLifeGraph/MyLifeGraph/pull/45) merged candidate
  `5ae6c357772ed2857393c697fba03b5916435dc9` into Main
  `a1d8254aa7804b93c19587b22e857678e9e92a72`. Annotated tag
  `v0.1.0-pilot.1-rc.28` resolves to that Main source.
- Complete manual Linux CI
  [38185059647](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38185059647)
  passed all seven jobs: Flutter **1,898**, backend **2,011 passed / 2 skipped**,
  browser **8**, fresh migrations/pgTAP, web build, native JVM/Lint and source/docs
  gates. PR run **38185060158** also passed. This supersedes the local-only scope
  of the candidate notes below; it does not supply physical-device evidence.
- Signed tag build
  [38185963796](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38185963796)
  passed. Independent downloaded-APK signature verification retained certificate
  `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
- [RC28](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.28)
  published **2026-10-12T00:03:05Z**, non-draft, **not prerelease**, latest.
  Version `0.1.0-pilot.1-rc.28`, versionCode **10000117**, APK **153,257,200 bytes**,
  SHA-256 `f8f708ef637639baf5dc09efd1aaebc9ff41628b38a532da405eadc7c756f87d`.
  APK, source SBOM, metadata and SHA256SUMS were checked against all four uploaded
  GitHub asset identities, sizes and digests before publication.
- Existing Vercel app deployment **dpl_9bn8jHsEeoqL5j4Bfje2ZHVECQCj** is READY
  for source `a1d8254aa7804b93c19587b22e857678e9e92a72`. Both existing app aliases
  returned HTTP 200 and JavaScript containing that exact `main-<SHA>` identity;
  CSP was present. The marketing website and hosting configuration were untouched.
- Production API health/readiness remain healthy on RC27, source
  `e7b5f9c55182fb28de98538efc92d45ec7f78119`, with **83** migrations and head
  `20261006135421_coach_operator_sol61_standard.sql`. RC28 changes no backend,
  deployment code or schema; no server replacement or SQL application was made.
  A further server release is also constrained by the existing 15-GiB reserve.
- Hardware testing was explicitly deferred by the owner. Actual Instagram timing,
  shade gestures, NFC and OEM background behavior remain pending. Synthetic-account
  live Coach inference was blocked by CAPTCHA; capability/readiness must not be
  described as a successful inference turn. Neither gap was hidden in release notes.
- Laptop mandatory finalization passed using the committed tool exported into a
  separate local folder, leaving unrelated dirty retention code untouched. It
  verified publication/tag identity and downloaded bytes, printed the exact
  dry-run, then removed **153,550,139 bytes** from the marked store. Oldest/newest
  published bundles and originals remain; removed copies are recoverable from
  GitHub. VM SSH timed out on
  both recorded Tailscale and LAN targets; current laptop WLAN is `.72`, while the
  connected Tailnet does not list codex-devbox. VM cleanup remains incomplete;
  no VPN, route, firewall, protected artifact or server release was changed.

### Blocking reliability and Insights Overview candidate — 2026-10-12

Task base `22e50f8f7f92041195621e50c1e5f65c22059c93`;
branch `codex/blocking-insights-rc28`, not yet published. Native Java-21
unit tests passed **104 tests**, zero failures/errors, and Android Lint passed.
Regression coverage includes same-package activity overlap, System UI/own
notification events, 500 repeated visits and stale dismissal callbacks across
later visits and process instances. Native runs exclude Flutter build tasks.

The focused Flutter observation/domain, Insights widget and sleep-contract
suite passed **110 tests**. It includes all four themes at 320px/200% text,
expanded disclosures, consent-disabled/error states, empty stable reports,
invalid values, duplicate dates and per-metric seven-day thresholds. Three
Liquid Glass catalog renders passed; these are widget-rendered fixtures, not
installed-device screenshots. Existing correlations and backend contracts are
unchanged. A further **108** Flutter Blocking, Discipline, lifecycle and
correlation regression tests passed. Flutter analyze reports no issues.
Docs **19** and Visual **1** tests passed; base-bound affected dry-run selects
Full verification, to be executed on the candidate in Linux CI.

No connected Android device is available; the owner explicitly deferred the
physical test. Instagram/OEM timing, notification-shade gestures, NFC and
background survival remain unverified on hardware. Public production health
and readiness respond, but the synthetic-account live Coach test is blocked
by human verification (`captcha_failed`); readiness is not inference proof.
This local evidence is not a release, remote CI pass or production deployment.

### Local blocking usage and allowance notifications — 2026-10-12

Task base `22e50f8f7f92041195621e50c1e5f65c22059c93`; uncommitted local
candidate only. Two focused regression tests failed before the correction
(43 tests, two failures): a newer same-package activity pausing lost four minutes
while another class remained resumed, and own notification window events replaced
the remembered budget app. The production reducer now retains the union of
resumed classes within the latest package without double counting; the service's
budget foreground policy ignores own/System UI windows and retains actual
Activity-resume authority. Explicit notification deletion suppresses redisplay
within the process-local app/plan visit without changing any rule. Tests cover
repeated ticks, delayed callbacks for another app, duplicate/unrelated events,
screen-off, package switches, interval clipping and idempotent results.

Final native Java-21 `:app:testDebugUnitTest` passed **98 tests**, zero failures
or errors. These runs exclude `:app:compileFlutterBuildDebug`; the Kotlin/native
sources compile, but this is not a new Flutter/APK build. Android Lint initially
failed on two pre-existing ignored `local.properties` path-escaping errors.
Those workstation-only paths were escaped (no tracked SDK configuration change).
A fresh `:app:lintDebug --rerun-tasks` then passed. Docs **19**, Visual **1** and
Android release/configuration **7** tests passed; `git diff --check` passed.
Base-bound affected **dry-run** selects Full, including protected unrelated
retention edits and untracked media. It is classification, not a Full-gate pass;
the full Flutter/backend/database/browser suites were not run for this local
native fix. Existing unrelated changes and media remain untouched.

ADB device inventory is empty. No physical Instagram comparison, notification
shade gesture, OEM background survival, installed APK or cloud/production rollout
is claimed. A reproduced reducer error can explain missing minutes but does not
prove it caused the owner's exact observation or guarantee agreement with another
app's different measurement rules. No schema, cloud collection/consent, Focus
session, Discipline guard or public channel version changes are introduced.
Repository separation is documented as a deferred recommendation, not performed.

### Deterministic Check-in test fixtures — 2026-10-11

Task base `ae4c1fb334dbb876954d6477d0340149b5c59eb5`. The two affected
widget suites reproduced seven failures locally before correction. Ordinary
Evening fixtures and both existing clock providers now use the same fixed
local evening instant; the guest Morning/Evening merge journey also fixes its
clock. The Recording store returns an entry only for its actual date, not every
queried date. No runtime code, product semantics or assertions were removed.
Explicit tests cover midnight, 02:00, 11:59:59, 12:00, 23:59:59, and a saved
yesterday before noon. Both focused reruns passed **33 tests** each; Flutter
analysis found no issues, Docs **19 tests** and Visual **1 test** passed.
Base-bound local affected selection chose Full (including protected unrelated
files) and hit the existing Windows `setsid` limitation; it is not a pass.
See [PR 44](https://github.com/MyLifeGraph/MyLifeGraph/pull/44)'s final required
checks and merge record for Linux verification and protected Main promotion;
focused local tests alone do not establish either. Feature/mobile contracts
remain accurate because no runtime behavior or supported guarantee changed.

### Pilot RC27 publication and production — 2026-10-11

- Documentation-only follow-up [PR 44](https://github.com/MyLifeGraph/MyLifeGraph/pull/44)
  was initially held: CI `38097312116`, started after UTC midnight, failed seven
  date-sensitive guest/Evening Check-in assertions in `widget_test.dart` and
  `quick_mood_check_in_page_test.dart`. The prior-day Evening-link behavior
  before noon conflicts with their real-clock assumptions (for example, the
  merge test saved two entry dates rather than its expected one). Docs/visual,
  backend and Flutter analysis passed; Android JVM/lint did not run after the
  Flutter failure. No check bypass or product behavior change was made to
  silence these assertions. This later failure does not replace the earlier successful
  exact-source release gates below, nor does that earlier success make this
  follow-up run green.
- [PR 43](https://github.com/MyLifeGraph/MyLifeGraph/pull/43) merged candidate
  `7a57557672e19a28555e1f5baf52f297bf14f244` into protected Main
  `e7b5f9c55182fb28de98538efc92d45ec7f78119`. Candidate and merge trees match.
  No Main force-push, administrator merge bypass or check removal was used.
- [Required PR CI 38095310303](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38095310303)
  and [complete manual Linux CI 38095309378](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38095309378)
  succeeded. Complete Flutter/Android JVM/lint, source/docs/visual, web build,
  fresh isolated migration/pgTAP checks passed; backend **2011 passed, 2 skipped**;
  browser E2E **8 passed**. Local narrowed regression: **122 passed**, analysis
  clean. The base-bound Windows affected run failed (`setsid`, missing Python,
  date-sensitive Check-in assertions and platform Golden differences); it is
  not recorded as green and no production behavior was changed to silence it.
- [Signed APK build 38096111939](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38096111939)
  succeeded. [Published RC27](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.27)
  is a non-draft pilot prerelease with four uploaded assets. APK versionCode
  `10000115`, size **153175284 bytes**, SHA256
  `f293dae5b53777c2c4f5ec4c0bc6205176ccf82982ec934d8679c9054fabdd69`.
  Strict local bundle validation and independent `apksigner verify` passed;
  signer certificate `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
- VPS installed helpers prepared/sealed and promoted the exact RC27 source
  archive (SHA256 `7ce61551b122eef912ea46ec7866f0ad3968b0d3ced19e9c4d14c72c1cb8fbe2`).
  Local and public exact-tag/SHA health checks passed; public API and Coach
  capability checks report ready. Free space after promotion **16196030464 bytes**
  preserves the 15-GiB reserve. Active/rollback releases were not deleted.
  No new SQL migration: readiness attests the required unchanged 83-migration
  prefix, head `20261006135421_coach_operator_sol61_standard.sql`, identity
  `4595456825638dea105d8ded53313d929c694efe23273e58d81c018f10ec32c4`.
- Existing Vercel app production deployment `dpl_GEQhqzXJFnuuzdeZ1Hk8CuyfuzzE`
  is READY for the same Main SHA and aliases `my-life-graph-mu.vercel.app`.
  Public index/JS returned HTTP 200; JS contains the exact SHA. A separate
  blocked deployment belongs to another team association, not this production
  app. No new website or hosting/automatic-deployment configuration was created.
- Laptop finalization verified published assets and freshly downloaded bytes,
  then applied its exact dry-run: **153468215 bytes removed**, keeping registered
  oldest RC6 and newest RC27. Originals, signing, backups and unrelated edits
  remain protected. VM finalization also completed its fresh download proof,
  exact dry-run and apply: **153468215 bytes removed**, registered oldest RC21
  and newest RC27 retained. It used the reviewed standalone retention tool
  SHA256 `5416d29515ba94c15ef418e13a51342c9a1fbb6b330c2f56976020b5facf791c`
  and identity helper `ce8ed23a56b727a6ca4063052ec06dc72ce88b523998e0759484de82926ff3d4`.
  Neither the older VM checkout nor its retired development stack was changed.
  Host logs are under `.tools/nfc-cancel-local`; no broader cleanup was performed.
- Release scope: NFC Cancel/underlying countdown regression, persistent shared
  swipe backdrop, native current-host Discipline admission and restored Coach
  overflow chevron. Declined Exam/Today proposals were not implemented. Unrelated
  retention source/doc edits remain outside these commits.
- No physical handset/NFC/OEM acceptance is claimed. Animated Flutter admission
  and a JVM stale-host callback case are verified; the user's exact handset
  `Open Discipline to unlock` symptom still needs installed-device confirmation.

### Local swipe/Discipline follow-up — 2026-10-11 (pre-publication evidence)

Base `281ab3bdf4931c4b32fef3fe54c5df5637e7e2d0`. The backdrop assertion
failed before removing the moving-only solid pager cover and passed afterward.
Pager plus Discipline/NFC request suites: **38 passed**, including animated
choice dismissal. Header/Coach regression suites: **32 passed**. Native
admission now reconciles stale host callbacks from actual Android state while
retaining route, foreground, focus and keyguard guards. A JVM case models the
stale-callback rejection and current-host recovery; it is not a reproduction
on the user's handset. Installed-device confirmation of the reported
`Open Discipline to unlock` failure remains outstanding. Final source gates
and release/production evidence must be recorded separately after completion.
Final narrowed Flutter regression set: **122 passed**; `flutter analyze --no-pub`
reports no issues. Docs consistency (19 tests), visual guard (1 test) and
`git diff --check` pass. Local JVM/lint could not run with installed JBR
25.0.2 (Gradle initialization failed); the required Java-21 Linux CI remains
the native compile/JVM/lint gate. The attempted local full Flutter run is not
counted as passing; exact Linux candidate results supersede it only when green.

### Local NFC verification cancellation — 2026-10-10

Base `281ab3bdf4931c4b32fef3fe54c5df5637e7e2d0`; local-only, not part of
published RC26. Two new widget assertions reproduced the premature warning
before the fix. The request/page/spacing/stress suites pass **85 tests**;
the final narrowed request suite passes **26 tests**. Coverage includes immediate
and timed NFC, successful scan, explicit cancellation and background-enabled
cancellation. Docs consistency and whitespace checks pass. Logs are under
`.tools/nfc-cancel-local`. No physical NFC/device acceptance is claimed.
The base-bound affected Full attempt is not green: its source supervisor fails
on Windows' missing `setsid`; the remaining parallel run was stopped. Initial
Flutter analysis stalled; retry `flutter analyze --no-pub` completed successfully
with no issues. A separate direct Dart analysis attempt failed at server shutdown
with the existing Windows performance-witness file deletion error 1920; it is
not counted as a passing gate and no external SDK/cache file was removed.
No push, APK publication or remote deployment was performed in this follow-up.

### Pilot RC26 publication — 2026-10-10

- PR [41](https://github.com/MyLifeGraph/MyLifeGraph/pull/41) merged candidate
  `da2ab422f35266599ce1f6ae7e10275d9ac10978` after required green checks into
  Main `ec204fd4fff452a39913dbe3056262fad71bc3db`. Annotated RC26 resolves to
  that commit; no force-push or Main administrator bypass was used.
- [Linux CI 38062764582](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38062764582)
  succeeded: complete Flutter/Android verification, docs/visual contracts and
  web build passed; backend **2011 passed, 2 skipped**; browser E2E **8 passed**.
  The separate migration lane was selector-skipped because no SQL changed;
  browser E2E used its fresh disposable database, not production data.
- [Signed build 38063770631](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/38063770631)
  succeeded. [Published RC26](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.26)
  is a non-draft pilot prerelease with exactly four uploaded assets. APK build
  number `10000113`, size **153093360 bytes**, SHA256
  `cc19d1026a4321784d56d77f10d9950abfde0f3af3c5288f0fa074c299a2d71c`.
  Workflow signer verification, strict local bundle validation, downloaded-byte
  SHA256 and independent local `apksigner verify` passed; signer certificate
  `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
- Existing Vercel production deployment `5GUFA9tqTnLNxFwdiDwEEbpN3kjQ`
  succeeded for the above Main commit. Public app index and JS returned HTTP
  200; JS contains the expected exact commit. An earlier blocked status was
  from another team association, not the final production deployment.
- Public VPS health still identifies RC24 / `0799ffbfd553507bce3abb649f6042fbbf87fd22`;
  readiness is healthy and attests migration head
  `20261006135421_coach_operator_sol61_standard.sql`, count **83**. No new
  migration is required. RC26 VPS upload/promotion remains held for the
  15-GiB storage reserve; the proposed exact duplicate APK removal is not yet
  authorized. Do not claim the RC26 backend is live from the web/APK release.
- Laptop retention finalization completed with fresh publication/download
  proof, dry-run and exact-plan apply: **153369927 bytes removed** from the
  registered RC25 intermediate bundle; registered oldest RC6 and newest RC26
  retained. All **36** retention tests passed. Original outputs, unrelated
  retention source edits, secrets, signing and server/rollback files stayed intact.
  VM access returned; its RC26 download/finalization is still running, not a pass.
- Physical NFC/OEM/shade/background acceptance remains unverified. These
  checks do not claim a newly installed-device test or exact background delivery.

### Discipline settings and plan polish — 2026-10-10 (release candidate)

Task base: `a15ed9303e3b2f06c5c07cad18b1b694cd5eb418`. Publication, PR/Main
merge, signed APK and affected production rollout are now explicitly authorized.
The following evidence is local, not deployment evidence:

- Final Blocking suite plus opt-in synthetic UI captures: **238 passed**;
  all four palettes, 320px/200% text, navigation, deliberate cancel, both stay
  policies, temporary-release edit guards, failed-save/retry, NFC races and
  finite 120-tab stress cases. Captures are real Flutter test rendering with
  fake native gateways, not generated mockups or physical-device screenshots.
- Native `:app:testDebugUnitTest`: **91 tests, zero failures/errors**;
  `:app:lintDebug` passed. New policy tests cover default-off, active legacy
  protection compatibility and completely-disabled-only settings. New
  recovery checks cover locked/NFC/revision prerequisites, duplicate contact,
  required removal, full-list explicit replacement and preservation of other chips.
  Flutter recovery tests cover cancel, guarded Scan and no unlock request/proof.
  Existing native boot/monotonic/condition tests and session lifecycle tests remain.
- Flutter analyze: no issues. Docs/visual contracts and whitespace checks pass.
  Logs: `.tools/discipline-polish`; captures: `.tools/ui-catalog/discipline-20261010`.
- Captured-base affected verification selects Full but stops at the unchanged
  Windows prerequisites (`setsid` and a usable Python alias). A green Linux/GitHub run
  remains required before merge; this is not a local Full pass.
- Physical NFC, shade/OEM lifecycle and inexact background-alarm timing remain
  unverified; no connected-device acceptance is claimed. No new SQL migration
  is introduced. Unrelated local retention edits remain outside this candidate.

### Local Blocking/check-in refinements — 2026-10-10 (not published)

Task base: `a15ed9303e3b2f06c5c07cad18b1b694cd5eb418`. Working-tree candidate;
no commit, push, release, migration or production deployment in this task.
Unrelated local release-retention edits remain preserved.

- Targeted Today service/API/receipt and timezone tests: **25 passed**.
- Flutter functional suite: **1815 passed**, using the name filter
  `^(?!.*component reference golden).*`. Six component-reference golden cases
  were excluded after local pixel mismatches in an unchanged component gallery;
  their baselines were not regenerated or claimed passing.
- Final four-icon header/navigation/catalog checks: **24 passed** after correcting
  Material's default padded target expansion; four full 44px targets fit without
  a false overflow arrow. Synthetic Liquid Glass capture was visually inspected.
- Native `:app:testDebugUnitTest`: **81 tests, no failures/errors**;
  `:app:lintDebug` passed with the existing JDK 21 toolchain.
- Flutter analyze: no issues; docs consistency, visual contract and diff whitespace
  checks passed. Logs/captures are under `.tools/blocking-refinements` and
  `.tools/ui-catalog/blocking-refinements`.
- The base-bound affected selector chose Full and stopped at the existing Windows
  missing-`setsid` supervisor prerequisite. No DB reset/migration was attempted.
  A broad backend attempt also encountered Unix-only socket/process/filesystem
  prerequisites on Windows; it is not a green full-backend gate. An unrestricted
  Android plugin test run failed in third-party SharedPreferences temporary-file
  tests, separately from the green application module tests.
- Physical foreground-app notification rendering, OEM shade lifecycle, real NFC
  verification and reboot/background acceptance remain unverified. Native unit
  and Flutter tests do not replace those device checks. Production still uses
  the previous deployed backend's streak behavior until explicitly deployed.

### NFC held-contact and named-chip follow-up — 2026-10-08 (release candidate)

- Task base: `0799ffbfd553507bce3abb649f6042fbbf87fd22`. No push, release,
  installation, VPS/Vercel deployment or database change in this follow-up.
- Focused Flutter page/Strict/stress run: **51 tests passed**, including all four
  themes at 320px/200% text, pending setup single-flight, failure retry, removal
  confirmation and existing Strict timing/visibility behavior. Captures under
  `.tools/ui-catalog/nfc-local` render real widgets with synthetic data, not an
  installed APK. Proposal artwork is explicitly separate.
- Broader six-suite Blocking regression run: **103 tests passed**, additionally
  covering existing plan/customization persistence, reordering, Wi-Fi guards
  and button-spacing behavior. The earlier wildcard launch stalled before any
  test output and was stopped; the explicit six-suite run above completed.
- Final release continuation: all twenty Blocking/Focus Protection Flutter
  files pass **228 tests**, including editing/Back, four-theme narrow layouts,
  reorder, refresh, Strict visibility, consent and customization regressions.
- Android `:app:testDebugUnitTest` succeeds on the existing Java 21 toolchain;
  current app JUnit XML reports **78 tests, zero failures/errors**, including six
  new NFC contact/list policy tests. Native production code compiled in this
  run. Held-contact loops, mandatory removal between matching enrollment scans,
  changed IDs, duplicate enrollment, replacement-before-removal, last-required
  chip protection and bounded names/count are covered by the pure policy tests.
- Targeted Dart analysis passed after flow-control corrections. Documentation,
  visual contracts and diff hygiene pass. The initial icon prototype importing
  Phosphor classes was incompatible with this installed Flutter; implementation
  instead uses the established AppIcons/font-constant pattern, without upgrading
  dependencies.
- Android Lint now passes after correcting ignored Windows SDK paths and
  rerunning stale analysis/report tasks (**0 errors, 87 warnings**); no rule or
  baseline is suppressed.
  The captured-base `verify:affected` wrapper cannot execute through this
  Windows shell; the complete affected/Linux CI result remains a separate gate.
- Physical NFC/OEM acceptance is still required: hold through success, remove
  and rescan, two distinct chips, wrong chip, Home/route exit, temporary versus
  permanent unlock and remaining charger/Wi-Fi/wait conditions. No physical
  claim is inferred from the pure tests or widget captures.
- ADB currently reports no connected device. The user explicitly requests
  publication without the phone after automated gates pass; physical acceptance
  remains an unconfirmed limitation of this release, not a successful test.

### VM retention slow-link correction (2026-10-06, local follow-up)

- Task base: `5a2273281585c1933e1446ee04e596b78b11aed4`. This follow-up
  changes only asset-download deadlines and tests/runbooks; it does not publish
  another application release or change production services.
- All **36 retention tests pass on Windows and Linux**, including simulated
  slow streams beyond two minutes, 30-second header stalls, the ten-minute
  body ceiling, one deadline across redirects and fail-closed apply/lock
  recovery. Windows sandbox denied fixture rename/link/Git operations;
  the complete suite passed outside that restriction, without skipping tests.
- Eight standalone snapshot files were checksum-verified on the VM under
  `/home/codex/.local/share/mylifegraph-release-retention/7c6dda5d059211f7b5d80cfb54454d37d6a0df1d8f86f6dafa0c7c106ec8e773`.
  The previous installation and older repository checkout were preserved.
  Linux fixture execution passed on the installed copy before real cleanup.
- Documentation consistency passed (19 tests); diff hygiene passed. The
  captured-base affected dry-run selected Full due to tooling plus preserved
  unrelated untracked media/renderer files. This is selection evidence, not
  a new Full CI or installed-APK pass. No application/schema/signing changes
  require an app build for this maintenance task.
- Actual RC23 VM finalization was retried with the installed correction, but
  one streamed asset still exceeded the finite ten-minute bound on the
  fluctuating VM-to-GitHub link. It exited nonzero before a completed preview
  or apply: **0 bytes removed**, no successful real repetition claimed.
  A post-failure local hash check confirmed all four files in each RC21/22/23
  bundle still match their receipts and the operation lock was released.
  RC22's 151,993,407 bytes remain eligible only after a future successful fresh
  publication proof; it is not permission to bypass proof or delete manually.

### Local approved follow-up candidate (2026-10-06)

The four approved follow-ups add optional new-Habit minutes, 15-minute Morning
clock steps, collapsed Profile and operator Sol/Standard compatibility. Full
Flutter analysis passed on the local candidate. All 65 focused Flutter tests
passed; after shortening the clipped optional minutes label, the seven Habit
tests and three true Flutter renderer captures passed again. Coach service and
provider tests passed 82 cases under Windows; three Linux-specific cases require
Linux execution (symlink/FIFO and analysis-container path semantics). UTF-8 reads
and enforced LF catalog bytes preserve the original security hash. Docs and
visual-contract checks passed. Full Linux
database/backend/CI, exact-commit release, live migration and provider acceptance
remain required. This entry does not claim a new APK, merge or deployment.

Linux run `37483556694` at `c1737b3fed8fad5964b476c70fca79312079dd4a`
passed the complete FastAPI suite, docs/visual/source gate, debug Web build,
full serial browser E2E and fresh migration/pgTAP gate including PG17 restore.
All 715 pgTAP assertions passed. The full Flutter suite passed 1822 tests and
identified two stale Profile-visibility fixtures; both now explicitly expand
Profile and all 38 tests in their two integration files pass locally. A fresh
full exact-commit CI is required after this fixture update, including Android.
Pilot metadata inspection through the existing CLI confirmed 82 installed
migrations before rollout and matching function guard/OID/ACL baselines.
The pinned VPS CLI accepted the new configuration in an unauthenticated parser
probe; that is not provider acceptance. Demo Auth requires a human CAPTCHA,
so no successful live Sol turn is claimed here.

### Local Blocking card direct-edit follow-up (2026-10-06)

- Base remains `af9de5015ae58f1b577e6c3fcd5b8737cd6f8a91`; pending editor
  polish and unrelated files remain preserved. The added locked-card regression
  reproduced the unexpected BottomSheet before the fix. Cards now open Edit;
  pending writes/editor opens ignore repeated taps, and Strict/Focus locks give
  concise feedback. Read-only Details is explicitly available in the plan menu.
- All 222 tests across the twenty Blocking/Focus Protection files passed,
  including pending-write then direct-edit, Strict read-only Details, active
  Focus rejection, stale revisions and narrow/large-text Details access.
  Docs, visual-contract and diff-hygiene checks passed. The captured-base
  affected dry-run selects Full for the combined tree; it is not a Full pass.
- No native enforcement, wire format, storage or theme geometry changed.
  No installed-device test, new APK, push or production rollout is claimed.

### Local Blocking editor polish (2026-10-06)

- Captured task base `af9de5015ae58f1b577e6c3fcd5b8737cd6f8a91`; unrelated
  untracked `output/`, `tmp/` and existing test failures are preserved.
- Local Flutter analysis passed. All 219 tests across the twenty Blocking and
  Focus Protection test files passed, including opening selected-first ordering,
  stable draft rows, permission-denied retained budgets/sites, rule toggle Save
  semantics, cancellation, website suggestions, four themes at 320px/200%,
  existing revision/save failure tests and the 500ms drag boundary/haptics.
- Docs and frontend visual-contract gates passed. Real synthetic Flutter renderer
  catalogs are retained under ignored `.tools/ui-catalog/` before/after variants;
  nineteen tests passed with the two opt-in screenshot catalog tests enabled.
  These are not installed-APK or physical-device screenshots.
- The captured-base affected selector dry-run succeeded using Git Bash and the
  installed Node runtime. It selects Full because unrelated unknown media paths
  remain untracked; Full/backend/database/browser/release gates were not run for
  this local presentation-only candidate. No native, schema, channel or provider
  contract changed. No push, PR, APK publication or production deployment occurred.

### Local Blocking Insights icons and Plans copy (2026-10-05)

- Base `dbf0b0e8608a0f1971a513445083ede955eb24ff`; earlier dirty work remains
  preserved. The native bridge reuses its catalog PNG renderer for the bounded
  usage rows, adding an optional local-only `icon` field without changing the
  channel version, ranking, consent, measurements or enforcement. Flutter uses
  the prior leading dimensions and a safe generic fallback. Plans removes only
  the permanent browser list; its explicit website disclosure remains intact.
- **220 focused Blocking/Strict/Focus Protection Flutter tests pass**. New
  coverage verifies decoded images, exact before/after row/icon/title/duration
  geometry across four themes and 390px/100% or 320px/200% layouts, missing,
  empty, malformed, corrupt and wrong-type images, and website opt-in/cancel.
  The valid-image check failed before implementation. One actual renderer
  capture in `.tools/ui-catalog/blocking-insights-icons-20261005` was inspected;
  its blue test image is synthetic, not an installed app icon/device screenshot.
- Android native compilation and **72 JVM tests** pass; debug lint passes with
  **0 errors / 87 warnings**. The isolated command excludes only the Flutter
  build task, not native compilation, JVM tests or lint. Initial lint found two
  incorrectly escaped Windows drive separators in ignored `local.properties`;
  fixing them and rerunning only stale lint analysis resolves those findings.
- Flutter analysis, Docs, Visual and diff hygiene pass. Captured-base affected
  **dry-run only** selects Full for the combined pending tree; existing unrelated
  full-Windows/full-suite gaps remain, and this is not a new Full pass.
  No signed APK, GitHub publication, production rollout or physical-device
  icon check is performed. Today grouping is a discussion only, not a change.

### Blocking pull-to-refresh and compact header (2026-10-05)

- Task base `dbf0b0e8608a0f1971a513445083ede955eb24ff`; earlier dirty work
  remains intact. Flutter-only local status/usage refresh replaces the header
  Refresh action; Permissions uses the existing compact heading at the right.
  No native/channel, database, enforcement, provider or publication change.
- **211 focused Blocking/Strict/Focus Protection Flutter tests pass**. New
  coverage includes actual pulls across all four tabs/themes, same-row header
  positioning, pending progress/single-flight reads, failure/retry with retained
  usage data, ordinary scrolling, reorder suppression, tab/disposal races and
  preservation of an active Strict unlock request. Existing real long-hold drag,
  edge auto-scroll, large-text and back/edit/save regressions remain in the run.
- Flutter analysis, Docs, Visual and diff hygiene pass. One actual Flutter
  renderer capture in `.tools/ui-catalog/blocking-pull-refresh-20261005` is
  visually inspected. It uses a synthetic gateway and is not an installed APK
  or physical-device test. Existing copy/architecture owners need no new promise:
  this adds no new label, cloud data or authority.
- Captured-base affected **dry-run only** still selects Full for the combined
  pending tree and unrelated untracked media. This is not a new Full gate pass;
  prior Windows/full-suite gaps below remain open. Nothing is pushed or deployed.

### Approved Strict button spacing polish (2026-10-05)

- Base `dbf0b0e8608a0f1971a513445083ede955eb24ff`; prior dirty work stays
  preserved. Only approved Flutter button presentation and its adjacent Wait
  dropdown width constraint change; native enforcement, labels, timer intent,
  providers and database behavior remain unchanged. No publication is performed.
- **189 focused Blocking/Strict/Focus Protection Flutter tests pass**. The 24
  new cases check exact 12px gaps, 16px corners, equal widths, at least 48px
  heights, all four themes, 390px/100% and 320px/200% text, Configure/back and
  Lock now. Before the polish, normal-size cases failed on the absent outlined
  Configure, touching NFC controls and 8px dialog gap. Large-text configuration
  additionally reproduced an existing Wait-dropdown overflow; width expansion
  resolves it without dropping an option. The Wi-Fi test finder now reflects
  Configure's intentionally outlined presentation.
- Three actual Flutter renderer captures under
  `.tools/ui-catalog/button-spacing-implemented-20261005` were inspected against
  the approved generated concepts. They are synthetic test screens, not APK or
  physical-device evidence; the global palette and non-button layout stay intact.
- Flutter analysis, Docs, Visual and diff hygiene pass. Captured-base affected **dry-run only**
  selects Full because the combined tree includes earlier retention/native and
  unrelated media paths. It is not a new Full gate pass; existing full-Windows
  gaps below remain open. Interrupted restricted-environment Flutter processes
  were restarted outside that environment for focused verification. No SDK,
  reference golden, dependency or other running service was changed.

### Local Blocking follow-up after release cleanup (2026-10-05)

- Base `dbf0b0e8608a0f1971a513445083ede955eb24ff`. Prior retention changes
  and unrelated untracked media stay preserved. This follow-up is local only;
  no new publication, account mutation, schema, provider or rollout is performed.
- Reproduced notification-shade cancellation with a failing-before Flutter
  lifecycle regression. Real touch tests additionally exposed the unpainted
  gap between the six dots: the complete handle now owns pointer hits. One-second
  hold, early-scroll/cancel behavior, haptic preference, exact-ID order under
  Strict, offscreen edge auto-scroll, stale revisions and single-flight writes
  have passing widget coverage. Native exact-permutation tests preserve rules.
- Strict choice starts no request until selected; temporary/permanent intent,
  automatic guarded completion, all native AND conditions, shade suspension,
  actual exit/screen-lock/recreation cancellation, stale replies and repeated
  tab switching are covered. Independent review found and fixed a delayed
  visibility-sync double-tap race and lost polling after a transient read failure.
- **165 Blocking/Strict/Focus Protection Flutter tests pass**, including long duration
  labels at 320px/200% text in all four themes. Fresh native Kotlin compilation,
  **72 JVM tests** (zero failures/errors/skips) and debug lint pass (zero errors,
  87 warnings). That native invocation excludes Flutter compilation, which is
  checked separately by the Flutter suite. Only equivalent ignored local SDK
  path escaping was repaired for the local lint input; no baseline is suppressed.
- Flutter analysis, Docs and Visual gates pass. Synthetic renderer captures
  under `.tools/ui-catalog/blocking-followup-20261005` were generated and visually
  inspected; they are not installed-device screenshots. ADB reports no attached
  device, so actual notification-shade/OEM/Strict/Accessibility behavior remains
  an explicit device acceptance gap. No private account or local plan was altered.
- Captured-base affected verification selects Full for the combined dirty tree.
  Its Windows run is not green: Source lacks Unix `setsid`, the selected backend
  interpreter lacks Ruff, and the reference component goldens differ on Windows.
  An initial suite run also used the old ListView-specific test finder after the
  intentional sliver change; that finder was adapted and focused tests rerun.
  Reference goldens, test gates, credentials and dependencies are not changed to
  hide those gaps. No new signed APK or production-release claim is made.

### Historical release cleanup after explicit opt-in (2026-10-05)

- Base remains `dbf0b0e8608a0f1971a513445083ede955eb24ff`; prior retention
  changes and unrelated untracked media are preserved. The user separately
  authorizes cleaning the existing downloaded outputs on laptop and VM.
- Six inventoried bundles (RC6–RC10 and RC21) matched local metadata/checksums,
  real non-draft GitHub tag/source identities, uploaded asset digests and freshly
  streamed public download SHA-256. Authenticated `gh api` on the VM then
  revalidated immutable asset identities before the local operation; anonymous
  HTTP 403 and intermittent nested SSH failures stopped earlier attempts without
  deletion. No credentials were copied into scripts, arguments or reports.
- Laptop: RC7–RC10 removed; redundant RC21 proof files removed while its managed
  copy remains. RC6 was registered in the managed store and its now-redundant
  original output files removed only after matching the retained copy. Exactly
  24 known public output files unlinked, **744,774,927 bytes removed** and
  **71,767,584 bytes copied** to retain RC6: **673,007,343 net payload bytes freed**.
  This net figure does not falsely count relocation as space saving.
- VM: only four redundant RC21 proof files removed, **151,993,407 payload bytes**
  / **152,010,752 allocated guest-filesystem bytes**. Its managed RC21 remains.
  Combined net payload reduction is **825,000,750 bytes (825.00 MB / 786.78 MiB)**;
  small audit/receipt files and filesystem allocation rounding are not included.
  This does not claim physical Proxmox thinpool reclamation or a host trim.
- Dry-run preceded deletion. A deliberately wrong confirmation stopped before
  copying/removal. Laptop repeat-check reports **0 bytes** and hashes retained
  RC6/RC21; the VM redundant folder is empty. The retention suite again passes
  30 tests; documentation checks pass. Detailed exact-path inventories, proof,
  plans and completion reports remain in `.tools/legacy-release-*` on the
  relevant hosts. Known public releases can restore every removed artifact.
- No recursive deletion or global cache/Docker cleanup. Device-audit RC20,
  unpublished debug APKs, repositories, user data, backups, signing, retired
  VM services and active/rollback production versions remain untouched.

### Safe local release retention (2026-10-05, local/VM tooling)

- Task base: `dbf0b0e8608a0f1971a513445083ede955eb24ff`. This task authorizes
  laptop/VM retention setup, not a new GitHub publication or production rollout.
  No application, schema, dependency, signing or deployment behavior changed.
- **30 retention tests pass on Windows and Linux**. Tests actually exercise
  dry-run/no deletion, published oldest/newest selection, pinned/unpublished/
  unknown protection, repeated zero-byte apply, source/secret/backup/runtime
  isolation, links, network/upload/download/hash/commit failures, release and
  local drift, locks, candidate retry and partial-unlink recovery refusal.
- The laptop managed store is initialized at `.tools/release-artifacts`.
  The personal VM has the same bounded store under
  `/home/codex/code/MyLifeGraph/.tools/release-artifacts`. Eight installed tool/
  test/runbook snapshot files are checksum-verified in
  `/home/codex/.local/share/mylifegraph-release-retention/5cd4d3d7f9c9d7e68babbd828fc189ad99503b754062494f1ec331fb2635ea6f`;
  the directory name is the SHA-256 of the ordered filename/hash manifest.
  Node on that VM is `v22.23.2`. Its older checkout remains
  `1be4efd4d9449472ed6c74e83e7b7c0a2da25910`; only AGENTS/local-dev receive
  the mandatory retention instructions, with unchanged original copies retained
  under `.tools/release-retention-setup`. Existing untracked attachments stay
  untouched; no retired development service is restarted.
- Real public RC21 files are staged on the laptop and VM. The local APK is
  151,618,552 bytes with SHA-256
  `a29b53918a6e60bd99e4b3ddde2e4fa989486d9064774aeb1ed3a7c124bc49bf`,
  and metadata binds it to the task-base commit above. Initial empty-store
  previews select no removals. A real laptop finalizer encountered interrupted
  HTTP streams (`terminated`) during renewed remote verification and exited
  nonzero without removing anything. That is fail-closed network evidence,
  not a successful publication-proof claim or permission to skip hash checking.
  The real VM finalizer subsequently completed successfully: non-draft RC21,
  exact tag/source SHA, all four uploaded digests and streamed downloads matched;
  dry-run/apply retained the sole oldest/newest bundle and removed **0 bytes**.
  The final installed tool's Linux fixture suite was rerun successfully.
- Docs (19 tests), Android release configuration (7 tests), visual guard
  (1 test) and diff hygiene pass. The captured-base affected dry-run selects
  Full due to workflow/tooling changes and preserved prior untracked media.
  The Windows Source gate reaches its local-stack harness but stops at the
  pre-existing missing Unix `setsid`; the complete Source/Full gates are not
  claimed green. The independent retention suite runs directly in both OSes.
  Required CI, security and signing gates remain mandatory for any later push.
- The [retention runbook](local-release-retention.md) is mandatory in AGENTS,
  the build/release runbooks and both signed-APK workflows. Their held uploads
  do not count as publication. No real release files, legacy outputs, user
  data, backups, signing files or active/rollback server versions are deleted
  by this setup. Only isolated test fixtures exercise actual pruning.

### Final Exam and Android audit candidate (2026-10-05)

- Task base remains `e30b78c24409263c9d7ae80f188e8b73672acba3`. The user
  explicitly authorizes PR, protected Main promotion, a new signed APK and
  affected existing production rollout after successful checks. This is candidate
  evidence, not a claim that publication has already happened.
- Three independent reviews checked original Exam fields/validation, preview
  navigation and mutation authority, dictation visibility, Strict Wi-Fi and
  account-budget identity/revision boundaries. No planning input was removed.
- Two additional Deadline races were demonstrated with deterministic completers:
  a successful write followed by an older pending feed, and a write response
  after disposal. Before the fixes, 6 new regression cases failed; afterward all
  19 controller tests pass. A read-scoped per-plan overlay retains newer writes
  and unrelated feed rows; a later reload remains authoritative. Disposed writes
  avoid state access, preserve best-effort lifecycle refresh and release the gate.
- The final combined run passes **243 Flutter tests**, covering Deadline page/
  controller, account repository and budget/Settings, Coach dictation/page,
  root pager, Strict Wi-Fi/request, Customize scrolling and Blocking stress.
  Full Flutter analysis reports no issues. Docs (19 tests), visual source guard
  (1 test) and diff hygiene pass. The eight real, font-loaded renderer captures
  described below remain the visual evidence; no new physical-device acceptance
  is claimed by this candidate run.
- Complete seven-gate Linux CI, exact Main/PR identity, signed artifact metadata
  and production health/readiness/commit identities are mandatory publication
  gates. Local Windows harness limitations below do not waive them. This
  candidate introduces no SQL, backend algorithm or dependency changes; the
  existing hosted migration prefix must still be checked before promotion.
- Final immutable CI and artifact identities will be attached to the public
  release after the gates succeed. Signing identity and required checks remain
  unchanged; unrelated generated media and local failure captures are excluded.

### Exam reference-fidelity follow-up (2026-10-05, local only)

- Base remains `e30b78c24409263c9d7ae80f188e8b73672acba3`; earlier unpublished
  audit work is preserved. This entry supersedes the earlier compact-form visual
  evidence below. No API, schema, calculation or reservation authority changed.
- **149 combined Flutter tests pass** across Deadline page/controller, account
  repository, shared budget control and Settings. Added coverage checks review
  Close/Back/reopen without writes, exact edit values, explicit discard/confirm,
  recoverable confirmation failure, active replacement semantics, narrow review
  actions, and the fixed editor heading while settings scroll.
- Existing keyboard tests reproduced an overflow at 320 px/200% text after
  fixing the heading. A height-aware scrolling-header fallback resolves it while
  retaining pinned actions; all four themes pass. Assignment-to-Exam expansion
  state is also reset correctly without replacing an edited daily limit.
- One opt-in, font-loaded renderer catalog test passes and emits eight inspected
  mobile/desktop captures: basics, default settings, custom settings and review.
  These are synthetic Flutter renderer screenshots, not AI mockups and not an
  installed Android APK. Fixed heading, equal-width unclipped presets, opaque
  sheet material and modal dismissal were visually checked against the approved
  references. Existing confirmation and warning content remains intentionally.
- Full Flutter analysis reports no issues. Docs (19 tests), visual source guard
  (1 test) and diff hygiene pass. The captured-base affected dry-run still selects
  Full because of earlier untracked media artifacts. Full Linux/DB/E2E and a new
  build are not claimed by this presentation-only follow-up; the earlier Windows
  environment blockers below have not been resolved here.
- No commit, push, APK installation, release or deployment was performed.

### Compact Exam form and shared budget control (2026-10-05, local only)

- Task base: `e30b78c24409263c9d7ae80f188e8b73672acba3`. Existing unpublished
  Android audit changes are preserved. No schema, API, planning algorithm or
  reservation semantics change. Exam Outlook and public architecture owners
  remain accurate; the budget widget uses the existing composition seam.
- The combined Deadline page/controller, account repository, budget-control and
  Settings widget run passes **140 tests**. Coverage includes single-form
  validation, exact draft settings after collapse, Calendar/DST and Assignment
  regressions, explicit preview confirmation, account conflicts/unknown outcomes,
  null-to-480 draft cancellation/save and account change/disposal during saves.
- Eight keyboard/layout cases span all four themes, 320 px at 200% text,
  portrait and landscape. A reproduced footer overflow after a long validation
  error was fixed with a bounded, scrollable error area that keeps actions
  reachable. Preview metrics/details are checked at 320 px/200% and 390 px.
- Font-loaded, synthetic Flutter renderer captures cover mobile and desktop
  basics, expanded settings and pending preview; these are not physical-phone
  evidence. No changed APK has been installed or released in this task.
- Full Flutter analysis reports no issues after correcting two new brace-style
  findings. Docs (19 tests), visual source guard (1 test) and diff hygiene pass. The
  captured-base affected gate selects Full because the checkout also contains
  prior untracked media artifacts. Its Windows source harness still reports
  missing `setsid`, and its selected Python lacks `ruff`; the complete gate is
  not claimed green. These blockers precede the database and browser lanes.
- The separate credential-free `verify:web` debug build completed successfully
  (cache miss, 78.25 seconds). Flutter emitted `File modified during build. Build
  must be rerun.` before completing compilation with exit zero; this is recorded
  rather than described as a warning-free release build.
- No commit, push, migration, deployment or release was performed.

### Approved Exam keyboard footer (2026-10-05, local only)

- The single-plan wizard now separates the scrolling fields from its action
  footer. Five keyboard-inset cases cover all four themes, 320 px at 200% text,
  landscape, immediate action hit-testing and Back/Cancel retaining draft values
  without writes. The Deadline page/controller run passes **94 tests**.
- A font-loaded Flutter renderer capture of the Liquid Glass editor passes and
  was visually reviewed. Its blank lower area represents simulated IME insets,
  not an actual Android keyboard. The changed UI has not been installed on the
  physical phone. Existing date, preview and confirmation tests remain green.
- Docs (19 tests), visual source guard (1 test) and diff hygiene pass. No
  issues were found by Flutter analysis of the changed editor and page tests.
  No
  backend/schema or Exam Outlook behavior changes; its owner remains accurate.
  No commit, push, deployment or release is part of this local follow-up.

### Physical Android audit and local corrections (2026-10-04, unpublished)

- Task base: `e30b78c24409263c9d7ae80f188e8b73672acba3`. The physical Samsung
  SM-S931B runs Android 16, 1080x2340 at density 480 and font scale 1.0.
  The signed RC20 APK was checksum-verified and installed in place over RC19;
  no uninstall or app-data reset was used. This installed release does **not**
  contain the local corrections described below.
- Independent deterministic reproductions confirmed overlapping Deadline feed
  reads overwriting completion state, read completion after controller disposal,
  Coach dictation surviving covered routes/hidden tabs, and inability to remove
  a retained Wi-Fi condition during authorized offline Strict editing. Minimal
  local fixes preserve existing mutation, consent and native enforcement authority.
- **172 combined Flutter tests pass** across Dictation, Coach, root pager,
  Blocking, Strict and Deadline controller/page coverage. A subsequent dedicated
  **one-test keyboard reachability check passes**: Exam actions initially extend
  beneath the keyboard, but scrolling reveals both and Continue remains usable.
  This is a design proposal only, not a product fix. Flutter analysis passes
  without issues; docs (19 tests), visual (1 test) and diff hygiene pass.
  Web verification and its explicit `--no-cache` repeat both exit successfully
  and produce a bundle (89.31s and 115.4s respectively). Both emit Flutter's
  `File modified during build. Build must be rerun.` diagnostic before reporting
  successful compilation; this caveat is retained rather than called a clean
  production build. No bundle was published.
- Physical, isolated demo-account evidence covers Exam creation, capacity read,
  explicit reservation confirmation, calendar projection, reopening, editing
  cancellation by Android Back gesture, and removal from the active calendar.
  The labelled audit Exam remains only in demo history. Personal records and
  existing device Blocking plans were not changed. Morning previous-day selection
  leaves absent historical sleep times blank; no Capture save was performed.
- Installed-device checks also cover Today/Insights swipes, Settings round trips,
  the speech-source sheet including installed Parakeet, header action overflow,
  Customize preview scrolling, and Strict request cancellation on tab departure
  and background/resume. With explicit device-wide permission, a normal Strict
  unlock completed, a separate QA-only AccuBattery plan was saved and enforced,
  and screenshot-only checks confirmed Home retains the overlay and Return opens
  MyLifeGraph. The QA plan was then deleted and Lock now restored active Strict
  with the original one-minute method; Chrome/Arbeit were unchanged. Native
  attempt counters include the QA attempts. XML dumps suppress Accessibility
  services, so they were excluded from the decisive overlay test sequence.
  These checks do not establish website blocking,
  NFC/charger/Wi-Fi enforcement, push delivery, microphone inference, Health
  ingestion, all themes, or exhaustive whole-app correctness.
- The normal affected selector was executed with the captured base. Existing
  untracked media/golden outputs broaden it to Full. This Windows attempt stops
  on unavailable `setsid` in the source harness and missing Ruff in the selected
  backend interpreter. It also caught an unused new-test import, which was
  removed before the clean analysis. No green full/DB/E2E gate is claimed.
  Screenshot/ADB evidence and the clearly labelled AI design proposal remain
  private under ignored `.tools/device-audit-20261004/`, not repository artifacts.
  No commit, push, production deployment or new APK release was made by this audit.

### Final approved polish and release review (2026-10-04, candidate)

- Base remains `81daeeeb8edcc50fadc4e670e1a7fbc539eb2366`; end-to-end publication
  is explicitly authorized. Remote main was independently read at this base,
  no existing candidate PR was found, and the last published release was RC19.
- Study Motivation was not deleted: the catalog fixture had disabled its
  capability. The corrected real-renderer capture includes it above the note.
  Existing selection/save behavior and the capability gate remain unchanged.
- **60 focused Flutter tests pass**, including current catalog renders, direct
  phone categories, equal Accent geometry and four-theme Customize scrolling.
  An independent **41-test Flutter selection passes** (overlapping this count),
  including Strict leave/reset, 120 tab changes and four new menu revision tests.
  The suspected stale-menu race was disproved: refreshed callbacks preserve
  current fields/revision, and removed plans cannot be resurrected. No speculative
  product fix was made.
- Independent data review passes **112 backend tests** (35 Capture, 65
  Phone/Health/Snapshot, 12 ownership/export) plus Ruff. A reproduced raw-note
  length mismatch is fixed: whitespace cannot bypass the SQL 500-character bound.
- Catalog pixels are synthetic Flutter-renderer output, not physical Android
  evidence. Three additive migrations still require fresh Linux migration/pgTAP
  gates and separate reviewed Cloud application; no live mutation is claimed here.
- Existing Windows reference-golden failures were independently compared and
  match earlier glyph-edge-only differences. No baseline or tolerance was changed;
  fresh canonical Linux CI remains authoritative for release.
- First complete Linux candidate run passed all Flutter reference goldens, full
  browser E2E, backend, web and source/docs. Database pgTAP caught two stale
  schema inventories and a test referring to nonexistent scalar `reflection_note`.
  Inventories now require exactly the added columns and current migration digest;
  the note test uses the real `reflection` scalar and adds a nonempty isolation
  assertion. No migration, grant or assertion was weakened. The corrected
  candidate requires its own complete green run before promotion.
- The corrected run passes all **703 pgTAP assertions** before the PG17
  restore round-trip reaches another stale exact migration-head/count fixture.
  That fixture now requires the same 82-migration head; PostgreSQL version,
  deletion-role safety, membership count and restored/source equality remain
  strict. The private Pilot export separately restored with matching Auth/profile
  counts and its 79-migration boundary; all three additions applied successfully
  to that network-isolated RAM copy. This is point-in-time safety evidence, not
  authorization for production restore/reopening or a deletion-journal recovery claim.
- A CORS/admission test could straddle a monotonic minute boundary. Injecting
  59.999 then 60.001 reproduced the failure; the test now uses the existing
  clock seam with a fixed instant. All status, CORS and Retry-After assertions
  remain intact, and production admission logic is unchanged. The 29-test
  deployment/admission selection and 100 repeated scenarios pass. The final
  candidate still requires its own complete green Linux run.

### Compact Capture / Blocking / Coach follow-up (2026-10-04, local only)

- Same captured base `81daeeeb8edcc50fadc4e670e1a7fbc539eb2366` and working
  branch `codex/approved-capture-health-blocking`; earlier candidate work is
  preserved. No publication, migration or production mutation in this follow-up.
- **112 targeted Flutter tests pass**, including opt-in real-renderer catalog
  captures, four-theme compact notes, 320px/200% text, note save/reopen/dictation,
  Coach consent/cancellation/actions, equal layout choice geometry, Strict reset,
  and compact timing/overlap/overnight/DST summaries. Captures are synthetic
  widgets under ignored `.tools/ui-catalog/compact-followup-20261004/`, not APK
  or device evidence. Strict visual redesign remains held for user review.
- The complete Flutter suite was run twice. Final result: **1662 passed, 6
  failed**. Remaining failures are the dark/light/space mobile/desktop component
  reference goldens in `visual_system_v2_test.dart`; current versus master images
  were inspected. This task does not change that reference test, its baselines,
  AppTheme or AppSurface. The goldens were not regenerated merely to pass. A
  canonical-platform comparison remains required; the full suite is not green.
- Full-run findings fixed: app/site count overflow at large text; Customize
  focused text fields now read-only during Save. Existing pending-save guards
  remain asserted. Older Blocking fixtures now exercise direct edit and account
  for Strict visibility commands; Coach fixtures supply the new capability
  dependency. No CAS, lifecycle, cancellation or consent assertion was removed.
- Flutter analysis reports no issues. Docs and visual-source gates pass. The
  captured-base affected selector reaches Full but Windows source verification
  still fails at missing `setsid`; database/browser gates have not passed here.
  Initial Bash PATH/sandbox attempts failed before that retry. Earlier unexecuted
  SQL/real-device limitations below still apply; no security gate is waived.
- App-scoped Android `:app:testDebugUnitTest :app:lintDebug` succeeds with the
  existing JDK 21: 65 app JVM tests, zero failures/errors. The broader Gradle
  invocation including dependency-owned tests fails in `file_selector_android`
  while Robolectric downloads an artifact (TLS `bad_record_mac` / tag mismatch).
  An initial invocation used the installed Studio JDK 25 and failed during
  toolchain setup; no SDK/dependency upgrade or TLS bypass was made. The app-only
  pass does not replace the broader failed gate or installed-device acceptance.


### Approved Capture, Wearables and Blocking polish (2026-10-04, local candidate)

- Captured base `81daeeeb8edcc50fadc4e670e1a7fbc539eb2366`, working branch
  `codex/approved-capture-health-blocking`. No commit, push, PR, live migration,
  deployment or release is claimed. Planner/editor/replanning ideas remain held.
- Capture review: **75 focused Flutter tests pass** and **32 Python contract
  tests pass**. Omitted Morning notes preserve old context; explicit empty
  notes clear it; dictation is reviewed and bounded. Evening layout is retained.
- Health review: **28 Flutter tests pass**, including four themes at 320px/200%
  text, and **45 Python Health/snapshot tests pass**. Missing permission/read
  differs from authoritative empty data; extra vitals require separate consent;
  reconnect cannot inherit it; numeric snapshots exclude the new vitals.
- Final backend selection: **108 tests pass** across owner catalog/reader,
  export bounds, Capture, Health, snapshot aggregation and Phone data. This
  overlaps the counts above; they are not additive totals. Changed Python files
  pass Ruff. An expanded run including existing POSIX snapshot-file tests had
  **91 passes, one failure and one setup error** under Windows (POSIX mode and
  read-only-file cleanup, plus the inherited pytest-temp ACL). Those checks are
  still required on Linux; no security assertion was weakened to obtain a pass.
- Independent Blocking/Phone review: **44 Flutter tests pass**, covering
  reorder/save failure, Strict leave/resume/reset, all preview variants, phone
  consent/account changes, single-flight commands and pinned CAS revisions.
  A later 36-test UI/preview run also passes; these selections overlap.
- Final combined Flutter selection: **151 tests pass** across Capture notes,
  data source, Morning/Evening pages, Coach dictation button/request, Health,
  Blocking plans/Strict/preview and Phone data. It includes opt-in synthetic
  catalog captures. One earlier invocation named a nonexistent dictation test
  file; the corrected complete invocation is the passing result recorded here.
- **65 Android JVM tests pass**, Kotlin compilation and debug lint pass. The
  Phone day-window helper uses API24-compatible Calendar/TimeZone, with DST and
  differing profile/device day starts covered. Real UsageStats availability,
  Health Connect permission/record coverage, OS navigation and NFC remain
  installed-device acceptance, not facts inferred from mocks.
- Flutter analysis and local debug web compilation succeed. Docs, visual
  contract and diff hygiene checks pass. Synthetic renderer captures under
  ignored `.tools/ui-catalog/approved-polish-20261004/` are inspected; they are
  test fixtures, not screenshots of a production account or physical Android.
- The captured-base affected selector selects Full. Its Windows run cannot
  complete the source harness (`setsid` missing); its default Python lacks Ruff.
  The existing test venv supplies the focused checks above. Direct `dart analyze`
  also encounters an SDK performance-IPC shutdown error on Windows; the normal
  Flutter analyzer subsequently completes without issues. Do not
  interpret these environment limitations as a completed Full CI run.
- Migrations `20261004135731`, `20261004140306` and `20261004141004` and the
  three rollback-only SQL regression files are prepared but **not executed**:
  Docker/WSL and a disposable test database are unavailable here. Do not apply
  them to a retained or live database as a substitute for isolated verification.
  Reviewed migration execution and backend-before-client rollout remain needed.
- Docs checking ignores generated `.pytest_cache`, just like other generated
  caches; a regression fixture covers this Windows ACL failure. No source,
  contract, migration inventory or security checks are skipped by that filter.

### Strict request and Android Customize regression (2026-10-03, candidate)

- Captured task base `e6ef1378597a5ab95cec44db39cdde512ee0fca0`; branch
  `codex/strict-unlock-customize-fixes` starts from source-equivalent main
  `f7259435857ceb22d567f0831481833d14604259`. Publication is authorized but
  this local section does not itself prove a new hosted release.
- Red/green reproductions cover countdown display before an explicit Unblock,
  AndroidView swallowing parent drag gestures, unknown boot identity accepting
  an elapsed wait, and the covered Blocking page overflowing with a keyboard at
  320x640/200% text. Strict activation still clears the native request timestamp;
  no evidence showed that activation itself started the native wait.
- **104 focused Flutter tests pass** across Strict request, Customize scrolling,
  native preview, Blocking page/plans/audit/stress/UX and MainShell. Four themes,
  normal/enlarged text, keyboard, save/reopen/Back, repeated drags/tab changes,
  duplicate requests and pending-save exclusion are covered. The native surface
  channel is simulated, not a physical Android rendering assertion.
- Complete Flutter analysis, Docs, Visual and diff hygiene pass. Opt-in Flutter
  renderer screenshots of Strict request states and Customize frames are visually
  reviewed under ignored `.tools/ui-catalog/strict-customize-final/`; the native
  platform surface is intentionally blank in this renderer. Reference goldens
  are unchanged. Independent review finds no further confirmed regression.
- **56 Android app JVM tests pass**, zero failures/errors; debug lint passes
  after correcting ignored Windows SDK-property escaping and rerunning the
  stale lint analysis/report. No lint rule or baseline is weakened. The catalog
  run additionally passes 12 renderer/regression cases.
- Captured-base affected dry-run selects Full. Fresh Linux CI must supply the
  complete gate; Windows source-harness/`setsid` limitations are not a pass.
  No database migration, dependency upgrade, provider or Focus lifecycle change.


### Release-candidate regression audit (2026-10-03)

- Task base `197540d3ebcb01e66ed84f98718bbd46c6062b28`; candidate remains on
  `codex/three-round-regression-review`. This section supersedes the local-only
  checks below, not their historical limitations. Publication is explicitly
  authorized; final hosted checks and release identities must still be verified.
- Three independent reviewers cover navigation/lifecycle, Flutter feature flows,
  and native Blocking plus Auth restoration. New red/green tests reproduce an
  expired restored bearer reaching hosted recovery before SDK refresh, unhandled
  auth-stream errors, stale error display during an actual retry, and queued
  Wi-Fi/NFC setup activations. Fixes preserve real failures, mock isolation,
  deletion recovery, terminal transitions and existing rule authority.
- **97 focused Flutter tests pass** across Auth restoration/recovery/repository,
  Blocking setup/stress, root navigation and header audit. Coverage includes
  coalesced token refresh, failed refresh, missing profiles, queued activation,
  120 tab transitions, pending-save dismissal and interrupted swipe/resize.
  An old Customize keyboard-save fixture now scrolls beside the real native
  preview and mocks platform creation only; production assertions are retained.
- The earlier full Windows run recorded **1600 passes and 7 failures**: that
  corrected fixture plus six platform-specific reference-image differences.
  Reference goldens are not regenerated. Windows lacks `setsid` for the full
  source harness; full Linux CI remains the authoritative release gate.
- Android app JVM tests and debug lint pass using existing Java 21/Android SDKs;
  Flutter analysis, Docs, Visual and diff checks pass. Captured-base affected
  selection requires Full. Synthetic renderer catalog passes and active/inactive
  cards plus Strict UI are visually inspected under ignored
  `.tools/ui-catalog/release-audit-20261003/`. Browser Planner/Settings/Back and
  Coach navigation are checked without account-data writes.
- No connected Android device is available. Real Google OAuth cold-start timing,
  native surface appearance, Home/SystemUI/OEM event order and hardware NFC remain
  physical-device acceptance, not claims inferred from tests. No schema or
  dependency change is required by this candidate.

### Saved block-screen icons and four backgrounds (2026-10-03, local only)

- Base `197540d3ebcb01e66ed84f98718bbd46c6062b28`, same working branch;
  pre-existing dirty changes are preserved. No commit, push, release, migration
  or deployment is performed. Changes replace decorative font substitutes with
  fixed shared vector paths; rules, Strict/Return authority and wire IDs remain.
- **52 focused Flutter tests pass** across `blocking_ux_polish_test.dart`,
  `blocking_plans_test.dart`, `blocking_page_test.dart`, `blocking_audit_test.dart`
  and `blocking_screen_preview_test.dart`. Added tests save/reopen all four
  backgrounds and selected icons and recreate native surface parameters for all
  24 icon/tone combinations with zero product calls. These are simulated
  platform-channel/widget checks, not physical Android rendering evidence.
- **52 Android app JVM tests pass**, zero failures, using
  `:app:testDebugUnitTest :app:lintDebug` with the existing temporary Java 21.
  Native app compilation and lint pass (zero errors, 85 warnings). Fixed SVG
  markup, all six distinct icons, unknown-ID fallback and all four foreground
  contrast ratios are checked. Dependency versions are unchanged.
- Flutter analysis, Docs, Visual and diff hygiene pass. Captured-base affected dry-run still selects
  Full for the combined dirty tree; the previously documented Windows
  missing-`setsid` full-harness gap is not a completed Full/release check. The
  first restricted Flutter invocation produces no progress and is interrupted;
  the cache-authorized repeat completes successfully. Installed-device
  appearance and OEM behavior remain separate acceptance requirements.
- Architecture and copy owners remain accurate: the existing native preview
  seam and offline renderer stay separate, with unchanged labels, authority,
  consent and safety limits. Mobile, native and visual owners document vectors.

### Native Customize preview and finite return gate (2026-10-03, local only)

- Base `197540d3ebcb01e66ed84f98718bbd46c6062b28` on
  `codex/three-round-regression-review`; prior dirty work is preserved. No remote
  changes, migration, release APK, commit or deployment are performed.
- **48 focused Flutter tests pass** across the four Blocking suites from the
  alignment follow-up plus `blocking_screen_preview_test.dart`. Tests cover
  native surface parameters with zero product calls, unsupported-platform copy,
  saved one-second delay/reopen, existing failed-save/retry, Back, revision,
  narrow width and enlarged text behavior. These are widget/platform-channel
  simulations, not actual Android PlatformView rendering or touch evidence.
- **50 Android app JVM tests pass** (`:app:testDebugUnitTest`), including six
  finite-delay tests: all duration boundaries, early/repeated Return, 10,000
  Home/redraw events without extending a deadline, 20,000 completed entries,
  invalid durations, source expiry and Strict emergency isolation. App compilation
  and `:app:lintDebug` pass with zero errors and 84 warnings. Java 21 is supplied
  from a checksum-verified temporary toolchain; no global SDK/dependency upgrade.
- The first broad Gradle `testDebugUnitTest lintDebug` attempt fails in the
  third-party file-selector Robolectric download with TLS `bad_record_mac`.
  Targeted app tests/lint subsequently pass; this does not claim every dependency
  project's tests pass. The native Insets API branches are corrected, and the
  ignored local SDK property paths are escaped for the Windows lint environment.
- Flutter analysis, Docs, Visual and diff hygiene pass. Independent native
  implementation/review found and corrected redundant ready-state animation;
  final review finds no further confirmed premature-return or stuck-screen case.
  The service consumes the deadline and removes its overlay before launching;
  preview timer/counters have no protection authority.
- Captured-base affected selection requires Full for the combined dirty tree.
  Its fresh Windows run reaches the existing missing-`setsid` source-harness
  failure and hangs in harness cleanup. Interrupt and targeted process cleanup
  attempts cannot terminate its remaining children because Windows denies access;
  the check is still incomplete, not a pass. No completed
  Full/hosted release pass is claimed. Existing unrelated
  golden/backend gaps are not repaired by this scoped feature.
- No connected ADB device is available. Real-device Home/SystemUI event order,
  phone/alarm/Settings escapes, OEM behavior, rotation/resume/process death,
  exact native appearance/scrolling and Return removal still need installed-device
  acceptance. OS escape routes deliberately remain; protection is not kiosk
  security. The website offline renderer is unchanged by the native app preview.

### Blocking alignment follow-up (2026-10-03, local only)

- Captured base `197540d3ebcb01e66ed84f98718bbd46c6062b28`; existing dirty
  work is retained. Only Flutter plan-clock alignment and Customize action
  width/spacing are added. Native overlay, device rules and persistence are
  unchanged; no publication or deployment is performed.
- **44 focused Flutter tests pass** across `blocking_ux_polish_test.dart`,
  `blocking_plans_test.dart`, `blocking_page_test.dart` and
  `blocking_audit_test.dart`. Added checks cover centered clock groups and
  equal return/edit button widths at phone/desktop widths and 320px/200% text,
  including scrolling to offscreen content and the disabled preview action.
- Flutter analysis, Docs, Visual and diff hygiene pass. One opt-in renderer
  catalog test passes and captures `.tools/ui-catalog/alignment-20261003/`;
  Customize and plan-card images are visually reviewed. These are synthetic
  Flutter previews, not installed-device block-screen screenshots. ADB lists
  no connected Android device; a real app-opening overlay capture is unavailable.
- The captured-base affected dry-run selects Full for the combined pre-existing
  dirty checkout. This focused follow-up is not a completed Full gate or release
  acceptance; the earlier recorded broader verification gaps remain.

### Approved Blocking/header/watch polish (2026-10-03, local follow-up)

- Base remains `197540d3ebcb01e66ed84f98718bbd46c6062b28` on
  `codex/three-round-regression-review`; prior uncommitted work is preserved.
  No commit, remote write, database mutation, APK or deployment accompanies this
  local UX task.
- The final targeted regression passes **99 Flutter tests** across nine Header,
  Blocking, Strict-ring and Health Connect files. Coverage includes four fitting
  header actions without an arrow, actual overflow/end/reset/resize and keyboard
  activation; real weekly windows, overnight labels, short Strict wait summaries,
  effective active/paused cards, charts at 320px/200% text, permissions and cloud
  consent, account/device mismatch, failed reads, state reload and no implicit
  health writes. Ring tests cover locked/off, Reduced Motion changes, TickerMode,
  background/resume, unlocking and disposal. Existing stress tests retain rapid
  tab/catalog interactions and stale-status/usage/save boundaries.
- Synthetic opt-in Flutter-renderer captures are visually reviewed under
  `.tools/ui-catalog/ux-polish-20261003/`: selected tabs and measured chart values,
  active/inactive plan cards, fixed-lock optical Strict ring, fitting/overflow
  headers and connected/disconnected Watch data at mobile and desktop widths.
  The active-plan fixture supplies consistent enabled protection/Accessibility;
  generated screenshots do not prove installed-device enforcement or pairing.
- Independent read-only review identified a feature-local gradient definition
  and an unreachable `Off` label. The shader now belongs to the existing optical
  theme owner; disabled plans retain the native Pause semantics. No guard or
  rule is weakened. The approved Strict ring is a documented feature-local
  motion exception, not a new theme-wide animation policy.
- Flutter static analysis, Docs/Visual and diff hygiene pass. The opt-in
  capture run passes **3 renderer tests**; existing reference goldens are not
  regenerated. The captured-base affected dry-run still
  selects Full for the combined dirty checkout. This is selection evidence,
  not a completed Full gate: the previous audit's missing backend `ruff` and
  Windows/Linux/golden-platform gaps remain unresolved. No release-readiness
  or physical Android verification is claimed.

### Sequential bug audit (2026-10-03, local follow-up)

- Task base remains `197540d3ebcb01e66ed84f98718bbd46c6062b28` on
  `codex/three-round-regression-review`. Existing uncommitted review work is
  preserved; this audit does not authorize publication or deployment.
- Sequential regression rounds and independent agents reproduce four narrow
  header defects before correction: screenreader page-action activation did not
  dismiss the capsule; root-tab visibility loss was not observed after opening;
  a loaded Insights heading could overlap Android/unread actions at 320px;
  the unread Coach notice discarded its screenreader tap action. Fixes retain
  keyboard focus, disabled/selected state, callbacks and the notice lifecycle.
- The final expanded regression passes **279 Flutter tests** across eighteen
  Header/navigation, Coach, Blocking, Focus, Planner, Insights and haptics files.
  Dedicated audit coverage includes semantic activation, Enter/Space, saved
  language selection, notice opening, disposal/reopening and 320/390px fonts.
  Two old header tests now explicitly open the collapsed menu before looking
  for its actions; their capability and enabled assertions are unchanged.
- Android JVM verification passes **44 tests**, and Android debug lint succeeds.
  These checks do not establish installed-device accessibility-service, browser
  redirection, NFC, background enforcement or OEM behavior. No physical Android
  acceptance, signing or APK build is claimed.
- Flutter analysis passes. Actual Flutter-rendered Blocking pages/picker and
  Liquid Glass header states are visually inspected in the ignored
  `.tools/ui-catalog/audit-20261003/` catalog. Fixtures deliberately use fallback
  app icons; native catalog icon bytes remain a separate device input.
- Suspected stale Blocking popup mutations do not reproduce: regression tests
  preserve refreshed target revisions, reject deleted targets and retain other
  plans. No Blocking rule/data mutation implementation is changed in this audit.
  Independent usability suggestions are report-only, not new product behavior.
- The captured-base affected command selects Full for the combined candidate.
  It is **not green** on this Windows host: the backend gate cannot import
  `ruff`; earlier recorded Linux/process and golden-platform gaps remain.
  Targeted passes do not substitute for a Full/hosted release gate. No schema,
  dependency, cloud data, signing, push, merge or deployment is changed.

### Same-row header island (2026-10-03, local follow-up)

- Base `197540d3ebcb01e66ed84f98718bbd46c6062b28` and working branch
  `codex/three-round-regression-review` remain unchanged. Prior review work is
  preserved. This follow-up replaces the earlier below-header reveal with a
  title-bounded, same-row capsule; it adds no header height. Narrow menus scroll
  icons horizontally, retaining accessible targets and the fixed title.
- **42 focused Flutter tests pass** across Header/navigation, Coach lifecycle
  and guest shell. The expanded **146-test regression passes** across nine
  Header/navigation/Coach/Planner/haptics files. Coverage includes 320/390/1200px,
  doubled text, interrupted animation, resize, action invocation, Back/Escape,
  Reduced Motion, icon scrolling, outside tap and pointer-wheel dismissal.
  Outside input reaches the underlying button/scroller, rather than a barrier.
- Flutter analysis, docs consistency, visual-contract checks and diff whitespace
  pass. Captured-base affected selection remains Full for the combined candidate;
  this scoped follow-up does not claim a fresh Full or hosted release pass.
- Actual local Cloud frontend is visually checked at 390px. Opening keeps the
  Planner title fixed in the same row; scrolling outside dismisses the capsule.
  Settings/Back returns to a closed menu. Screenshots are the ignored local
  `.tools/ui-catalog/island/inline-closed.jpg` and `inline-open.jpg`, not mockups.
  Temporary viewport override is reset. No cloud-data mutation, push, merge,
  APK, deployment or physical-device haptic acceptance is claimed.

### Collapsible header action island (2026-10-03, local follow-up)

- Task base remains `197540d3ebcb01e66ed84f98718bbd46c6062b28` on
  `codex/three-round-regression-review`; prior review edits are preserved.
  Header actions collapse into a menu circle and reveal leftward beneath the
  full measured header. The title does not reflow; targets remain 44px. Outside
  tap, Back, Escape, action activation and route/tab departure dismiss it.
  Haptics respect the existing preference and Reduced Motion is immediate.
- The new focused checks reproduce and guard against build-phase overlay
  dismissal and vertical anchor drift on resize. They cover widths 320/390/1200,
  doubled text size, title-position equality, rapid interrupted animation,
  action invocation, Back, Escape and Reduced Motion. The expanded regression
  group passes **154 tests** across nine Header/navigation/Coach/Planner/haptic
  files; the final resize/header subset also passes **21 tests**.
  The subsequent keyboard/accessibility dismissal follow-up passes **59 tests**
  across five Header/navigation/Coach files, including pointer-free activation.
  Analysis, docs consistency, visual-contract checks and diff whitespace pass.
- Browser smoke uses the actual local Cloud frontend, not a generated mockup.
  Closed/open smartphone screenshots are in the ignored local
  `.tools/ui-catalog/island/` catalog. Menu resize and Settings/Back are checked
  without account-data mutations or a provider turn. This is browser-rendered
  evidence, not physical Android haptic acceptance.
- Captured-base affected selection (dry run) still requires Full for the combined
  local candidate. The previously recorded Windows release-gate limitations
  remain unresolved; no fresh Full/hosted release pass is claimed. No schema,
  dependency, cloud data, signing, push, merge or deployment is changed.

### Three-round regression review (2026-10-03, local candidate)

- Task base `197540d3ebcb01e66ed84f98718bbd46c6062b28`, working branch
  `codex/three-round-regression-review`. Three independent agent rounds cover
  navigation/Back/swipes, Android Blocking editor authority, and retained-data
  Planner/Insights surfaces. Regressions were reproduced before product fixes;
  review agents authored isolated tests and the primary executed verification.
- Confirmed fixes prevent stale Blocking detail definitions from overwriting
  current plans or resurrecting removed plans; preserve Coach unread notices
  beneath Settings and cancelled adjacent-page previews; expose retained-data
  read errors with Retry in Planner/Insights; lock Planner mutations after a
  failed read; coalesce rapid reloads; and restore the routed root page when
  Settings interrupts a settling swipe. No schema, native policy, dependency,
  remote account-data or signing change is made.
- The final targeted Flutter run passes **303 tests** across 19 files. Coverage
  includes 25 rapid navigation cycles, Settings during ballistic settling,
  cancelled/reduced-motion previews, pending-save Back/scrim/drag exclusion,
  late/disposed reads, narrow/large-text layouts and failed refresh recovery.
  Existing real pull-gesture Coach tests pass: refresh reads only, preserves
  the draft/composer and is excluded during a pending send.
- Android JVM verification passes **44 tests**, with zero failures/errors/skips;
  `:app:lintDebug` succeeds. The native run excludes Flutter compilation and is
  JVM/lint evidence, not installed-device acceptance. ADB lists no devices.
- Read-only browser smoke checked Planner List, Settings/Back and the Coach
  surface. No authenticated write or provider turn was used. Existing untracked
  Windows reference-golden failure images remain outside the task changes.
- Final `flutter analyze --no-pub`, docs consistency and visual-contract checks
  pass; the repository Web gate builds successfully (input-bound cache miss,
  113.95 seconds). Compilation automatically retries its transient input-change
  detection rather than accepting incomplete output. The captured-base affected
  selector selects Full. Its Windows run is
  not a passing release gate: Source lacks `setsid`, Backend lacks installed
  `ruff`, and the full Flutter suite reports **1,529 passes and six failures**
  in the unchanged dark/light/space desktop/mobile reference-golden tests. No
  golden baselines are rewritten; database/browser gates were not reached.
- This candidate is local only: no push, Main promotion,
  release, database migration or production deployment is performed.

### Notification artwork packaging correction (2026-10-03, candidate)

- Parent `5043bf4a36ed8b7239e3946a53be7cfe9ce3fdae` passed complete hosted Linux
  CI `37083362116` and PR `37083341889`; PR #31 merged that exact SHA. Both signed
  builds passed. RC16 is live on the VPS and Vercel; Cloud readiness attests the
  unchanged 79-migration identity. Its APK publication was held after final review.
- Final review confirmed that API 26+ resolves the launcher mipmap to adaptive
  XML, which cannot be decoded by BitmapFactory. The notification artwork now
  uses its dedicated PNG drawable; countdown, small icon and rule authority are
  unchanged. A source/PNG-signature regression fails on the old reference.
- The corrected candidate requires fresh checks and a new immutable release tag;
  RC16's checked source/artifacts are never rewritten. Physical/OEM notification
  acceptance remains separate.

### Liquid Glass branding and blocking countdown (2026-10-03, candidate)

- Base `70dec0cda4e1e933b11075602d94db827ec3cfa7`, reused working branch
  `codex/blocking-plans-v2`. User explicitly authorizes checked PR/Main promotion,
  existing production rollout and signed release. Includes the prior local
  picker/pull-refresh changes below. No SQL, cloud-data, dependency/toolchain or
  signing-identity change is needed.
- Approved artwork is tracked and resized to Android/PWA/default app marks.
  Explicit-colored UI marks and monochrome status icons retain original geometry.
  Theme reference goldens explicitly exercise the tinted vector; no baseline
  images were regenerated. Dedicated widget tests cover the default glass tile.
  Auth and desktop shell use the untinted tile, with assertions in their existing
  surface tests; explicitly colored component marks remain available.
- Native timer notifications use independent tags, a silent channel, private
  plan titles and Android countdown/timeout. Permission/channel denial does not
  undo a saved plan or opt in to FCM. Lifecycle/clock/boot/inexact-alarm reads
  reconcile current truth without changing Focus, Strict, DND or Cloud data.
- 236 focused Flutter tests pass (previous picker/refresh suite plus two brand
  tests); final Flutter analysis is clean. Android JVM tests pass 44 cases,
  including five new timer gate/boundary tests; Android lint succeeds. The first
  local lint failed on ignored SDK-property colon escaping, corrected locally
  without tracked SDK/configuration changes.
- Docs, visual and Android-release source gates pass. Resized 192px launcher
  artwork was inspected. Independent native review identified and corrected
  repeated notification attempts for a user-disabled timer channel; unchanged
  inputs now avoid bitmap creation/notify each tick.
- Captured-base affected verification selects Full, but Windows execution still
  fails on the pre-existing missing `setsid`. Complete hosted Linux verification
  is required before Main promotion. No physical/OEM notification or launcher
  acceptance is claimed from these local tests. Publication evidence follows.

### Blocking picker and main-page pull refresh (2026-10-03, local candidate)

- Task base `70dec0cda4e1e933b11075602d94db827ec3cfa7`, retained working branch
  `codex/blocking-plans-v2`. This follow-up has local implementation authority
  only; it is not a new published APK or production deployment. No database,
  native channel, signing identity or dependency change is required.
- The final targeted run passed **234 Flutter tests** across Blocking picker,
  plans/stress regressions, AppPage navigation, Today sections/page, Planner,
  Coach and Insights. New checks cover 103-app selection, 320px/200% text,
  keyboard insets, pinned Save/disclosure, additive preset markings, failure
  retention and pending-save keyboard exclusion. Actual pull gestures prove
  read-only reload, draft/filter preservation, lazy Full week, guest isolation,
  busy-command protection and nested horizontal-scroller exclusion.
- Dart analysis is clean. Docs consistency, visual contracts and diff hygiene
  pass. The repository Web gate built successfully with an input-bound cache
  miss; it detected an input change during compilation and automatically
  rebuilt rather than accepting stale output.
- The optional synthetic UI catalog passed in the actual themed modal sheet.
  Expanded/collapsed Liquid Glass captures were inspected, including the
  selected Social media chip, contrast checks and footer/navigation spacing.
  Bare-widget captures are not modal appearance evidence. No tracked reference
  goldens were regenerated; captures remain ignored under `.tools/`.
- The required captured-base affected selector selected Full and failed locally:
  Source lacks Windows `setsid`, Backend lacks installed `ruff`, and the first
  complete Flutter pass had 1,498 successes plus seven failures. Six were the
  known Windows dark/light/space reference-golden differences. The seventh was
  Today's section-composition argument-count guard; redundant refresh callback
  wiring was removed and the unchanged guard passes in the final targeted run.
  This is not a clean final full-suite or hosted Linux CI result; database and
  browser gates were not reached. Physical Android acceptance remains separate.

### Android Blocking V2 (2026-10-03, pre-publication checks)

- Task base `2c5549cf686e732d282820f42cc3379b4cd67f38`, working branch
  `codex/blocking-plans-v2`. Publication, checked Main promotion and existing
  production rollout are explicitly authorized. No SQL migration, cloud-data
  rewrite, dependency upgrade or signing-identity change is required.
- The earlier follow-up audit reproduced four Flutter failures: duplicate Add
  flows, a stale usage-request error, and inability to remove retained budgets or
  website targets after revoked access. These are corrected and covered by tracked
  regression tests. The earlier not-release-ready assessment is superseded by
  these fixes; it must not be read as an outstanding failure on the new candidate.
- **63 focused Flutter tests pass** across Blocking plans, stress regressions,
  Focus protection, Focus lifecycle and page navigation. The 17 new regression
  cases cover repeated taps, stale successes/errors, independent load generations,
  unavailable usage, consent failure/revocation, active-Focus guards, Strict draft
  retry and own NFC revision, keyboard freeze, expiry refresh and timer disposal.
  Existing coverage retains combined rules/targets, 320px / 200-percent text,
  keyboard insets and five-second Focus emergency-release semantics. Final Dart
  analysis is clean. Finder corrections target the actual sheet/control and do
  not weaken persistence, retry, revision or countdown assertions.
- Native JVM verification passes **39 tests** (15 Blocking policy, 20 Focus core,
  4 Push receipt), including consenting target/usage gates, retained legacy bounds,
  single-consumption pending replies, cleanup failures and active-Focus edits.
  The pinned Java-21 Android lint run has zero errors and 70 warnings. Its two
  local Windows-property escaping errors were fixed in ignored SDK configuration,
  then all tasks were rerun. Excluding Flutter compilation in the local native
  command does not alone establish a complete signed APK build.
- A bounded JVM probe against the newly compiled production policy passes
  105,282 assertions in 0.479s: OR-rule combinations, 20,000 synthetic usage
  events, domain/spoof handling and spring/autumn schedules in Berlin, UTC,
  New York, Kathmandu and Lord Howe. This is a synthetic logic probe, not a
  physical-device performance or background-delivery benchmark.
- Independent requirement, Flutter and native/security reviews checked the
  corrections. Site metering stops when either website or usage consent is absent;
  old over-limit legacy plans are retained without allowing new over-limit targets;
  failed NFC/Wi-Fi launch and cleanup consume replies exactly once. Strict and
  pending-save guards preserve editable drafts without bypassing native authority.
- Docs consistency, visual contracts, Android release configuration and diff
  hygiene pass. Eight isolated Flutter-rendered Liquid Glass captures cover all
  four tabs at 390px and 900px. A missing Customize font glyph was replaced with
  the existing bundled icon. Captures are ignored synthetic design artifacts,
  not installed-device or live-account evidence.
- The earlier complete Windows Flutter run had 1,470 passes and six unchanged
  dark/light/space reference-golden failures; no reference images were regenerated.
  The captured-base affected selector selects Full. Local full execution lacks
  Windows `setsid` and the backend interpreter's `ruff`; those historical local
  gaps are not waived. Promotion requires all seven complete hosted Linux lanes
  on the exact final candidate, including full Flutter/native, backend, source,
  Web, fresh migrations/pgTAP and browser E2E.
- Release-time immutable evidence belongs to the GitHub workflow and release
  metadata for the promoted SHA/tag: successful full CI, signed tag build, APK and
  SBOM hashes, numeric version and unchanged signing certificate. Production
  promotion also checks the actual VPS source/readiness and Vercel bundle source.
  Do not infer those remote results from the local checks recorded here.
- Physical acceptance remains separate: Accessibility overlays across OEMs,
  known browser address bars, usage accounting, NFC, charger/Wi-Fi unlock and
  process/boot recovery. Website protection is an offline app-owned block page
  with Return/Back to Home, not browser-tab rewriting or universal DNS/VPN.
  Essential Android Settings/Home/call/uninstall escapes remain available.

### Android update discovery and one-time notice (2026-09-26)

- Application candidate `0d76be674dd033fc7941507d5edb4a1b10c26a69` passed all
  seven jobs in [full Linux CI 36260168395](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/36260168395)
  on [PR #29](https://github.com/MyLifeGraph/MyLifeGraph/pull/29). The complete
  Flutter suite, native Android JVM/lint and Web build passed; backend tests:
  1,959 passed / two explicit skips; PostgreSQL 15/17 and restore/replay:
  649 pgTAP assertions per full pass; all eight browser journeys passed.
  This closes the Windows golden/Java verification gaps recorded below.
  The subsequent evidence-only commit must receive its own green checks before
  promotion; these links prove the named application candidate, not a later SHA.
- The actual unauthenticated Dart release reader also passed a public-feed probe:
  installed code `10000088` selected RC13/code `10000089`; installed code
  `10000089` returned current. Observed runtimes were 4.6s and 1.9s. These probes
  do not claim installed-device download/installation acceptance.
- Publication is explicitly authorized. Release-time Main/tag/source identity,
  signing and uploaded asset hashes must still pass before publishing RC14;
  final immutable evidence is attached to the GitHub release and its workflows.
  No SQL migration or application-data rewrite is required.

Local pre-publication evidence:

- Task base `189b583e1df94b04fb34c20e200d1bcd8830b35d`; no remote publication,
  database change, dependency upgrade or signing configuration change.
- Added numeric installed-version/signer discovery, bounded public GitHub release
  selection, manual Settings checks/downloads and device-persisted once-per-build
  startup notices. No silent installer or app-data writes.
- Focused Flutter update, widget, architecture, Settings and shell tests passed
  (59 tests). Covers RC ordering, current/older builds, incomplete/draft/invalid
  releases, pagination, fixed URLs/signer checks, retry/concurrency/throttling,
  dismissal across recreation, newer-version notice, nested GoRouter shell and
  320px / 200-percent text dialogs. Dart analysis is clean.
- Full Flutter suite after the transport-layer correction: 1456 passed, six
  component-reference golden comparisons failed locally. Their reference tests,
  images, themes, fonts and component sources are unchanged from the task base;
  no goldens were regenerated. A subsequently added nested-router regression is
  included in the passing focused run. This is not an all-green full-suite claim.
- Debug web build passed. Docs, visual contract, Android release configuration
  and diff checks passed. Affected dry-run selects Full because Android paths are
  conservatively configuration-classified; database/browser-full gates were not
  run for this local client-only change and no remote CI success is claimed.
- Native JVM/lint could not run: installed Android Studio Java is 25.0.2 whereas
  the pinned Gradle lane requires Java 21. An isolated Java-21 download attempt
  failed with TLS decryption errors; system Java/toolchain settings were not
  changed. Native compilation and installed-APK update/download acceptance remain
  explicit release prerequisites, not inferred from Flutter/widget success.
  Hosted native verification is now established by the named Linux run above;
  installed-device acceptance remains separate.


### Profile-timezone sleep regression (2026-09-26, local candidate)

- Candidate `d06f47a6873cacd249f37fda1ae8dbe148881900` passed all seven jobs
  in [full Linux CI 36253179687](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/36253179687):
  source/security/docs, Flutter/Android, backend, Web, classification, fresh
  migration/pgTAP checks and all eight browser journeys. Backend: 1,959 passed,
  two explicit skips. This closes the Windows execution gap for that candidate;
  the subsequent authorization-documentation commit still needs its own checks.
- Task base `2c2b42cbd59bbdbc12510b81a08f107deaf3562b`; branch
  `codex/profile-timezone-sleep-fix`. The original regression first failed with
  expected Berlin `04:39`, actual `02:39`: formatting a projected `TZDateTime`
  with another `.toLocal()` discarded its profile wall clock. The corrected
  formatter preserves it; aware JSON uses canonical UTC without duplicate offsets.
- **219 tests across ten Flutter suites pass**, covering Watch acceptance,
  manual edit/save/reload, existing Capture authority, Today timed sources,
  Focus lifecycle/protection, Planner and Assignment deadlines, voice drafts
  and profile-local dates. Explicit zones include Berlin, UTC, New York,
  Kathmandu and Lord Howe; formatter probes cover every bundled IANA zone.
  Spring gaps, autumn folds and half-hour DST transitions are included.
- Planner's existing profile-zone projection remains intact. Native Watch
  timestamps remain instants; no historical rows, schema, backend calculation,
  correlations or wire version change. Explicit device-local audit timestamps,
  guest behavior and Android device scheduling are not reinterpreted as profile
  times. Exam outlook calculation/authority is unchanged and its owner reviewed.
- Local affected verification uses the captured base and selects the full gate,
  but Windows Git Bash lacks `setsid`. Hosted Linux CI and deployment evidence
  are required separately; these local passes do not establish a release or
  installed-device behavior.

### Complete hosted verification and cache repeat (2026-09-26)

- Candidate `43f2881570733c5ea0bc8e39a281a156beae671b` on
  `codex/settings-website-link` passed all seven Linux CI jobs in
  [run 36237557542](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/36237557542):
  source/docs/security, Flutter/Android, backend, Web, classification, fresh
  database verification and all eight browser journeys. Backend: 1,959 passed,
  two explicit skips. This closes the Windows `setsid` verification gap below
  through hosted Linux, not by disabling a guard or installing a Windows shim.
- Repeating the Web job on the same SHA/key succeeded: build helper **68.44 s**
  on a miss versus **0.27 s** on a hit. Runner setup and cache transfer are
  outside these helper measurements. Local invalidation/no-cache probes below
  remain separate evidence. Main and deployment were unchanged at this check.

### Compact layouts and interactive root navigation (2026-09-26, local)

- Same task base as the cache work below. All **207 targeted Flutter tests** pass:
  Calendar, Deadline editor, Health Connect, Insights, root pager, shell direction,
  app-route authentication/deep links and Back navigation. Checks include 320px /
  enlarged text, finger-follow, cancellation, nested scrolling, editing guards,
  reversed navigation and existing imperative Planner/Settings history.
- Static analysis of the eight changed Flutter implementation/test targets passes.
  Fourteen isolated Liquid Glass widget captures cover Watch connected/off,
  Calendar empty/imported and all three Exam steps at mobile/desktop sizes.
  They use synthetic fixtures, not installed-device or live-account evidence.
- Final isolated debug web build succeeds: **39.55 s** cache miss, then **2.22 s**
  exact-key hit (**37.33 s / 94.4%** less elapsed time locally). This is a second
  local observation, not a GitHub-runner performance claim.
- Docs consistency, visual contract and cache tests pass. Captured-base affected
  verification correctly selects the full gate but stops in the existing local
  stack tests because Windows Git Bash lacks `setsid`; no database or browser
  E2E gate ran through that selector. Full hosted CI remains outstanding.
- No schema, API, stored analysis values, Liquid Glass color/material tokens,
  release signing or account data changed. Exam outlook ownership needs no edit:
  only editor presentation changed, not capacity/outlook calculation or authority.
- Nothing from these changes has been pushed or deployed. The local catalog's
  `implemented.html` adds actual widget renderings alongside the original concepts.

### Build-cache verification (2026-09-26, local working tree)

- Task base `b000f1fb7b91e7f625ad3473a4002af4a93c4b9b`; Windows x64,
  installed Flutter, real debug web builds. Fresh build-output cache: **40.39 s**;
  exact-key rerun: **1.20 s**, **39.19 s / 97.0%** saved. The first run reused
  installed SDK/public Pub downloads; it was not a cold network/toolchain install.
- `--no-cache` with isolated Pub downloads and fresh generated state: **60.18 s**.
  An unexpected file inserted into the scoped test cache triggered a successful
  rebuild (**51.56 s**). A temporary Dart source input changed the key and triggered
  another successful rebuild (**51.17 s**); the probe was removed afterward.
  These latter runs are correctness probes, not controlled performance comparisons.
- Four cache tests, six release-boundary tests, six affected-selector tests,
  eighteen docs tests, visual guard and YAML parsing pass. The wider Node script
  suite reports 76/85 passing on Windows; nine POSIX-only checks fail because
  Bash/Linux paths or Unix file modes are unavailable. The source shell gate
  reaches local-stack tests but cannot continue without `setsid`. Those guards
  were not weakened. Complete Linux/GitHub CI remains unverified.
- No push, hosted workflow execution, APK signing, database mutation or production
  deployment performed for this task. Local timing does not predict GitHub cache
  transfer time. The reusable bundle is verification-only, not a release.

### Website ambient edge polish (2026-09-26)

- Ultrawide follow-up replaces the vertical fade with an elliptical closest-side
  mask on hero, demo glow and phone aura. Before/after browser review at 2560×1440
  confirms removal of the rectangular side boundaries. Twelve website tests
  pass; docs/whitespace pass and the Bash limitation below is unchanged.
  Deployment `dpl_EfTxP4U7Dptm8qBooj7toX4ijVNT` is READY; public CSS returns
  the all-edge mask. No Flutter, backend or database changes are included.

- Base `b000f1fb7b91e7f625ad3473a4002af4a93c4b9b`: eleven website tests,
  docs consistency and whitespace checks pass; affected selector remains
  blocked by missing Bash. Desktop and 390×844 browser review confirms the
  hero-to-demo color seam fades out with no content/layout changes.
- Website-only deployment `dpl_29DxtdQwgtSG3VyaJ4xhGL2ERAoD` is READY.
  The public alias's computed hero style confirms the decorative fade mask.

### Website disclaimer copy (2026-09-26)

- Follow-up adds a persistent EN/DE disclaimer inside the modal header.
  Eleven website tests and docs/whitespace checks pass again; the affected
  selector still cannot start without Bash. Browser review at 320×640 confirms
  the German note wraps without clipping close/reset controls. Deployment
  `dpl_5m73qVroyv7gpjm1qT2zJPQWF9GX` is READY and its public HTML contains
  the in-dialog note. Existing behavior and other deployments remain unchanged.

- The preview caption now explicitly distinguishes the simplified preview from
  the full app in EN/DE; layout and behavior are unchanged. Eleven website tests,
  docs consistency and whitespace checks pass. Captured-base affected verification
  remains blocked by missing Bash; base is `b000f1fb7b91e7f625ad3473a4002af4a93c4b9b`.
- Website deployment `dpl_3ZPzpyxjTajoikfTdDY4cF3r8vA9` is READY; the public
  alias returns both updated strings. No other product is deployed.

### Website screenshot invitation and modal demo (2026-09-26)

- Task base `b000f1fb7b91e7f625ad3473a4002af4a93c4b9b`. Eleven website
  tests pass, including scroll/focus restoration and backdrop dismissal;
  JavaScript syntax, documentation consistency and whitespace checks pass.
  Captured-base affected verification is blocked by Bash missing from PATH.
- Browser checks cover desktop, 390×844 and 320×640 mobile layouts, EN/DE,
  Space/Liquid Glass, all four tabs, Reset, Escape and close. Mobile controls
  stay in bounds and closing restores the captured page offset. No installed
  Android or full app-suite claim is made for this website-only change.
- Dedicated website deployment `dpl_6pQqZ85KezLJqDhPS5d5t4V6k41V` is READY
  at `https://mylifegraph-website.vercel.app/`. Dry run includes only public
  website assets and its Vercel config. The live invitation is visible.
  Flutter Settings changes remain local; no app, VPS or database rollout.

### Settings product website link (local candidate)

- Task base `b000f1fb7b91e7f625ad3473a4002af4a93c4b9b`, branch
  `codex/settings-website-link`. Six Settings widget tests pass, including
  exact public URL/external launch, guest access, false result and platform
  exception. Targeted Dart analysis, documentation consistency and whitespace
  checks pass. The existing URL launcher is declared directly without a
  package version change.
- Captured-base affected verification cannot start because Bash is absent
  from this PowerShell PATH. No full-suite, installed-browser/Android or new
  production deployment claim is made for this small local addition.

### Consolidated release preparation (2026-09-25)

- Task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; accumulated work is
  on `codex/checkin-reminders-history-focus`, PR #26. Initial full CI run
  `36189081853` passed source/docs, backend and web build. It found stale
  migration head/count/digest assertions, a notification fixture with creation
  after its update, pre-shortening reminder copy expectations and the retired
  Today heading in one browser journey (seven others passed). These tests
  are corrected without weakening authority or changing product behavior.
- The two focused Flutter copy tests and local documentation consistency pass.
  Full CI is being repeated; this entry is not release or all-tests-pass evidence.
  Follow-up run `36190215655` passed all 649 pgTAP assertions, then exposed
  the same stale migration identity in the PG17 source-restore fixture guard.
  Its exact head/count expectation is updated; restore assertions stay intact.
  That run also passed 1,378 Flutter tests, Android JVM/lint, 1,959 backend
  tests (two explicit skips) and all eight browser journeys. Final aggregate
  success still requires the corrected restore guard's complete rerun.
  Final candidate checks and the tagged deployment handoff are tracked on
  [PR #26](https://github.com/MyLifeGraph/MyLifeGraph/pull/26); do not infer
  installed-device results from those automated gates.
- Website motion now removes scroll rotation, retains hover tilt and floats on
  an eight-second loop only while visible. Reduced motion keeps it static.
  Production `dpl_AUYdoDZbDgr1WyzU31DXkLPQGj1g` is READY. Live browser confirms
  the loop, no phone scroll animation and the offscreen pause. No app rollout yet.
- Local affected verification cannot launch Bash in this PowerShell environment;
  hosted Linux CI is the full-release gate. Linux golden baselines stay unchanged.
- Production Supabase `oscrunlndfrecjilojja` initially had 77 migrations through
  `20260915182801`; dry-run listed exactly the two September 25 additions.
  Both were applied through CLI `db push --skip-vault` on 2026-09-25 after
  successful pgTAP assertions. No reset, seed or Vault mutation was performed.
  Post-apply dry-run is empty; attestation is 79 migrations, head
  `20260925164043_reversible_notification_and_focus_correction.sql`, digest
  `9e39cab2679601e92a6579248f934015361588bfab0c1785efde26a73bb0d00a`.
  All six affected RPC/helper signatures are service-only (anon/authenticated
  denied); the correction ledger has forced RLS and no direct service insert
  or authenticated read. The existing public API remains HTTP 200 healthy/ready.
  Its strict release-helper comparison now detects the newer database head
  until API promotion. This is not evidence of the new API/client rollout.

### Product phone motion polish

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`. Eight website
  tests, docs consistency and whitespace checks passed. Local browser confirmed
  the visibility-triggered 4.8-second wrapper animation and six-degree hover
  rotation while the phone retained its separate scroll transform. Presentation
  inspected on desktop; reduced-motion rules covered structurally.
- Vercel `dpl_3nUVXKbP6qX91xftA1N1B2GSt39K` reached READY on 2026-09-25,
  with ten allowlisted public/config files. Public alias loaded the new motion
  module and wrapper. No copy/theme redesign, app rollout, database changes or
  Git promotion. Full-repository verification limitations below remain.

### Website scroll-linked product scene

- Task base remains `83f2de0e216e1835bb7d8997682a9d1b7bd06089`. Replaced the
  walkthrough player and its assets with a CSS-3D phone in the hero. The previous
  clip was moved to a recoverable local temporary folder, outside the upload.
  No app, database or VPS changes; no Git push/main update.
- Seven website tests and docs consistency passed; whitespace check passed.
  Browser inspected English desktop at 1280px, German Light at 390px and Space
  at 320px. No horizontal document overflow. Scroll changed the phone's computed
  3D transform. Reduced-motion and unsupported-timeline fallbacks were inspected
  in CSS/tested structurally, not claimed as installed-device evidence.
- Production deployment `dpl_FbnQ76xk8hFtSEqBiXfMM6SsTswm` reached READY on
  2026-09-25. Nine allowlisted public/config files, no media assets. Live
  `https://mylifegraph-website.vercel.app/` rendered the phone, exposed its scroll
  timeline, contained no video player and had no captured console errors.
  This scoped check does not replace the full-repository gate described below.

### Previous website appearance and walkthrough verification (superseded clip)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; edits limited
  to the website and its documentation. Seven website Node tests passed,
  JavaScript syntax check passed, docs consistency and whitespace checks passed.
  This is not a new full-repository verification result; the existing Windows
  `setsid` limitation described below remains.
- Browser checks covered all four appearances, menu selection/dismissal,
  preference retention on reload, English/German, desktop sidebar and mobile
  bottom tabs, and responsive Planner/Insights views. Liquid Glass is the fresh
  default. Synthetic data stays in memory; only language/appearance persist.
- Eight-second H.264 walkthrough (184245 bytes) uses only synthetic demo
  screenshots, with no audio or autoplay. Live browser playback reached its
  eight-second end without a media error. Video section inspected at 390px and
  1280px; console error log was empty.
- Vercel deployment `dpl_8yZauqg41FSrXgWa9aod9PSGyw77` reached READY on
  2026-09-25 at `https://mylifegraph-website.vercel.app/`. Dry-run allowlist and
  upload contained ten public/config files only. Live HTML and video returned
  HTTP 200, video MIME was `video/mp4`, and CSP retained `connect-src 'none'`,
  `form-action 'none'` with `media-src 'self'`. No app deployment, database/VPS
  mutation, Git push or main update was performed.

### Product website and restored check-in order

- Task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; existing dirty work
  preserved. Today section tests: 33 passed, including metric-before-buttons
  geometry. Flutter analysis passed; local frontend restarted. No app rollout.
- Website: five Node tests passed (translation coverage, matching demo shapes,
  bounded chart values, no product connection, local assets/CTA allowlist).
  Local browser exercised toggle/undo, both metrics, empty Sunday, both scripted
  replies, reset/reload language behavior and keyboard tab navigation. EN/DE
  layouts inspected, including 320px and 1280px. Narrow document width matched
  the viewport after clipping decorative light overflow.
- Dedicated Vercel Production deployment `dpl_5pEVNrbn9xBp1Qyv9db3YGguURft`
  reached READY on 2026-09-25. Public alias:
  `https://mylifegraph-website.vercel.app/`. Only six website/config files were
  uploaded. Public HTML/assets returned 200; final HTTP CSP explicitly contains
  `connect-src 'none'` and `form-action 'none'`. Live demo rendered and operated
  without authentication or console errors. Existing Flutter Vercel project,
  VPS and Supabase were not changed. No Git push or main update.
- Docs consistency and whitespace checks passed. The affected selector was
  attempted against the task base; after resolving Git Bash on PATH it selected
  full verification because of the broader existing dirty checkout and new
  website paths. The source gate reported missing `setsid` on this Windows
  host. This is not a full-suite pass; no database reset or migration was run.

### Immediate Today feedback and visible last check-in (local candidate)

- Same base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; no remote changes.
- Today command/section tests: 46 passed; Today page tests: 16 passed. Covers
  provisional Task/Habit state before a delayed response, failure rollback,
  write locks, committed refresh failure, reload-only retry, disposal and direct
  dated check-in values. Older streak-copy assertions were aligned with the
  already implemented compact labels; no product wording was reverted.
- Flutter analysis passed. Local preview restarted and Today visually checked:
  saved values appear immediately under Last check-in with the historical date.
  Existing settings such as theme selection already update optimistically;
  permission/consent and other server-sensitive settings remain confirmed flows.
- These checks do not prove a full-suite pass, faster server response, live
  deployment or installed-device behavior.

### Skillset defaults and full-width Compare heading (local candidate)

- Same base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; no remote changes.
- 62 tests passed across Skillset preferences/card and Insights load states;
  Flutter analysis, docs, visual and whitespace checks passed. Default selection
  includes all eleven dimensions; saved/empty selections and owner isolation
  remain covered. Compare heading spans the card above the description/value row.
- Local preview restarted. No full-suite or installed-device claim.

### Compare value layout across all windows (local candidate)

- Same base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; presentation only.
- All 47 Insights load-state tests and Flutter analysis passed. New checks cover
  the ready correlation badge at 7/14/30/90 days, 360px and normal/200% text.
  Values use the same compact side-by-side header as insufficient-data states;
  large text remains stacked. No calculation, wording or data contract changed.
- No push, migration or installed-APK claim. Prior unrelated work remains intact.

### Compact copy and shared header islands (local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; prior work
  preserved. Presentation only; no remote changes or account mutations.
- 127 focused Flutter tests passed across Personal Learning, notification
  delivery, calendar import, dashboard sections, header navigation, Insights
  load states and Settings. Includes explicit banner consent, all four theme
  islands at narrow widths/large text, and compact sparse Compare geometry.
- Flutter analysis passed. Copy expectations were updated without removing
  consent coverage. Personal study pattern wording remains unchanged.
- Local preview inspected at 390px: sparse Compare status appears alongside
  its explanation and action. Earlier unrelated golden differences remain;
  this is not a full-suite, installed-APK or deployment claim.

### Frameless island controls and right-aligned streak (local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; no remote changes.
- 51 focused Flutter tests passed (`app_page_navigation`, `dashboard_sections`,
  `liquid_glass`). Island icons share a surface without individual sheen tiles;
  circular feedback/focus and touch targets remain. Streak tests check the 8px
  gap before Info, long counts and large text at narrow widths. An intermediate
  long-count overflow was corrected before this passing run.
- Flutter analysis and visual source gate passed. Local preview restarted.
  No full-suite, new APK or deployment claim; earlier unrelated golden
  differences and prepared backend migrations are unchanged.

### Glass timeline contrast and header island (local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; existing work
  preserved. This slice changes presentation only, with no remote/data changes.
- 58 focused Flutter tests passed across `liquid_glass`, `app_schedule_day_card`,
  `app_page_navigation` and `dashboard_sections`. Includes translucent timeline
  side accents, retained touch targets, narrow/large-text headers and streaks.
- `flutter analyze --no-pub`, `verify:docs`, `verify:visual` and
  `git diff --check` passed. No full-suite or installed-device pass is claimed;
  previously recorded unrelated golden differences remain outside this slice.

### Anchored help and compact streak follow-up (local candidate)

- Same base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; no remote changes.
- Four focused Flutter suites passed all 64 tests: `app_haptics`,
  `dashboard_sections`, `daily_capture_controls`, and `coach_page`.
  Help is anchored without a Close button, outside tap dismisses it, and
  system Back closes provider help without switching the provider. Streak
  layout retains narrow/large-text checks. The larger number follows its title.
- `flutter analyze --no-pub`, `verify:docs`, `verify:visual`, and
  `git diff --check` passed. The previously documented six unrelated component
  pixel-baseline differences were not rebaselined or claimed fixed.
- Local Flutter preview restarted; no account data or backend behavior changed.

### Compact information and local haptics (local candidate)

- Task base remains `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; prior dirty
  work is preserved. No commit, push, migration or remote configuration change.
- Four focused Flutter suites passed: 50 tests (`app_haptics`,
  `dashboard_sections`, `daily_capture_controls`, `settings_page`). Covers
  default/persisted opt-out, no startup/desktop pulse, throttling, unavailable
  hardware, long-press help alongside normal actions, settings persistence and
  0/1/3650-day streaks at 320px with normal/200% type.
- `flutter analyze --no-pub`, documentation (18 tests), visual source contract
  and diff-whitespace checks passed. Additional app-bootstrap, accessibility
  and visual-system run: 27 tests passed, six component-reference pixel goldens
  differed. These fixtures do not render the newly changed info, streak, haptics
  or Settings components; their baseline PNGs were not overwritten to mask the
  broader checkout/rendering difference. This is not an all-green full suite.
- Restarted the existing cloud-account local Flutter preview and inspected Today
  at 360px: count and heading share one line, info remains accessible. No real
  account data was changed. Native vibration still requires a device check.

### Reversible flows and watch sleep (local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; earlier dirty
  work is preserved. No push, remote migration, account mutation or deployment.
- `flutter analyze --no-pub`: passed. Eleven focused Flutter suites: 186 passed
  (reversible flows, Morning/Evening, notification lifecycle/data/page, deadline
  plans, Focus controller/page/v2 data source, Health Connect). Added checks cover
  discard protection, explicit watch acceptance/manual override, consent gating,
  retry identity, dismissed restore and separate Plan-again preview identity.
- Five focused Python suites: 64 passed (Focus service/API, notification
  models/service/API). Changed Python files pass Ruff. `verify:docs` (18 tests),
  `verify:visual` and `git diff --check` passed.
- Initial two Flutter failures were old copy expectations; adjusted to current
  wording without dropping assertions. New test fixtures were corrected to use
  strict datetime values and a distinct new plan identity.
- The final Morning-only rerun passed all 10 tests, including saved-value
  protection and watch sleep at 320px/200% text. That extra viewport check found
  an action-row overflow, fixed with a responsive second row for `Use times`.
- Migration `20260925164043_reversible_notification_and_focus_correction.sql`
  and `supabase/tests/reversible_flows_test.sql` are prepared, not executed:
  Docker is unavailable locally. SQL runtime, security/concurrency and hosted
  migration readiness remain unverified; source tests are not database evidence.
- Android `:app:compileDebugKotlin --offline` could not configure under installed
  Java 25 (`25.0.2`). Native Health Connect device behavior/build remain unverified.
  No SDK/dependency replacement was made. No claim of full-suite or live success.

### Focused UI clarity polish (2026-09-25, local candidate)

- Task base: `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; the pre-existing
  mixed working tree is retained. This slice changes Flutter presentation only.
- `flutter analyze --no-pub`: passed. Focused suites for Today sections/page,
  Inbox, Exam Health widgets, Skillset, Insights load states, Liquid Glass and
  shared schedule cards: 123 passed. The subsequent Insights (including the
  longer-window action) and Planner run: 111 passed; these runs overlap.
- Tests cover retained navigation, grouped warning details, visible stale-source
  warnings, missing values, collapsed latest values, 320px/large text and semantic
  glass boundaries. Initial test expectations for the old Today order/always-open
  values were updated to the intended presentation, not by removing assertions.
- Docs and visual source gates passed. No database/backend changes, remote
  deployment, new APK, full-suite or installed-Android acceptance is claimed.
- The existing local cloud frontend was restarted for a read-only browser review;
  no account records or remote settings were modified.

### Liquid Glass background depth (2026-09-25, local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; only shared
  optical paint and material opacity changed, preserving the dirty worktree.
- **45 focused Flutter tests passed** across Liquid Glass, accessibility,
  backdrop and shell; Flutter analysis has no issues. Contrast tests include
  both background light pools composited together, including unframed text.
  The first contrast check exposed excessive light intensity; reduced light
  alpha restored the 4.5:1 requirement without weakening the check.
- Docs/visual guards and diff hygiene pass. Local guest Today and Quick actions
  were visually checked in the browser after Flutter restart. No new filters,
  animations, dependencies, deployment or installed-device performance claim.

### Liquid Glass tonal refinement (2026-09-25, local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; palette and
  optical paint only. Earlier working-tree work is preserved; no deployment.
- **52 focused Flutter tests passed** (`liquid_glass`, theme accessibility,
  theme persistence, Settings and main shell); Flutter analysis has no issues.
  Contrast, 320px/200% layout, high-contrast fallback and single-navigation-blur
  checks remain green. A new test bounds content luminance and verifies that
  lighting is concentrated at the edges instead of washing out the center.
- Documentation and visual source gates pass. Browser inspection uses local
  guest data: darker surfaces, muted champagne status colors and the appearance
  dialog were checked at 390px. No Android performance or release claim.

### Liquid Glass appearance (2026-09-25, local candidate)

- Same task base `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; remains uncommitted,
  with the earlier check-in work preserved. No push or live deployment.
- **93 focused Flutter tests passed** across appearance persistence/settings,
  material contrast, shared surfaces, backdrop, navigation and shell. Checks
  include Glass surface geometry versus Dark, opaque page backing, 320px/200%
  text, accessible appearance selection, a single navigation blur at mobile
  and desktop widths, and the opaque/no-blur High Contrast fallback.
- Flutter analysis, docs/visual source checks and diff hygiene pass. The source
  gate allows gradient definitions only in the named Liquid Glass theme owner.
- Dark reference images and the live local Dark view were inspected; new Glass
  mobile/desktop component renders were reviewed. Local Windows review PNGs are
  under ignored `.tools/visual-review/`, not cross-platform golden baselines.
  Existing Dark/Light/Space golden files were not changed; their known Windows
  platform differences remain excluded from this focused test run.
- Browser review uses local guest data only: appearance selection survives a
  Flutter restart/reload; Today, Settings and its appearance dialog were checked
  at 390px. This is not an Android frame-time benchmark or release claim.

### Check-in reminders, manual backfill and Focus checklist (2026-09-25, local candidate)

- Task base: `83f2de0e216e1835bb7d8997682a9d1b7bd06089`; uncommitted candidate on
  `codex/checkin-reminders-history-focus`. No push, release or live migration.
- Final focused Flutter run: **219 passed** across Focus, Morning, Evening,
  voice review, Capture date picker, push, Planner, Deadline plans and guest
  widget flows. Covers seven-day date bounds, confirmation, historical saves,
  no invented historical sleep clocks, explicit voice clock replacement over
  saved values. Its per-item ritual coverage was superseded by the follow-up below.
- Follow-up: Focus preparation is now a passive reminder list with one
  `Ready & start` confirmation. All **23 Focus page tests passed**, including
  absence of per-item controls, cancel without starting, single confirmation,
  and same-row actions at 360px. This is local widget evidence only.
- Focused backend: **226 passed** across reminder rules, push, Capture draft,
  Planner service and Today overview. Includes default-off check-in categories,
  quiet hours/window/dedupe/cap behavior, explicit clocks and legacy push retry
  payload shape. Changed Python files pass Ruff; Flutter analysis is clean;
  documentation consistency and `git diff --check` pass.
- Captured-base `verify:affected` selects Full. The Windows run is **not a
  passing release gate**: the source harness lacks `setsid`, its default Python
  lacks Ruff, and six existing Linux reference goldens differ under Windows.
  The additional guest expectation incorrectly linked tonight's Evening plan
  to the night ending today; it was corrected to expect no such source link and
  passes in the final focused run. Golden baselines were not changed.
- New rollback-only `checkin_push_reminders_test.sql` covers consent, private
  execution, complete settings, old-client preservation, bucket isolation,
  date dedupe and a Capture saved between reservation and dispatch. It is
  **not executed here**: no local Docker/WSL database runtime is installed.
- Native `PushReceiptTest` gains exact Morning/Evening route checks. Gradle
  stops before tests with the installed Java `25.0.2`; the repository requires
  Java 21. No native pass, installed-device delivery or migration execution is
  claimed. Before rollout, run database/native/Linux gates, apply
  `20260925104758_checkin_push_reminders.sql`, deploy API, and build the APK.
- The reported intermittent voice extraction issue was not reproduced from
  an actual transcript. Explicit-clock formats and saved-value replacement are
  now regression-covered; model extraction still requires the user's review.

### Navigation overlap and Settings return regression (2026-09-17)

- Task base: `c7344f84bad036a7a769c5dadacc26ea0e6cfeb5`.
- Before the fix, new widget regressions reproduced a Planner title doubling
  its height during Settings push and a spurious Back control on the covered
  Coach page. The incoming root transition also lacked a covering surface.
- After the fix, 38 focused Flutter tests passed across route-local Back,
  root transition direction/surface, shell layout and swipe guards. No golden
  baselines, content, provider, API or database contracts were changed.
- These are local widget checks, not installed-APK or new hosted CI evidence.
  Fresh candidate CI and main promotion remain separate gates.
- Targeted analysis, documentation and visual source gates passed. The affected
  selector requests Full for the shared navigation change. Its local Windows
  run encountered missing `setsid` in the Linux-oriented source harness and was
  stopped; complete verification must run on the hosted Linux candidate.

### Documentation and complete release-candidate checks (2026-09-16)

- Candidate base: `7351a41e467195b9ac73b2c50507114c1d9a827e`, working branch
  `fix/coach-german-completion`. This section supersedes older local “not yet
  checked” results below, not their dated observations.
- Full `verify:fast` passed on a separate Linux checkout with the pinned backend
  requirements: source gates, Flutter analysis, **1,325 Flutter tests**, and
  **1,949 Python tests** with two explicit opt-in provider/image tests skipped.
  No golden baselines, tolerances, safety assertions or production UI were
  changed to obtain a pass. Windows golden differences did not reproduce on Linux.
- Initial full checks identified two Dart lint issues and one outdated guest
  Settings label expectation after intentional removal of duplicate Coach settings.
  Those were corrected. A stale PG17 restore-inventory expectation was updated
  to the exact 77-file migration chain; its role/grant/replay assertions remain.
- The complete isolated PostgreSQL 15 and 17 harnesses each passed all **620
  assertions across 30 pgTAP files**, plus transition/concurrency checks. PG17
  additionally passed full database restore and deletion replay. The existing VM
  database history remained unchanged; no reset or normal-stack SQL was applied.
- `verify:web` completed. The documentation gate passed all 18 checker tests,
  route/link/contract synchronization and source hygiene. Auth presentation did
  not change Study Setup/Intake contracts; those owners remain accurate.
- Normal VM database history is older than this candidate, and that VM has no
  pinned Android SDK. Full browser E2E and Android JVM/lint therefore remain
  required fresh GitHub CI gates before promotion, not claimed local passes.
- Actual Pilot CLI history now contains **77 migrations**, latest
  `20260915182801`, including German completion `20260915145741`.
  After explicit approval, a fresh target-bound dry-run selected only the
  Gemini model-selection migration, and the same CLI push applied it without
  roles, seeds or Vault changes. Post-apply definitions exactly match the three
  reviewed replacements; OIDs, owners, ACLs, security-definer flags and function
  configuration are unchanged. Security advisors report only the pre-existing
  disabled leaked-password-protection warning, not a new database finding.
- Current feature/service orientation: `docs/development-handoff.md`; exact
  external release and installed-device acceptance must be verified separately.
- First complete GitHub run `35032667191` passed source/docs, full Flutter and
  Android JVM/lint, backend, web build and fresh migrations/pgTAP. Seven of eight
  browser journeys passed; Exam Outlook still tried the mobile-only Planning
  switch at the fixed desktop viewport. The test now asserts the intended
  desktop layout and retains all Outlook, replan and unchanged-data assertions.
  Revised candidate `8ffc7e78e594d782ff36c0ff40a222a3ee19f3db` passed all seven
  required checks in GitHub run `35033612641` (attempt 2), including all eight
  browser journeys and the complete Android gate. The first attempt's database
  image pull hit registry rate limiting before tests; the rerun passed without
  changing tests or SQL.
- Correct-project Vercel Preview `dpl_2PffQrjmLgvzFRUArTo358aNn55M` reached READY
  for that exact candidate. An earlier automatic blocked status came from the
  other team/project, which was not modified.
- This final documentation-only evidence update requires its own green merge
  checks. Main/VPS/Vercel production and signed APK identities must be checked
  against the published GitHub release and live health before claiming rollout;
  the candidate checks and Cloud SQL observation alone do not prove deployment.

### Shell direction and documentation reconciliation (2026-09-15)

- Based on `7351a41e467195b9ac73b2c50507114c1d9a827e`, still local and
  uncommitted on `fix/coach-german-completion`; existing work preserved.
- 26 focused Flutter tests passed across shell direction, swipe recognizers and
  MainShell. Real ShellRoute tests inspect opposite slide offsets for all
  adjacent forward/reverse transitions by button and touch, plus auxiliary
  push/back and reduced motion. Targeted static analysis passed.
- Documentation reconciliation compares the current working-tree changes with
  that last released base, not an assumed last commit by a particular author.
  The service/change index is `docs/development-handoff.md`; the product guide,
  architecture, Flutter/API/Speech and VPS/local/Auth owners are aligned.
  Provider catalogs do not prove live model/key availability; historic bootstrap
  and migration descriptions are retained as history, not repeated instructions.
- Earlier local release handoff records PR #23 merged, RC8 tag
  `v0.1.0-pilot.1-rc.8`, APK versionCode `10000082`, successful tag/main APK runs
  `34979625361` / `34979621198`, Vercel READY deployment
  `dpl_4xUqofgy4NR7Xa4xJ8jPhtm4VLZS`, and VPS RC8 promotion. Those prior
  observations are consolidated here, not newly remotely checked in this task.
  The subsequent Pilot German-completion SQL observation is recorded below;
  Gemini model-selection SQL and current code changes are not claimed deployed.
- No new push, PR, merge, release, cloud configuration, VPS action or SQL apply.
- Final documentation gate passed 18 tests and consistency across 56 Markdown
  files/93 routes; the visual source gate and diff hygiene also passed.

### Connected Evening detail and selection feedback (2026-09-15)

- Color-only follow-up (2026-09-16): all 10 shared Capture widget tests passed,
  including selected header tint, primary-text chevron, distinct expanded input
  surface, retained text and two-step disclosure. No layout or save changes.

- Two-step disclosure follow-up: all 26 shared-control/Evening tests passed.
  First selection stays collapsed; re-tapping opens/closes, changing sources
  closes the detail, and typed text/selection/save behavior remain intact.
  Existing narrow-screen, large-text and reduced-motion cases pass.

- Follow-up: 26 shared-control/Evening widget tests passed after removing nested
  frames. They also check matching header/input width, an external Info action,
  borderless blocker input, retained text and unchanged save behavior.

- Same base `7351a41e467195b9ac73b2c50507114c1d9a827e`, no publication.
- 34 focused Flutter tests passed: shared Capture controls, Evening and Morning.
  Added tests cover neutral rating hover in dark/light/Space, single selection,
  two-pixel keyboard-focus borders, retained inline text and shared-card ancestry
  at 320 px/200% text. Existing save/retry/tooltip behavior remains covered.
- A new reduced-motion regression exposed Flutter's zero-duration AnimatedSize
  layout assertion. Reduced motion now omits that wrapper entirely and passes.
- No backend, persistence, validation or wire-shape changes.
- Targeted analysis, docs consistency (18 tests), visual source gate and diff
  hygiene passed. No installed-device or production deployment claim.

### Inline stress detail and explicit Past ranges (2026-09-15)

- Same base `7351a41e467195b9ac73b2c50507114c1d9a827e`; prior work retained.
- Evening and period-comparison suites pass all 28 tests. They verify hidden
  unselected blocker, placement between each selected source and the next option,
  preserved text/save, exact adjacent 7/14-day labels and non-overlapping windows,
  and Monday–today against the full previous week, including future-value gaps.
  Period controls remain covered at 320/1280 px and normal/doubled text.
- Rolling arithmetic was already correct and is unchanged; labels now identify
  the N-day periods and Weekdays' current legend stops today. No write payload,
  persistence, backend, correlation formula or remote deployment changes.
- Targeted Flutter analysis passed for all five affected code/test files.
  Documentation gate passed 18 tests and consistency checks; diff hygiene passed.

### Evening context, speech picker, provider isolation and Past comparison (2026-09-15)

- Task base remains `7351a41e467195b9ac73b2c50507114c1d9a827e` on
  `fix/coach-german-completion`; prior uncommitted work is retained.
- Targeted Flutter analysis passed. Nine relevant suites passed 150 tests:
  period comparison, Evening, speech settings, Coach controller/repository/page,
  Insights load states and both Settings suites. Coverage includes narrow/large
  text, reopened Android safe-inset model rows and persisted selection, equal
  choice sizes, retained blocker text, stale-provider budget refresh, rolling/
  weekday/date-boundary comparisons, missing values and trailing summaries.
- Focused Python tests passed 109 cases across Skillset observations, Personal
  Patterns, Coach agent service and agent API. Rejected Gemini selections no
  longer probe a base Codex provider; exhausted Standard provider budgets do not
  become Gemini's 5-turn allowance. Account-wide quota policy is unchanged.
- Initial UI failures identified the English date-locale initialization and
  large-text day-label overflow, both corrected. Existing tab-order and fake
  provider-response fixtures were aligned with the new tab/identity validation;
  no production safety assertion was relaxed.
- Docs (18 tests plus consistency), visual contract and diff hygiene passed.
  This is targeted evidence, not a full suite, live Gemini call, installed APK
  acceptance, remote deployment or ten-user load test. New non-Focus-day sleep
  duration coverage requires API rollout but no database migration. Prior
  Gemini model/language migrations remain separate uncommitted work.

### Gemini model selection and bounded error classification (2026-09-15)

- Task base `7351a41e467195b9ac73b2c50507114c1d9a827e`, uncommitted on
  `fix/coach-german-completion`; earlier UI/SQL work is preserved.
- 100 focused Python tests passed (cloud BYOK adapter, Coach API and service).
  67 focused Flutter tests passed (credentials, repository, controller, page),
  including the dropdown at normal and enlarged mobile text, exact selected-model
  headers, persisted account-scoped choice, old-server rejection and new retry ID.
- 68 focused SQL assertions passed in a separate PG17 RAM-only, networkless
  container on the own VM, using synthetic fixtures and the existing migration
  harness. The new exact 3.7 allowlist preserves 3.6/3.8 validation; Coach replay,
  operator budgets, role guards and migration attestation pass. The test container
  was removed; no normal database or Cloud migration was changed.
- The local proxy test, documentation gate, focused Flutter analysis, Ruff
  diagnostic and `git diff --check` passed. The Cloud frontend/proxy were restarted
  through the existing launcher; loopback 7357 returned HTTP 200. No full affected
  gate or installed-device/provider-success claim is made. Supabase changelog Markdown
  was unreadable through the web tool; official function/security guidance and
  existing drift-guarded migration contracts were reviewed instead.
- Authorized synthetic Google calls with the Desktop key returned HTTP 400 for
  3.6, 3.7 and 3.8. The inspected 3.8 response specifically says API_KEY_INVALID;
  no key or personal Cloud content was printed or copied to the repo. This is not
  proof that the key used by earlier successful app requests is the same key.
  A successful real-model comparison remains blocked on a valid supplied key.
- No push, VPS deployment, remote migration or signed APK publication is claimed.
  Apply the migration and deploy the API/client before selecting 3.7; older
  clients cannot parse newly stored 3.7 history. Ultra Quick extraction is unchanged.

### Coach narrow header and Gemini diagnosis (2026-09-15)

- All 17 Coach page tests passed with remaining turns under the composer model
  instead of in the header, including narrow/enlarged-text coverage.
- Documentation, visual-contract and diff checks passed; restarted local
  frontend returned HTTP 200. No provider, backend or deployment was changed.
- Read-only Gemini diagnosis found a generic `local Coach provider failed`
  fallback shared by cloud-provider errors. The bounded accessible API logs
  did not expose the reported upstream error. Full journal inspection requires
  interactive OPS sudo; exact Google failure and a live BYOK turn are unverified.

### Minimal manual capture headers (2026-09-15)

- All 32 Morning, Evening and voice-review widget tests passed after removing
  manual introductory subtitles. Review/update guidance is retained.
- Documentation and visual-contract gates plus `git diff --check` passed.
  Only presentation changed; local frontend restarted, no remote deployment.

### Compact Add and Save labels (2026-09-15)

- Four Planner reference layouts passed; phone assertions cover the Add pill,
  gap, matching center and height against Days/List.
- All 42 tests across Morning, Evening, voice review and app widget suites passed
  with final `Save` labels. Only label finders changed, not behavioral assertions.
- Documentation, visual-contract and diff-whitespace checks passed. No release
  or backend changes; local frontend restarted on the same task base.

### Planner header and Today status polish (2026-09-15)

- On the uncommitted `7351a41` base, all four Planner reference-layout tests
  passed with outlined Add and import beside Refresh. All 27 dashboard-section
  tests passed with distinct pending/saved check-in colors and unchanged copy.
- This supersedes the circular Planner Plus styling below; no backend,
  scheduling, capture persistence or release was changed.
- Documentation and visual-contract gates plus `git diff --check` passed.
  Restarted local frontend returned HTTP 200 on port 7357.

### Historical Desktop Planner restoration and phone Add polish (2026-09-15)

- Read `593ea22` before restoring only the existing desktop layout boundary:
  calendar/Add/preferences left, bounded summaries right, no view split.
- All 66 Planner page tests passed after the desktop restoration. After the
  phone-only circle Plus/full-width Add styling, all four reference layouts
  passed, including assertions for the phone button shape/color/width and
  desktop geometry, plus unchanged tablet and large-text behavior.
- No data, planning command, backend or deployment change is part of this work.

### Revised Auth and unbounded Planner day (2026-09-15)

- The user replaced email disclosure with directly visible fields and requested
  a standalone Planner toggle, small calendar Plus and full-page day scrolling.
- 96 focused Flutter tests passed across Auth recovery, Planner page, day-frame
  and view-retention suites. Day checks cover 0/1/4/6 appointments at phone,
  desktop and 320px/200% text, no nested day scroller and the final item action.
- Docs/visual guards and whitespace checks passed. No APK publication or
  installed-device visual acceptance is claimed.

### Compact Auth and Planner header follow-up (2026-09-15)

- Auth/recovery, pilot participation and app widget checks passed 41 tests.
  Mobile 360×640 shows email, Google and permitted guest entry points without
  scrolling in either mode; expanding/collapsing retains the email draft.
  Existing CAPTCHA, recovery, consent and guest-flow checks remain green.
- Planner page/creation checks passed 68 tests. After increasing the stable day
  viewport, all four reference-layout cases (including 320px/200% text) passed.
- Docs and visual guards and `git diff --check` passed. No hosted Auth changes,
  new APK, deployment or installed-device acceptance are claimed.

### Speech-sheet Android inset regression (2026-09-15)

- `speech_settings_test.dart` passed 9 tests, including nested app navigation,
  a 48px Android bottom inset and normal/200% text. Server help and the full
  Parakeet row remain above the inset, with download reachable after scrolling.
  This is widget evidence, not an installed-APK acceptance or new release.

### Local Planner/navigation follow-up (2026-09-15)

- On the dirty working branch based at `7351a41`, the focused Flutter run of
  `planner_page_test.dart`, `planner_task_controls_test.dart`,
  `main_shell_test.dart` and `shell_swipe_region_test.dart` passed 91 tests.
- Coverage includes compact creation in both views, all existing creation and
  stale-state guards, 320px/large text, upward navigation/Plus intent, unchanged
  content scrolling, nested horizontal scrollers, root/capability routing and
  focused text-editing protection. Existing tests now open the Add menu instead
  of assuming five permanently visible creation buttons.
- Docs consistency (18 tests), visual contract and `git diff --check` passed.
  No full-app suite, installed-device acceptance or publication is claimed.

### German Coach completion and immediate speaking guides — 2026-09-15

- After the user's explicit Cloud approval, CLI applied only
  `20260915145741_coach_language_completion.sql` to Pilot. Live postcheck shows
  76 migrations with digest
  `eccbd6e43a11c121187d6858d713668ab3d0f48aa5696432d1f599f2c11d7fe4`.
  The locked completion function retains OID 50822, postgres ownership, its
  original ACL/search path and backend-only entry access. The German/V4 guard
  is present and the prior 75-migration release prefix still matches exactly.
  Public API health and readiness return HTTP 200 on unchanged RC8, and the
  local frontend returns HTTP 200. Security advisors at error level reported
  no issues. No accounts, messages, pending claims, Vault or roles were changed.
  A real German provider turn remains user acceptance; no new APK or GitHub
  publication was performed.
- Task base: `7351a41e467195b9ac73b2c50507114c1d9a827e`; local fix branch
  `fix/coach-german-completion`, not a published release.
- The unchanged old completion rejected the Python-generated German fingerprint
  with `Coach completion does not match its claim`. A physically isolated,
  network-disabled, RAM-only PG17 test reproduced that failure before the additive
  migration; after it, 64 focused pgTAP assertions passed (language completion,
  terminal replay, operator budgets, BYOK, Gemini and hosted readiness). Unicode/
  escaping, raw saved text, changed-text/language rejection, no duplicate usage,
  and backend-only privileges were checked. The test container was removed.
- All 20 Ultra Quick widget tests pass, including guides before focus, hiding
  while typing, visibility during dictation, and 320px/200% layout. All 72 focused
  Coach language/service/repository Python tests pass. Docs (18) and the visual
  source gate pass. These isolated checks alone do not establish a live provider
  turn or deployment; the separately authorized Cloud evidence is above.
- The local Cloud launcher was restarted and `http://127.0.0.1:7357` returns
  HTTP 200. The migration inventory/PG17 restore expectations now name 76 files
  and head `20260915145741`; owner/role/restore checks remain intact. The full
  restore harness itself was not rerun for this focused task.

### Consolidated publication candidate — 2026-09-15

- Candidate `5cccdf7` passed all seven required CI contexts in run
  `34975964903` attempt 2, including full browser E2E and database restore/replay.
  The final requested UI follow-up removes only the generic Insights/Planner
  header subtitles and updates their focused expectations. Its new head must
  finish the same required CI before the authorized main promotion.
  The two focused Planner/Insights files pass all 109 tests; docs and whitespace
  checks pass. Analysis, scheduling and confirmation semantics are unchanged.

- Task base: `37d86428a311ac803aab919b48a2e339d669e36d`, existing PR #23.
- Full Dart analysis and Python Ruff pass; docs/visual checks pass. The English
  source guard now permits only the explicitly selected German speaking guide;
  the guest shell test follows Inbox's intentional move out of Settings.
- Linux run `34972620552` completed the full Flutter tests before Android steps.
  Its fresh chain applied all migrations; the database failures were the old
  hosted-readiness fixture's head/count/digest. The fixture now expects the
  independently derived 75-entry identity while retaining missing-history,
  privilege, prefix and deletion-guard assertions. The first run's four Planner
  failures were resolved by finding the toggle inside its responsive wrapper.
- Run `34973351727` passed all 603 pgTAP assertions. The subsequent PG17
  restore precondition still named the prior 74-migration head; its expected
  inventory is now 75 / `20260915105930`. Version, role safety, membership,
  owner/ACL-preserving restore and deletion-replay checks remain unchanged.
- Run `34974249091` passed source/docs, Flutter/Android, backend, web and the
  complete database gate. Seven browser journeys passed; the Inbox journey
  proved all lifecycle writes and persistence, but its visible empty-state text
  was absent from Web semantics after reload. The empty panel now has an
  explicit live semantic container; the unchanged browser assertion is retained.
- Windows full verification is not a passing release gate: the source wrapper
  lacks `setsid`; backend collection requires Unix sockets, and Windows runtime
  checks expose POSIX/timezone/dependency differences. Flutter golden images
  also differ from the Linux baseline. Complete Linux PR CI is required before
  promotion; no production migration or release is claimed by these local runs.

### Inbox card navigation and concise login — 2026-09-15

- Task base: `37d86428a311ac803aab919b48a2e339d669e36d`; local candidate only.
- Inbox widget suite: 12 passed, including top-right actions at 320px, card
  navigation without a lifecycle write, and disabled controls not opening a card.
- Auth/recovery widget suite: 25 passed, including 320px/2x text, email, Google,
  CAPTCHA and recovery paths. Targeted Dart analysis: no issues.
- No Auth configuration, backend, migration or hosted deployment changed.

### Compact Inbox presentation — 2026-09-15

- Task base: `37d86428a311ac803aab919b48a2e339d669e36d`; local candidate only.
- Inbox widget suite: 11 passed, including 320px action alignment, compact
  counters, 2x text layouts, confirmed lifecycle updates and stale-action locks.
- Targeted Dart analysis: no issues. Only presentation/copy and corresponding
  test expectations changed; no notification backend or delivery changes.

### English/German Coach and speaking-guide extension — 2026-09-15

- Task base: `37d86428a311ac803aab919b48a2e339d669e36d`; local candidate only.
- Focused backend language, Capture draft, safety, Coach service, API and base
  prompt suites: 241 passed. Includes German pipeline output, deterministic
  safety language, canonical ratings, ambiguous-input rejection and unchanged
  English request fingerprints/prompts.
- Focused Flutter language preference, Coach controller/page/lifecycle/repository,
  Ultra Quick page and proposal suites: 96 passed. Covers persistence, independent
  guide/answer languages, exact retries, cancellation during preference loading,
  old-API rejection without fallback, mandatory review and compact layouts.
- Targeted Dart analysis: no issues. Python Ruff: passed. Documentation checks:
  18 passed; consistency passed. `git diff --check`: passed.
- Local Cloud frontend restarted and loopback HTTP 200 confirmed. No speech-model
  live inference, German live-provider turn or live database test was performed.
  No dependencies, schema, RLS, quotas, Capture Save or Insights calculations changed
  for this language task. No push/deployment was performed. German replies and
  additional extraction aliases require the updated API; the local speaking
  guide is already usable. The earlier Gemini migration remains separate/pending.

### Coach choice and chat navigation follow-up — 2026-09-15

- Task base: `37d86428a311ac803aab919b48a2e339d669e36d`; local changes only.
- Focused Flutter credential, Coach page and speech settings suites: 37 passed.
  Covers profile-isolated provider restoration without persisting web keys,
  Parakeet download visibility/confirmation with a fake native store, bottom-arrow
  navigation and fast history refresh positioning.
- Targeted analysis of the two changed Coach runtime files: no issues.
  Documentation checks: 18 passed; consistency passed.
- No physical-device model download/inference, Cloud migration, VPS deployment,
  push or main update was performed for this follow-up.

### Gemini 3.8 BYOK compatibility candidate — 2026-09-15

- Task base: `37d86428a311ac803aab919b48a2e339d669e36d`.
- Focused backend provider, model compatibility, historical migration-source
  and Coach agent-service checks: 81 passed. Flutter credential/capability and
  provenance checks: 12 passed. Both preserve historical Gemini 3.6 and reject
  requested/reported model mismatches and unapproved model identifiers.
- `20260915105930_coach_gemini_38_flash.sql` is prepared, not applied to Cloud.
  Its pgTAP test is present but not executed here: this laptop has no local
  Docker/Postgres test runtime. Source tests are not SQL execution evidence.
- No live Google-key invocation, push, API deployment or main update occurred.
  Deploy compatible clients, apply/verify the migration, then deploy the API
  before claiming Gemini 3.8 available on the hosted service.

### Planner / local speech / combined blocking candidate — 2026-09-15

- Task base: `3b19ec1b9c75486f2c2b506fbf5a07d6d93fd390`, working branch
  `fix/ultra-quick-check-in-guidance`; no main update or production deployment.
- Local focused Flutter run: 121 tests passed across Planner page, Today page
  and command refresh, dictation, speech settings and Focus protection.
- Dart analysis of `lib` passed. Documentation consistency and visual contract
  checks passed. Existing UI tests were updated to navigate the new Planner
  views and combined rule editor; command, stale/retry and permission assertions
  remain in place.
- Full source wrapper cannot complete on Windows Git Bash (`setsid` unavailable
  in its existing local-stack tests). Linux CI remains the canonical source,
  Android JVM/lint and web build gate for this candidate.
- Native model catalog/source selection, cancellation and persistence are tested
  without device inference. Physical Android download/inference, memory usage,
  recognition quality and live accessibility behavior still require device
  acceptance; no on-device performance or server rollout is claimed here.
- PR #23 initial CI `34920857962` passed source/docs, full backend, all Flutter
  tests and the debug web build. Android compilation found a reserved Kotlin
  word used as a lambda parameter; the follow-up renames it without changing
  behavior. Subsequent Android/E2E results must be checked before promotion.

### App-blocking modes release candidate - 2026-09-15

- Application candidate `e293e176431727a2b1397d4449db0251c4c9309c` on
  `fix/ultra-quick-check-in-guidance` passed all seven jobs in
  [full CI 34912193606](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34912193606):
  source/docs/visual, Flutter and Android JVM/lint, complete FastAPI, web build,
  fresh migrations/pgTAP, and full browser E2E. PR #22's selected checks also pass.
- This supersedes the local native dependency-download limitation below.
  No test or safety guard was weakened for publication. The final follow-up
  changes this verification document only; application code is identical.
- No backend, schema, credentials, or production service change is needed.
  Release APK signing/build and phone acceptance remain separate gates; this
  CI evidence does not claim installed-device schedule enforcement.

### Local app-blocking modes follow-up - 2026-09-15

- Working branch `fix/ultra-quick-check-in-guidance`, base `64ac25a`.
  Existing uncommitted Ultra Quick guidance remains separate from the additive
  Android Focus/weekly/always app-blocking changes. No push or rollout performed.
- Focused Flutter protection/settings/lifecycle and Coach credentials: 29 tests
  pass. New coverage includes legacy defaults, schedule roundtrip/validation,
  weekly selection and always mode at 320px with 100%/200% text. Focus lifecycle,
  emergency timing, essential-app source boundaries and key isolation remain.
  Focused Dart analysis and documentation consistency pass.
- Native tests add weekday/exclusive-end, overnight Sunday rollover, DST-repeat,
  independent-mode/master/essential-app checks and invalid schedule cases.
  They are NOT yet pass evidence: local Gradle cannot finish dependency downloads
  due to repeated TLS `bad_record_mac` failures, including with TLS 1.2.
  A temporary official checksum-verified Java 21 runtime replaced Java 25 only
  for these bounded test processes; no project SDK/dependency version changed,
  certificate verification remained enabled, and no VM/VPS test stack was used.
  Native compilation/tests and installed-device acceptance remain release gates.


### RC6 production rollout — 2026-09-14

This supersedes the pending rollout statements in the earlier candidate entries.

- Application commit `f6d0020fd01b715fb40340c294ef96a961f14dde` passed all seven
  required jobs in [PR CI 34898730896](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34898730896).
  PR #20 was integrated by protected fast-forward; no branch protection was
  changed. The user explicitly waived the additional per-commit confirmation
  for this rollout only. The normal AGENTS.md confirmation rule remains intact.
- Pilot Cloud inspection confirms all 74 migrations, head
  `20260914152145_capture_draft_operations.sql`, ordered identity
  `02c7529e601d482fe6bab53a8513a429c1ff04e43b741bedfec7f4ae9a6f0bef`, and the
  prepared-deletion guard. All 13 new public RPCs are service-role-only; all four
  new private tables have forced RLS and no anon/authenticated SELECT. Existing
  three Auth users/profiles and default-off consent are preserved. The four
  migrations were already installed at the fresh post-main check; no duplicate
  apply was run. Their applying actor/time is not established by migration
  history. Advisors report only the existing leaked-password-protection warning.
- The additional private pre-rollout dump passed a separate RAM-only PG17
  restore. It is a point-in-time safety copy, not a supported production
  recovery/reopening or external deletion-journal replay procedure.
- Immutable VPS tag `v0.1.0-pilot.1-rc.6` is promoted. Public `/v1/health`
  reports the exact application commit/tag and `/v1/ready` reports the expected
  74-migration identity; the fixed project check confirms API and Coach ready.
  The previous release is retained. The original dirty development checkout,
  unrelated users/services, firewall, signing key and database data were preserved.
- The existing FCM-only sender is enabled through `PUSH_DELIVERY_ENABLED=true`
  in `/etc/mylifegraph/api.env`; API restart and readiness passed. Firebase
  remains Spark without linked billing. Individual consent remains off until
  the user opts in. Device delivery is not established by server readiness.
- Vercel production deployment `dpl_D19c8KYpiFh4R4qcue2wZzCJmXky` is READY;
  the served application at the production alias contains the exact
  `main-f6d0020fd01b715fb40340c294ef96a961f14dde` release tag.
- Automatic Main APK run `34900331003` and tagged APK run `34900388470` both
  passed. [Published RC6](https://github.com/MyLifeGraph/MyLifeGraph/releases/tag/v0.1.0-pilot.1-rc.6)
  contains the signed APK (versionCode `10000068`), SHA256SUMS, public signer/source
  metadata and inspected source SBOM. APK SHA256 is
  `6ac6f927a50e68263e228ee030ae482ae19d8bb5d56423f2a3a0cdd380fe7458`;
  signer SHA256 is
  `9c06793b9a5841527fd43289c338d6f23cfcc60eb471cc7fcb189a12c24de691`.
  Remote uploaded asset digests were verified before publication. Private signing
  values remain in the protected GitHub `pilot-release` environment; backend
  sender credentials remain exclusively in the protected VPS API environment.
- Microphone, Google callback, Health Connect source availability, installed APK
  update and closed-app push on the actual phone still require device acceptance.
  This verification-only follow-up does not change the deployed application.
- The documentation follow-up exposed a pre-existing time-dependent Morning
  widget assertion at exactly 22:00 UTC: it prohibited that text anywhere even
  when the correct current wake time was 22:00. The assertion now checks the
  Sleep-start control against the loaded plan's value; duration, required fields
  and final-save assertions remain unchanged. No runtime clock behavior changed.
  All eight focused Morning widget tests and documentation consistency pass.

### Release CI follow-up — 2026-09-14

- Exact candidate `51aa008e17accef579a5ae9212e59f16fdb76fbc` passed all seven
  jobs in manual run `34867662562`. Its additional protected-main PR #20 run
  `34897217976` exposed two environment/time-dependent failures: Android setup
  requests the unavailable legacy `tools` package (reproduced on a fresh rerun),
  and Planner E2E assumes a new scheduled Task is visible in today's Days view
  after the fixture's available time has already ended.
- The follow-up explicitly requests `platform-tools` in all three Android
  workflows, retaining SDK 36 / Java 21 / Flutter 3.44 and immutable signing
  workflow Action pins. It also supplies the existing protected Firebase public
  client configuration to automatic Main APKs, matching tagged APKs; both builds
  fail if that configuration is missing.
- Planner E2E selects the existing List view and scrolls to the confirmed Task;
  all visibility, confirmation, Focus provenance, completion and reflection
  assertions remain. Product UI and scheduling logic are unchanged.
- Focused Android release checks (six) and E2E JavaScript syntax pass. Full
  follow-up CI is pending. Main, VPS runtime and the Cloud schema are unchanged;
  the reviewed four migrations have a successful dry-run and an additional
  private safety copy restored in isolated PG17. This is not production
  recovery/reopening authorization or external journal-replay evidence.

### Voice capture / Skillset verified candidate — 2026-09-14

- Task base `28bf36bec3394507d0a16db7061450073ad045c6`, working branch
  `feat/watch-and-ui-follow-up`. Additive reviewed voice proposals, separate
  Quick Notes, persistent Skillset Radar/Bars choices and clearer Coach
  uncertainty are implemented. Production/main is unchanged.
- Code candidate `118297c5c3fa87aad1fc11001c58ecd0ea3c6149` passes the complete
  manually dispatched [CI run 34865948955](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34865948955).
  All seven jobs pass: classification, source/docs/visual, Flutter/Android,
  backend, web build, fresh migrations/pgTAP and full browser E2E.
- Linux Flutter: 1,251 tests passed and analysis clean; Android JVM tests and
  lint passed. Backend: 1,905 passed, two deliberate opt-in live checks skipped
  (local Codex subscription and prepared real analysis image). Browser E2E:
  eight passed. The earlier copy-gate failure was an internal comment, not
  visible copy; the comment was corrected without weakening the test.
- Focused Flutter checks passed: Skillset 58, Capture forms/proposal 46,
  uncertainty 39, Quick Capture API 5. Independent review additionally checks
  proposal response identities/evidence, day/timezone retry binding and account
  isolation in the shared recorder token and both review forms. Final independent
  read-only review of `118297c` found no remaining blocking defect.
- Full Windows Flutter run: 1,222 passed, six existing cross-platform reference
  goldens differ; no golden was regenerated. The successful Linux CI provides
  the canonical golden, Android and Unix-executor evidence. Windows affected
  selection correctly requires the full gate, but its local-stack harness cannot
  complete without Unix `setsid`; no guard was weakened.
- Physically isolated own-VM PostgreSQL 17 applies all 74 migrations and passes
  all 597 assertions in the 28-file pgTAP suite plus full restore/deletion replay proof.
  This includes the final rollback-compatible draft content tombstone and atomic
  operator completion. The same migration/pgTAP and full restore/deletion replay
  gates also pass in CI. The normal local database was neither reset nor migrated.
- Cloud migration, immutable VPS promotion, push-sender activation and a newly
  signed APK remain pending. Main is still
  `0e6d378f8d5778a1f26099342eaabaefe03f459b`; promotion requires the exact final
  candidate confirmation specified in AGENTS.md. This documentation follow-up
  does not alter the tested application code. Repository tests are not
  live-provider, Cloud, microphone/device or background-push acceptance evidence.


### Android Health Connect / push verified candidate — 2026-09-14

- Code candidate `ab39e3214b3efe04fb80df40cb1134a8530eee4f` on
  `feat/watch-and-ui-follow-up` passes the complete manually dispatched
  [CI run 34852656350](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34852656350).
  All seven jobs pass: source/docs/visual, Flutter/Android, backend, web build,
  fresh migrations/pgTAP, full browser E2E and path classification.
- Flutter: 1,172 tests passed and analysis clean. Android JVM tests and lint
  complete successfully on the pinned SDK 36 / Java 21 Linux toolchain.
  Backend: 1,811 passed, two skipped. Browser E2E: eight passed. Database:
  all 72 migrations and 535 pgTAP assertions pass, including the compatibility
  harnesses and PG17 full-database restore/deletion replay proof.
- Firebase remains `mylifegraph-5d234`, billing disabled with no linked billing
  account. One dedicated FCM-only sender credential is installed in the existing
  VPS `/etc/mylifegraph/api.env` (`640`, `root:mylifegraph-api`). It was transferred
  over SSH without a local private-key file; the temporary VPS key was removed.
  `PUSH_DELIVERY_ENABLED=false`: no service restart or dispatch was performed.
  The public Android configuration remains the protected `pilot-release`
  environment secret `FIREBASE_ANDROID_CONFIG_BASE64`. Signing secrets are unchanged.
- This supersedes the candidate failures and pending restore below. Production
  main remains `0e6d378f8d5778a1f26099342eaabaefe03f459b`. Cloud migrations,
  immutable API promotion, sender activation, a newly signed APK and physical
  Health Connect/closed-app push acceptance are still outstanding. Repository
  and CI evidence does not establish device delivery. The final documentation
  follow-up does not alter the tested application code.

### Android Health Connect / push candidate — 2026-09-14

- Task base `7daa68ba9e44b7ee7d7de6fa2a247f9f4ea8eb28`, branch
  `feat/watch-and-ui-follow-up`. Additive Health Connect Cloud sync and separate
  optional FCM settings/device/dispatch/native receipt are implemented locally.
- Focused backend: 64 passed, including consent/session ownership, invalid-payload
  redaction, no retry after ambiguous sends, generic data-only FCM payloads,
  quiet hours, unavailable analysis, Health Connect and owner catalog.
  Flutter: 18 targeted controller/host tests passed; analysis has no issues.
  Ruff, documentation consistency and six Android release-config checks pass.
- Own VM isolated PG17 run applies all 72 migrations and passes all 535 pgTAP
  assertions across 26 files plus existing real Coach concurrency tests. The
  PG17 full-database restore and deletion replay proof also passes. The normal
  database is not migrated/reset; no live Cloud migration claim.
- Full branch CI on `333ec72b993dc23af7a375dda37b44626d103d5d`
  ([run 34850811224](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34850811224))
  passes full browser E2E and the web build. Backend reports 1,809 passed,
  one API layering failure and two skips; Flutter reports 1,166 passed and six
  failures. The follow-up moves Health Connect orchestration to its service,
  gates the optional push host on a matching real session, mocks the new native
  logout seam in account tests and updates obsolete no-push copy expectations.
  All 51 focused Flutter regressions now pass. A separate backend subset passes
  58 tests including FCM credential isolation. Two new error labels now reuse
  theme typography and pass the visual gate. The CI database image fetch was
  rate-limited before testing; a complete green rerun is still required.
- Laptop Java 21 is now available alongside Java 25, without replacing it.
  Native Gradle compilation remains blocked by repeated upstream TLS
  `bad_record_mac` downloads; no certificate validation was disabled. Linux CI
  and installed-device receipt/Health Connect checks remain required.
- Captured-base affected selector selects Full; the Windows run stops at the
  existing Unix supervisor prerequisite `setsid`. No check was weakened.
- Public Firebase Android config is stored in the existing `pilot-release`
  environment as `FIREBASE_ANDROID_CONFIG_BASE64`; signing secrets/protections
  are unchanged. An ignored local Android config is also generated. Sender
  credentials, live API activation, migration and signed new APK are not yet
  deployed. Main has not been changed.

### Firebase no-cost setup — 2026-09-14

- Authenticated CLI inspection identifies the user-created Firebase project
  `mylifegraph-5d234` (number `76944636936`, display name MyLifeGraph).
  Cloud Billing reports `billingEnabled=false` and no linked billing account,
  both before and after setup. This is the requested Spark/no-cost boundary.
- Android package `com.mylifegraph.app` registered as
  `1:76944636936:android:3899180d908adc49e225bd`; generated client configuration
  is retained only in the ignored local `.tools` directory for subsequent work.
- FCM API is enabled. Dedicated identity
  `mylifegraph-push-sender@mylifegraph-5d234.iam.gserviceaccount.com` has only the
  project role `roles/firebasecloudmessaging.admin`. Existing IAM bindings were
  preserved with the policy etag. No private service-account key was created.
- No Analytics integration, Firebase database, hosting, billed compute, or
  billing-account link was configured. No production API, Supabase, Vercel,
  APK, application runtime, or GitHub release was changed by this setup.
- Firebase registration is not a push delivery test. Client transport, device
  registration/consent lifecycle, atomic dispatch, scheduler and VPS sender
  authentication remain to be implemented and verified before activation.

### Health Connect / important reminders in progress — 2026-09-14

- Task base `7daa68ba9e44b7ee7d7de6fa2a247f9f4ea8eb28`, branch
  `feat/watch-and-ui-follow-up`. No main, deployment, Cloud SQL or signing change.
- First focused check: 22 passing Health Connect/backend owner-catalog tests;
  eight passing Flutter state/controller tests including declined permission,
  wrong device, Cloud failure and account disposal during a native read.
- Final focused checks: 34 passing backend rules/Health Connect/catalog tests;
  23 passing Flutter Health Connect/Settings tests, including automatic foreground
  sync, resume throttling and guest zero-call behavior. Flutter analysis, Ruff
  and documentation consistency pass. SQL plus PL/pgSQL syntax was parsed locally;
  this is not a database execution or RLS/transaction acceptance result.
- The two new native Health Connect classes compiled using the existing Kotlin
  compiler and installed API 37 jar. Full Android build/SDK 36 remains a separate
  gate; the ad-hoc all-native compile lacks AndroidX Lifecycle dependencies.
- Expanded backend regression run: 232 passed, five failed in existing
  Windows-incompatible checks (POSIX snapshot mode/cleanup, three VPS journal
  `O_DIRECTORY` checks, and whitespace-sensitive zone lookup). No security
  assertion was relaxed. The captured-base affected gate selected Full but
  stopped at the existing Unix supervisor test because Windows lacks `setsid`.
- Health Connect pgTAP cases are source only until an isolated database run.
  Android native compilation and installed Garmin/Health Connect acceptance
  remain required. No live import has been claimed.
- Important reminder rules are separate preparation only. Real push remains
  blocked on Firebase configuration and requires the remaining transport,
  durable dispatch and opt-out work documented in the delivery contract.
- Desktop todo was reread live at the end. Earlier UI items remain implemented;
  watch-provider/device/Cloud acceptance and real push remain explicitly open.

### UI follow-up candidate — 2026-09-14

- Code candidate `593ea2230f841968d8e66a5650587674cb99f594` is published on
  the working branch. Full manual CI
  [34795213768](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34795213768)
  passed all seven jobs: Source/Docs/Visual, complete Flutter/Android JVM/lint,
  Backend (1,749 passed, two existing skips), Web, fresh migrations/pgTAP and
  full browser E2E. This includes the six unchanged Linux component goldens.
- Final targeted follow-up: 65 passing tests for Insights/Quick actions and
  Planner retention/timezone/viewport behavior. Four radar fixture checks and
  all four existing Planner viewport previews passed; mobile/desktop Planner
  and enlarged-text radar fixture images were inspected locally.
- Local Cloud launcher was restarted from this candidate and serves HTTP 200
  at `http://127.0.0.1:7357`. No new main promotion, production web deployment,
  or signed APK from this follow-up branch is claimed.
- Task base: `0e6d378f8d5778a1f26099342eaabaefe03f459b`; working branch
  `feat/watch-and-ui-follow-up`. No backend, schema, Auth, or deployment change.
- Initial focused Flutter run: 152 passing tests. Added regressions cover
  route recreation, shared Skillset window placement, negative pattern color,
  compact Habit semantics and desktop-only calendar columns.
- Complete local Flutter analysis passes. The first full Windows test run
  exposed four standalone Planner fixtures missing ProviderScope after the
  session-view addition; fixtures now use the app's normal provider boundary.
  Six unchanged component golden references differ under Windows; Linux CI
  remains the authority, and no committed golden reference was replaced.
- The captured-base affected gate selects Source, Flutter and Web but the
  Windows Source lane cannot finish its Linux supervisor test without `setsid`.
  The full Linux CI above supplies the missing platform-specific verification.
- Read-only transport check: local frontend and public API health/readiness
  return HTTP 200. A direct proxy probe without normal request credentials is
  rejected (401), as intended; this is not a logged-in Coach acceptance test.
- Smartwatch ingestion and learned-pattern notifications are not implemented
  by this UI candidate. Existing source ownership, consent and delivery remain
  unchanged; provider access and a separate wearable data contract are pending.

### Branch publication and full regression follow-up — 2026-09-14

- Candidate `caddc6c659cc2e32ecd407d4d4980a028cc4262a` was published on
  `fix/check-in-inputs`, including the preceding check-in/UI work on that branch.
  Full manual CI [34791118088](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34791118088)
  passed Source/Docs/Visual, FastAPI, Web build and fresh migrations/pgTAP.
- Flutter reported 1,145 passed and seven failed; Android JVM/lint was therefore
  not reached. Browser E2E passed six of eight journeys. These were not green
  release gates. Today tests still expected uncollapsed agenda rows, Morning
  targeted the old clock heading, and Coach copy/E2E targeted the old composer.
  Exam Outlook E2E needed its new disclosure opened before inspecting details.
- Follow-up retains all data/security assertions while using the current UI
  interactions. The Advanced strip keeps one keyed scroll viewport as arrows
  change and removes the end arrow when its reclaimed width exposes the last tab.
  Its new last-click regression failed before the correction; all 43 Insights
  state tests and 27 Today/guest/copy tests then passed locally. Full candidate
  CI was repeated at `0e6d378f8d5778a1f26099342eaabaefe03f459b`: full manual
  run [34791877721](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34791877721)
  passed all seven jobs, including 1,152 Flutter tests, 1,749 Backend tests
  (two existing skips), Android JVM/lint, fresh migrations/pgTAP and all eight
  browser journeys. PR #19 checks also passed before the explicitly approved
  protected fast-forward of main from `0462d0c` to `0e6d378`.
- PR #19 is merged. Both production Vercel aliases were fetched successfully
  and their served JavaScript contained the exact `main-0e6d378...` release tag.
  Public API health/readiness returned HTTP 200; no backend/schema changes
  required a VPS runtime or Cloud database modification for this release.
- GitHub lists all four Android signing secrets in protected environment
  `pilot-release`. The existing main-only workflow builds release-mode APKs,
  verifies the expected certificate and checksums, and removes private signing
  material before retaining artifacts. Main run
  [34793306831](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34793306831)
  succeeded, including APK signer/checksum verification and secret cleanup.
  Its artifact is `MyLifeGraph-Pilot-Signed-0e6d378f8d57` (ID 10329550040).
  Physical-device installation/acceptance is separate.

### Authorized Student Cloud data transfer — 2026-09-14

- The preserved local Student snapshot was imported only into the explicitly
  authorized newly created Student Cloud test account, not the Google account.
- 361 source App rows across 22 tables are represented with fresh/remapped IDs;
  two pre-existing Coach messages remain (363 resulting rows in those tables).
- Exact table-column/constraint/trigger compatibility, a rolled-back trial with
  unchanged-target verification, full transactional content checks and post-commit
  counts/identity/non-import inventory checks passed. Existing accounting and
  consent were preserved; no schema, grants, RLS, runtime or seed guards changed.
- Private backup/manifest/receipt: `.tools/transfer-student-cloud-20260914/`.
  Browser login and installed-device acceptance were not part of this transfer.

### Focus Protection overlay and app selection — 2026-09-14

- Focus Protection settings/lifecycle Flutter suites: 17 passing tests; targeted
  Dart analysis, Docs, Visual and the Android release source gate passed.
- Regression coverage includes top/bottom collapse, preserving manual selection
  with the installed-app Social media preset, and clearing all selections.
- The native own-overlay event filter has a JVM regression test, but the local
  Gradle run stopped at toolchain initialization with Java 25.0.2; no successful
  Kotlin/JVM build or installed-device flicker fix is claimed for this checkout.
  Recheck with the repository's Java 21 toolchain and an updated APK on-device.

### Check-in inputs independent of Insights filters — 2026-09-13

Task base `f79f7f3aea1e74f4fe80fd88bbf541f7ed8040a8`: Morning motivation and
Evening sport/social inputs no longer depend on selected radar dimensions.
Backend capability gating, nullable answers and persistence remain unchanged.
Evening choices are directly at the end of the context step. Both affected
Flutter page suites passed (23 tests), including saving with no Insights
dimensions selected. No backend, migration or production deployment changed.

### RC5 production rollout — 2026-09-13

User-confirmed protected-main fast-forward `aaf7571` ->
`0462d0c4b4d70b2559d0d3a6ecf2eeefe7b82556` completed after PR #18 passed all
seven required checks in run
[`34767767008`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34767767008).
The earlier successful manual run did not satisfy the protected push; no check
or administrator enforcement was disabled. PR #18 is merged.

The reviewed annotated `v0.1.0-pilot.1-rc.5` source bundle was built in a separate
clean Matthias worktree, uploaded by exact checksum, prepared and promoted
through the existing installed project helper. Archive SHA256:
`b3ecab5825cb9ea7306dfb99a7fa8d1d06ec9aeb99100c82ed075539664a824c`;
source manifest SHA256:
`ba50329c06635550fcc1db0ba1cbd75edb4e86d44d1c2e72f44988ce2605d381`.
Both loopback and public HTTPS release checks passed. The subsequent full
`mylifegraph-project check` returned `passed`, with public API and Coach ready.
Live health identifies RC5 and the exact main SHA; readiness attests 70
migrations and the existing Skillset migration identity recorded below.
No further SQL, Auth, Caddy, Speech or unrelated-host configuration was changed.
The development stack remains parked with both data volumes retained; roughly
20 GiB disk remains free. RC4 is retained for the existing verified rollback path.

User-authorized GitHub rulesets `23188889`/`23188890` restrict pilot-tag creation
to organization owners and deny subsequent updates/deletion without bypass.
The `pilot-release` signing environment now allows only branch `main` and tags
`v*-pilot.*-rc.*`; existing signing secrets were preserved. The automatic signed
main APK run
[`34768303524`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34768303524)
passed and published `MyLifeGraph-Pilot-Signed-0462d0c4b4d7`, including signer and
checksum verification. The separate signed RC-tag APK run
[`34768818512`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34768818512)
also passed. Installed-device acceptance remains manual.

The actual user-facing production aliases `my-life-graph-mu.vercel.app` and
`my-life-graph-my-life-graph-s-projects.vercel.app` resolve to ready deployment
`dpl_xjJRLoVki6iJd5BMmZedn9jQ6Hke`; its build logs confirm main commit `0462d0c`
and successful completion. GitHub's blocked status refers to another Vercel
team/project; that project was not modified. Laptop frontend HTTP 200 was also
confirmed. Real user capture/Coach conversations and physical APK behavior are
not claimed from these operational checks.

### Forward-release readiness clarification — 2026-09-13

Read-only VPS inspection confirmed that the installed `promote_release.sh`,
`health_check.py`, and `project_admin.py` match the reviewed repository sources
(LF-normalized SHA256). The installed health helper's database-contract-only
probe successfully attested the candidate's full 70-migration inventory:
head `20260913113853_optional_skillset_capture.sql`, identity
`6f3607d4eba7f8b225448aae68e59444518c2a9caa43b94466dece67c21a6c84`.
The promotion helper uses this candidate-bound attestation before switching
releases and verifies rollback against the actual database inventory.
Consequently, the old release's strict `project check` mismatch is not an
independent forward-deployment blocker and needs no helper or database change.
Protected-main confirmation, exact-candidate GitHub checks, an annotated RC,
preparation and live promotion checks still apply. No release was switched by
this inspection; the development stack stays parked.

### Matthias development backup and disk recovery — 2026-09-13

User-authorized cleanup was limited to Unix user `mylifegraph-matthias` (UID
1003), Docker socket `unix:///run/user/1003/docker.sock`, project `mylifegraph`.
The existing `npm run db:backup:local` helpers were checksum-matched to this
checkout and successfully dump/restore-verified the development database in a
separate RAM-only container. The archive contains four Auth users/four profiles,
migration head `20260820200000`; its SHA-256 is
`03d832b5acdb9a2d28d47ad95371df87f7b94c31671f64f7dd4fe9ceb4644733`.
The user-requested Desktop folder `MyLifeGraph-Dev-Backup-2026-09-13` holds the
verified downloaded archive, checksum, metadata, inventories, existing VPS
source patch and recovery README. These private files are not Git inputs.

After Desktop checksum verification, `supabase stop --project-id mylifegraph`
(without `--no-backup`/`--all`) removed only those development containers.
Only their twelve recorded image tags were removed, without force or prune.
Both `supabase_db_mylifegraph` and `supabase_storage_mylifegraph` volumes retain
the same identities, creation times and mountpoints. Physical Storage files are
retained in their volume, not claimed as part of the database dump. The four
existing uncommitted VPS Dart changes remain untouched and are additionally
preserved as a patch. The pinned CLI and SDKs remain available for reactivation.

Free disk increased from 12,526,076 to 20,726,728 KiB (about 7.82 GiB reclaimed).
Production API/Coach/Caddy process IDs remained unchanged; API liveness and
readiness returned HTTP 200, and the laptop frontend returned HTTP 200.
The maintainer check now advances past disk preflight but fails its strict
`health_check.py` comparison: the unchanged RC4 manifest expects 69 migrations,
whereas the ready database reports the previously applied additive 70th migration.
The same mismatch was reproduced read-only; no production helper was changed.
No backend release or main update was performed. The existing protected-main RC
requirement still prevents publishing this branch directly as production.

### Production Skillset database rollout — 2026-09-13

Following renewed explicit production authorization, the single reviewed
`20260913113853_optional_skillset_capture.sql` migration was applied to Pilot
`oscrunlndfrecjilojja` with `--skip-vault`, without seeds or role configuration.
Post-apply SQL confirmed 70 migrations, head `20260913113853`, the new Capture
function body (`md5(prosrc) = c8be8c56ca1a70820c6c7d4b280c0dac`), unchanged
`postgres` ownership, fixed search path and service-role-only execution.
The previous body fingerprint was `294c9ac67008f2b04242f6db72f25436` and matches
the immutable preceding Capture migration; no history was rewritten.
The running VPS API returned HTTP 200/`ready` with the new full migration
identity. This proves compatibility with its older release prefix, not a new
API deployment or an authenticated new-field round trip.

At the time of this migration, the VPS API remained unchanged and disk was below its installed
15-GiB release reserve, and the concrete protected-main update still requires
confirmation. The inspected personal pip/npm caches total less than 0.4 GiB,
insufficient to close the gap; nothing was deleted. New Cloud capture controls
remain capability-gated until the new backend is actually promoted. The subsequent
development cleanup above resolves the disk shortfall without changing the API. This entry
supersedes the earlier statement that no Cloud migration had been applied.

### Branch publication checks — 2026-09-13

Final product candidate `553b8f4e9bfed5c1e3140762c0975691ff9ce013` passed
the complete manual Linux CI run
[`34761537435`](https://github.com/MyLifeGraph/MyLifeGraph/actions/runs/34761537435):
Source/Docs/Visual, FastAPI (1,749 passed, two skipped), Flutter analysis and
the complete Flutter suite including goldens, Android JVM/lint, debug Web,
fresh migrations and pgTAP, and all eight independent browser journeys.
The database gate includes pinned PG15/PG17 chains, 486 final-state assertions,
and the PG17 owner/ACL-preserving full restore plus deletion replay. The five
standalone Speech service tests also passed locally. This final evidence
supersedes the intermediate failures described below; no production release,
Cloud migration or installed-device smoke is claimed.

Publication remains on `preview/morning-evening-check-in`; `main` is unchanged.
Production rollout is held: the existing source-bundle guard requires a reviewed
protected-main RC, and the VPS currently has about 12 GiB free below its 15 GiB
deployment reserve. No guard was bypassed, existing server data pruned, or live
database changed. The authorized Cloud dry-run contains only the additive
Skillset migration. The older release prefix and current API readiness remain
intact; apply the migration with the approved release, not as an isolated rollout.

Linux CI for candidate `c2b31d3ca8889d06af324a452a6de21b20d963c6`, run
`34760040337`, passed Source/Docs/Visual, full FastAPI, full Flutter (including
goldens), and debug Web build. The database lane applied the full chain and
failed only three stale current-head/count expectations in the hosted readiness
test. Updated full identity is independently derived from sorted repository
migration filenames; the older release prefix and security assertions remain.
Android JVM tests passed; lint found the recorder's missing `POST_NOTIFICATIONS`
manifest declaration. The additive declaration changes no runtime prompt/grant.
Those two corrections were covered by the subsequent full Linux run above;
no baseline or production security guard was relaxed.

Run `34761086793` passed all 486 isolated final-state pgTAP assertions. Its
following PG17 restore precondition still expected the previous 69-migration
head; only that exact count/head expectation was updated. Restored/source
equality, role safety and deletion replay remain required. Browser journey
locators were aligned with the approved Today/Setup/Coach labels and the focused
Replan route title; persisted-data and read-only assertions remain unchanged.
The updated browser and complete restore gates passed in the final run above.

Publication target: `preview/morning-evening-check-in`; task base
`002c968c3427c6b5a6c52fb56bc58bb143a8457f`. Includes the previously approved
uncommitted UI, dictation, Android signing, local Cloud transport and additive
Skillset changes. Private local files and generated golden-failure PNGs are not
publication inputs. No visual baselines were regenerated to hide failures.

- Full Flutter analysis passed. Full Windows Flutter run: 1,135 passed and six
  component-reference golden failures; functional/widget tests otherwise passed.
- Full Windows backend collection cannot load the Unix-socket executor test.
  Excluding only that module: 1,678 passed, 60 failed, two skipped; Linux-specific
  socket/filesystem/journal failures require the Linux gate, not relaxed guards.
- Docs, visual contracts and fail-closed Android release checks passed.
  Windows web-script subprocess checks are not a substitute for Linux CI.
- Read-only VPS health and readiness passed for the running RC4 API; API,
  Coach, socket and Caddy are active. The additional project `check` helper
  reports a bounded `env` failure, which must be resolved before promotion.

These checks do not authorize or prove a protected-main update, a production
API release, a Cloud migration, or an installed signed APK. Linux CI and the
separate concrete main confirmation remain release prerequisites.

### Additive Skillset capture — local candidate, 2026-09-13

Task base: `002c968c3427c6b5a6c52fb56bc58bb143a8457f`, dirty preview checkout;
unrelated prior UI work is retained. Focused evidence for this addition:

- Backend: 79 tests passed across optional observations, Daily Capture API/sleep
  validation, and Personal Patterns API/repository/service. All optional choices
  (including explicit zero and clearing) reach the authenticated owner unchanged;
  the existing analysis output is identical when only new answers change.
- Flutter: 29 domain/storage/radar tests and 60 Morning/Evening/Insights page
  tests passed. New chip selections reach saved drafts; existing flows remain.
- PostgreSQL: the exact new RPC passed isolated PG17 assertions for old V4
  preservation, new values, opposite-branch preservation, null clearing, replay,
  conflict, unchanged numeric/event projections and service-only execution.
  This used minimal synthetic table fixtures in a networkless RAM-only container,
  not a full migration-chain/RLS integration gate. The container was removed.
  Reproducible SQL fixtures are in `supabase/migration_tests/skillset_capture/`:
  bootstrap, additive migration, then assertions in a fresh isolated container.
- Focal Flutter analysis, backend Ruff, documentation consistency/regressions
  and `git diff --check` passed. The existing Focus-source foreign keys were
  inspected read-only in Cloud; no live observation content was read.
- Windows backend test environment uses the repository's pinned development
  packages except Linux-only uvloop, plus local-version tzdata/colorama support;
  no repository dependency/lockfile update was needed.

Cloud migration and VPS API release are **not applied**. The VPS release process
requires a reviewed protected-main RC; no main update, push, deploy, or live
account write was performed for this task. UI capabilities keep new Cloud
questions hidden until the upgraded API is released. These focused results do
not claim the unrelated full-checkout suite or a live Cloud round trip is green.

### Compact Skillset labels and details (2026-09-13)

Three focused Skillset widget tests passed, including collapsed raw details,
short radar-axis labels and 320px/200%-text layout. Evidence:
`.tools/insights-skillset-labels-test.log`. Targeted analysis, Docs/Visual and
diff hygiene passed. Source-only data-flow inspection confirmed Morning
sleep/energy and rated Focus reflection paths; Evening mood/stress are persisted
but absent from real Personal Patterns correlation points. Other unsupported
dimensions gained no inferred source. No Cloud database or backend was changed.

### Advanced Skillset radar (2026-09-13)

The scoped Insights, Skillset and app widget run passed 49 tests with one
desktop Matrix navigation-test failure (`.tools/insights-skillset-test.log`).
After waiting for scrolling before the test's tab tap, that remaining test
passed (`.tools/insights-skillset-matrix-test.log`). The new tests cover tab
ordering, sparse access, retained dimensions, real median ratings, invalid and
missing values, optional selections, window callbacks and 320px/200%-text layout.
Targeted Flutter analysis, Docs/Visual gates and diff hygiene passed. The local
Cloud frontend was restarted and returned HTTP 200. No backend, data source,
persisted profile, remote configuration or deployment changed; browser visual
acceptance remains manual.

### Insights Overview / Advanced tabs (2026-09-13)

Insights and app widget suites passed 45 tests, including retained trend choices,
expanded signal details, window changes and sparse/loaded tab switching.
Evidence: `.tools/insights-tabs-test.log`. After limiting desktop toggle width,
both 320px/200%-text tab regressions passed again
(`.tools/insights-tabs-layout-test.log`). Targeted analysis, Docs/Visual source
gates and diff hygiene passed. No backend, calculation or remote state changed.

### Compact plan lifecycle action row (2026-09-13)

Deadline page and product-copy suites passed 73 tests, including equal-row
placement and minimum targets at 320 pixels with 100%/200% text. Evidence:
`.tools/preparation-action-row-test.log`. Labels changed, callbacks/guards did
not. Dialog Cancel finders distinguish dismissal from the new plan Cancel label;
the final focused dialog regression passed without a missed-tap warning
(`.tools/preparation-dialog-cancel-test.log`). Docs/visual source gates passed.

### Concise Preparation notices (2026-09-13)

The Deadline page and product-copy suites passed all 71 tests after shortening
status-dependent notices and moving detailed Focus-credit copy into the existing
planning disclosure. Tests verify that credit rules remain reachable and current
reservation warnings stay visible. Evidence: `.tools/preparation-copy-test.log`.
Documentation/visual source checks and diff hygiene passed. Only presentation
changed; no full-suite or remote deployment claim.

### Preparation block date/time presentation (2026-09-13)

All 69 Deadline page tests passed after separating block dates, time ranges
and metadata and displaying a shared profile-timezone heading. Evidence:
`.tools/preparation-block-layout-test.log`. Existing expand/collapse and
deep-link checks now assert the separate date/time text. Documentation and
visual source checks passed. No scheduling, persistence or remote changes.

### Planner creation controls follow-up (2026-09-13)

The Deadline page, Planner page and Planner timezone suites passed 147 tests
after adding 20/30-hour presets, custom preparation Focus minutes and compact
creation fields. Evidence: `.tools/planner-create-polish-test.log`.
The new regression was initially registered twice; after removing that duplicate
and extending invalid-input coverage, its single focused rerun passed
(`.tools/planner-custom-minutes-test.log`). No runtime code changed between runs.
Analysis of the four changed presentation files found no issues; documentation
and visual source gates passed. Scheduling/backend code is unchanged. No
complete-suite, deployed-client or live-account save acceptance is claimed.

### Coach default selection startup race (2026-09-13)

Credential initialization now completes before capabilities or sends resolve the
selected provider. The focused credential, repository and controller suites
passed all 38 tests, including delayed initialization, explicit later selection,
key-free Standard headers and existing profile/storage failure guards.
Evidence: `.tools/coach-default-start-test.log`. Documentation checks passed;
no complete-suite rerun or live provider response is claimed by this follow-up.

### Coach voice-level visibility follow-up (2026-09-13)

- Task base remains `002c968c3427c6b5a6c52fb56bc58bb143a8457f`. All 17 focused
  dictation widget/transport tests pass. The waveform test now supplies normal
  low-level audio (about -40 dBFS) instead of near-full-scale samples, and checks
  actual rendered bar height: flat at silence, visibly taller with speech,
  including reduced motion without interpolation. Display scaling alone changed;
  uploaded PCM, consent, countdown, cancellation, and send behavior are unchanged.
- No full-suite rerun or live laptop-microphone acceptance is claimed. The known
  golden and platform/dependency limitations below remain open. Focused log:
  `.tools/coach-wave-visibility-test.log` (gitignored).

### Coach session disclosure, countdown and voice bars (2026-09-13)

- Task base: `002c968c3427c6b5a6c52fb56bc58bb143a8457f`, still dirty/uncommitted.
  The full Flutter suite completed with 1,119 passed and six failed. All six
  failures are the unchanged Dark/Light/Space mobile/desktop component goldens,
  with the same pixel-difference counts as the earlier run; that fixture does
  not render Coach. No reference images or tolerances were changed. Rendering
  platform/font versus baseline origin still needs a matched-environment check,
  not a blind app-style change. All 17 final targeted dictation checks pass
  after the last theme-radius-token correction; no new full-suite pass is claimed.
  Static analysis reports no issues; docs (18 tests plus consistency), visual
  source checks, and `git diff --check` pass.
- New checks cover decline versus acknowledgement, repeated recording and
  route revisits, logout/re-login and account changes without a route listener,
  real PCM-driven bars, reduced motion, the countdown, and automatic draft-only
  stop at 30 seconds. Existing guest, discard, account-change, and direct-Send
  tests remain active. Supabase/server authorization and app login are unchanged.
- All 85 script/support Node tests were attempted: 76 passed and nine failed
  on Windows. Four grouped-runner tests require POSIX `PATH=/usr/bin:/bin`;
  three Vercel trust/environment tests invoke `/bin/bash`; two receipt/defines
  permission assertions expect mode 0600 but Windows reports 0666. These are
  platform-dependent security/tooling checks, not grounds to relax permissions
  or trust rules. A concurrent elevated attempt also hit a temporary pytest-cache
  scan error; the final same-context run and standalone docs check do not.
- Backend pytest stops during collection with 28 missing-FastAPI import errors
  in the available Python environment; its application tests did not run. Ruff,
  Docker/local database/E2E prerequisites, and a completed Gradle distribution
  are absent (the wrapper cache contains only a partial download). Those gates
  remain blocked; dependencies, machines, remote services, and published clients
  were not changed to bypass them. This is not a green full-release gate.
- Run logs are gitignored under `.tools/coach-session-*.log` and
  `.tools/coach-dictation-session-focused-final.log`. No real audio, credentials,
  or account-data acceptance test was performed. Initial implementation/test
  issues were corrected before handoff; failed diagnostic logs are not the
  final result.

### Approved Fixed commitment large-text fix (2026-09-13)

- Task base remains `002c968c3427c6b5a6c52fb56bc58bb143a8457f`. Four targeted
  Planner tests pass: the Add new-to-commitment journey at 320px/200% text,
  recurrence/weekday selection and retained weekly draft values at 320px/200%
  and 390px/100%, and the existing profile-timezone editing check. The empty
  and populated dialog no longer overflow in those checks. Only scroll/layout
  properties changed; validation, callbacks, and stored-value logic are intact.
- This resolves the separate dialog finding below. No complete Flutter suite,
  native device, or hosted acceptance rerun is claimed; the previously recorded
  golden differences and environment limitations remain open. Focused output:
  `.tools/planner-commitment-layout-test.log` (gitignored).

### Approved Planner Add new scroll fix (2026-09-13)

- On the same dirty task base `002c968c3427c6b5a6c52fb56bc58bb143a8457f`,
  the targeted Planner test at 320px and 200% text passes after wrapping only
  the Add new sheet content in a scroll view. It now scrolls to all five
  options and checks their visible semantics and enabled callbacks; the
  existing Setup Habit editor check also passes. Labels, ordering, colors,
  callbacks, and data logic are unchanged. No full-suite rerun is claimed.
- An extra exploratory tap on Fixed commitment at the same large-text size
  exposed a separate overflow in `planner_dialogs.dart` (including the
  recurrence dropdown). The final scoped menu test does not open that editor;
  the failure is retained in `.tools/planner-add-new-scroll-test.log` and is
  not claimed fixed in that run; the approved follow-up above resolves it. The six
  golden differences and environment limitations recorded below remain open.

### Conservative test and transport repairs (2026-09-13)

- On the dirty checkout based at
  `002c968c3427c6b5a6c52fb56bc58bb143a8457f`, the final complete
  `flutter test --no-pub --reporter expanded` run completed with 1,112 passed
  and seven failed. This supersedes the earlier 1,064/48 Flutter result below;
  it is still not a green full-app gate. The focused Insights, copy, and
  timezone rerun passed all 45 tests. `flutter analyze --no-pub` reports no
  issues. Logs are gitignored under `.tools/test-repair-final-*.log`.
- Intentional copy and responsive-layout changes remain intact. Test repairs
  exercise the actual Planner creation controls, outer-page scrolling, guest
  time picker, Days/List timezone presentation, and Insights window selection.
  Windows path separators no longer bypass the presentation-copy scan or
  misidentify visual-contract owners. Documentation route checks distinguish
  nested external Auth/REST paths from actual root FastAPI references and
  include the standalone speech route inventory without loosening root checks.
- Dictation transport now lives in Coach data/shared networking, not its UI.
  Seven added tests cover PCM/bearer routing, timeout/error classification,
  output bounds, native no-redirect options, Stop versus Send, and cancellation/account
  changes during a pending upload. Existing consent, guest, lifecycle,
  authorization, and Planner retry/mutation assertions remain enabled. Removed
  unused locals/fields have no behavior; their existing feature owners need
  no new behavior claims.
- The seven failures remain visible: all six component-reference goldens
  differ in text pixels (rendering/baseline cause not established), and the
  Planner Add new sheet overflows vertically at 320px with 200% text. All
  creation actions are present, but lower choices are clipped in that case.
  No goldens were regenerated, tolerance widened, or tests skipped. The
  sheet's minimal scroll-only fix was awaiting user approval in that run;
  the approved follow-up above supersedes that specific finding.
- `verify:docs` passes 18 checker tests plus route/owner consistency;
  `verify:visual` passes its test and source guard; `verify:android-release`
  passes six tests and the release source guard. These do not prove a built
  APK or device behavior. The previously recorded Gradle/backend dependency,
  Unix source-gate, and local database/E2E prerequisite limitations remain
  unverified, not product pass evidence. No server, database, deployed APK,
  Vercel configuration, branch, or remote repository was changed in this pass.
- The local Cloud launcher and Flutter child were restarted; the ready server
  returned HTTP 200 at `http://127.0.0.1:7357`. Authenticated browser acceptance
  remains manual. Final `git diff --check` passed; nothing was staged or
  committed. Generated golden comparison images are untracked test artifacts,
  not approved replacement baselines.

### Signed APK automation and Focus/Settings technical review (2026-09-13)

- On the dirty checkout based at
  `002c968c3427c6b5a6c52fb56bc58bb143a8457f`, the final full Flutter run
  completed with 1,064 passed and 48 failed. These are the existing broader
  failures recorded below, not a green full-app gate. The temporary additional
  Settings lifecycle failure was corrected to assert the intentionally absent
  self-link, retained unread Coach result, and working Back navigation.
- Independent technical review passed all 27 tests across Coach lifecycle and
  Focus session pages, plus all six Android release identity/configuration
  tests and the source guard. It added a first-parent-main guard for tagged
  APKs so tagged and automatic builds share the versionCode sequence. Native
  Focus Protection received read-only review; no native behavior was changed.
- Four signing secrets and the public certificate fingerprint were provisioned
  in the GitHub `pilot-release` environment; existing app secrets, environment
  rules, servers and deployed clients were unchanged. Private recovery material
  remains gitignored on the laptop. The workflow/code changes are not pushed;
  no signed APK, CI deployment, distribution, or device acceptance is claimed.
- Local Android unit/lint/build verification was blocked while downloading
  Gradle 8.14 by TLS `bad_record_mac` / `Tag mismatch`, including a retry using
  TLS 1.2. Backend pytest dependency provisioning was blocked by TLS download
  failures; the Linux lock also contains Windows-unsupported uvloop. Backend
  tests did not run. No alternate server or database was modified to bypass
  these limitations. No physical Android device is connected.
- The captured-base affected selector chose the full gate. Its source phase
  encountered the missing Unix `setsid` prerequisite in Git Bash; its backend
  phase could not resolve `python3`. The stalled wrapper was stopped; the
  independently completed Flutter and focused runs above are the available
  evidence, not a completed full gate. Local database
  and browser E2E prerequisites are absent; no reset or hosted E2E was attempted.
  Documentation verification retains the pre-existing route-reference errors
  recorded below. These blocked/failed gates remain open, not pass evidence.
- The existing local Cloud launcher and its Flutter child were restarted;
  `http://127.0.0.1:7357` returned HTTP 200. No authenticated browser acceptance
  was performed. Final `git diff --check` passed; no files were staged/committed.

### Full Flutter run after calendar-first layout (2026-09-12)

- User-requested `flutter test --reporter expanded` completed with 1,064 passed
  and 48 failed on the current dirty checkout based at
  `002c968c3427c6b5a6c52fb56bc58bb143a8457f`. This is not a green full-app gate.
  Failures include Planner workflow/scrollable-finder checks, Planner timezone,
  Quick actions at large text, Insights copy, guest journeys, six visual
  reference goldens, and the architecture check rejecting a direct Dio import
  in `coach_dictation_button.dart`. No golden baselines were regenerated and
  those wider issues were not repaired under this presentation task.
- The focused 41 Dashboard and four Planner reference-layout checks passed.
  The local Flutter restart completed with HTTP 200. `verify:docs` still fails
  on the two previously recorded route references (16 checker tests pass, one
  fails); `git diff --check` passed. No backend/database suites, remote changes,
  deployments or installed-device checks were performed.

### Direct All tasks and calendar-first Planner (2026-09-12)

- All 41 Dashboard page/section tests and four responsive Planner reference
  layout tests passed. Checks cover absent redundant Today/Tasks info, direct
  compact task rows, completion/Focus/restore and Planner navigation, and the
  calendar-first layout. Only presentation changed; provider, scheduling and
  mutation contracts remain unchanged. The broader Planner workflow-suite gap
  recorded below remains open. `git diff --check` passed.

### Concise supporting copy (2026-09-12)

- Coach, Dashboard page/sections, Setup, and Settings checks passed after updating
  copy expectations, waiting for the edited Setup draft to rebuild before
  duplication, and scoping the Settings guest-deletion assertion to its own row.
  The four responsive Planner reference-layout checks also passed: 79 checks
  across these focused runs. Local Flutter restarted and returned HTTP 200;
  no authenticated browser journey or remote acceptance is claimed.
- The broader initial six-file run was not green (112 passed, 28 failed before
  the above test corrections). The remaining Planner workflow checks were not
  repaired or rerun as part of this copy-only task; multiple failures encounter
  ambiguous scrollable finders. Planner functionality is not fully verified by
  the reference-layout checks. The known documentation route-reference errors
  still block `verify:docs`; `git diff --check` passed.

### Coach reply loading and compact all-tasks follow-up (2026-09-12)

- All 259 tests across 28 relevant Calendar/Preparation, Coach page/lifecycle,
  and Dashboard page/section files passed on the working tree based at
  `002c968c3427c6b5a6c52fb56bc58bb143a8457f`. Coverage includes the Coach activity
  placeholder and cancellation, compact task completion/Focus/restore at mobile
  and desktop widths, and the existing preparation controls. Stale disclosure
  copy/day-pager expectations and a test scroll-settling step were corrected;
  no planning or command logic changed.
- `git diff --check` passed. `npm run verify:docs` remains blocked by the two
  previously recorded route-reference errors (16 checker tests pass, one fails).
  No live provider, deployment, or installed-device acceptance is claimed.

### Restored study controls and matched card widths (2026-09-12)

- Eight targeted widget checks passed. The Exam picker and preview button stay
  visible but disabled without prerequisites, then enable through the existing
  target-selection guards. Empty Health and balance cards have matching widths
  at 390px and 1100px. Dynamic results/retry and narrow large-text page checks
  also passed. Only presentation changed; live browser acceptance is manual.
- The known docs route-reference failures remain open; no remote changes.

### Compact directly visible study tools (2026-09-12)

- Eight targeted widget checks passed, covering shorter Health/balance copy, explicit target
  selection and no-auto-move promise, dynamic Health results/errors/retry, compact
  empty states, and directly visible tools at mobile/desktop/large-text widths.
  No backend, calculation, or confirmation changes; live browser acceptance
  remains manual and the existing docs route-reference failures remain open.

### Calendar preparation header controls (2026-09-12)

- Six focused header/reload checks passed, covering create without expanding saved plans,
  preserved additional tools, visible-tooltip event retry, and prefill behavior.
  Mobile, desktop, and 320px/200-percent text are exercised; live browser
  acceptance remains manual. No remote or planning-logic changes were made.

### Focused Calendar preparation page (2026-09-12)

- Eight targeted preparation checks passed, including the page itself at 390px
  and 1100px: related plans stay visible, other plans and advanced tools reopen,
  and merely opening the groups makes no proposal or confirmation call. Existing
  Calendar prefill/retry, Assignment defaults, detachment, and explicit
  confirmation checks also passed.
- UI-only local grouping; no backend or deployment changes. The existing docs
  route-reference gate failures remain unrelated and unresolved.

### Guided Calendar preparation (2026-09-12)

- Ten targeted preparation widget checks passed, covering the two-input-screen
  Calendar flow, collapsed fields/options, retained custom limits, minimum
  estimate validation, all-day required time at 320px/200-percent text, prefill
  retry/loading, existing replans, budgets, and explicit confirmation.
- Proposal source identity and confirmation calls remain checked; these tests
  do not prove live browser or backend acceptance. UI-only local changes, no
  deployment. The pre-existing docs route-reference gate failures remain open.

### Calendar source menu and compact study-time wizard (2026-09-12)

- Fourteen Calendar page checks passed, including header source-menu actions,
  disconnect/delete confirmation and exact retries. Six targeted preparation
  checks passed: mobile calendar prefill and independent disclosures, Assignment
  defaults, shared budget, same-day explicit confirmation, source detachment,
  and narrow large-text rendering of the adjacent balance review.
- Only local UI/copy changed. The documentation gate still fails on the two
  previously recorded invalid route references; no remote changes were made.

### Compact imported events and preparation entry (2026-09-12)

- Sixteen focused Calendar page/route checks passed, including mobile event
  expansion, optional study planning, past-event explanation, and unchanged
  read-only/consent/retry behavior. The single current-calendar-prefill widget
  check also passed, preserving the existing source-backed editor.
- UI/copy only; no import, scheduling, backend, or remote changes. Live browser
  acceptance remains a manual check; existing docs route-reference failures
  are not fixed by this change.

### Compact calendar-import page (2026-09-12)

- All 13 checks in `calendar_integration_page_test.dart` passed: import-first
  ordering, expandable statistics, explicit consent, unchanged retry identities,
  disconnect/delete separation, local-demo gate, and narrow large-text labels.
- UI/copy only; no import parser, controller, backend, or remote changes.

### Planner import entry and Coach/Today controls (2026-09-12)

- Twelve focused widget checks passed for the existing Planner import callback
  at three widths, the Today header action, recording-bar controls, Stop-versus-
  Send callbacks, and hardware/software Enter. The five Coach checks were rerun
  successfully after explicitly implementing Shift+Enter line insertion.
- Real microphone/transcription acceptance remains a manual browser check;
  widget fixtures do not prove a live speech-service response.
- Existing documentation route-reference failures remain; no Google OAuth/sync,
  backend, database, or remote deployment changes were made.

### Consistent Today desktop styling (2026-09-12)

- Five focused Today widget checks passed: matching saved/unsaved check-in
  button backgrounds at mobile/desktop widths, aligned supporting-card widths,
  existing capture/agenda callbacks, and narrow large-text layout.
- The width fixture explicitly enables Weekly review. Existing documentation
  route-reference failures remain unrelated and unchanged.
- Only responsive presentation changed; no data, command, or remote changes.

### Compact sleep card and Today due tasks (2026-09-12)

- Sleep Recommendation: 11 focused widget checks passed, covering ready mobile
  rows, three desktop themes, large-text states, warnings, and local failure.
- Today: 4 focused checks passed for the leading completion circle/Focus callback,
  unchanged full-list navigation, 320-pixel/200%-text layout, and stale-projection
  action locking. A failed stale-lock UI assertion was corrected and rerun.
- Presentation only; data, command authority, and existing releases unchanged.
  The documentation gate retains its two previously recorded route-reference
  failures; no remote acceptance is claimed.

### Compact Insights exploration (2026-09-12)

- Focused Flutter selection/matrix checks: 6 passed, including desktop and
  320-pixel/200%-text matrix labels, compact mobile labels, and unchanged
  overlapping-signal/last-selection guards.
- Only presentation changed: collapsed signal checkboxes, compact mobile matrix,
  and descriptive icons for the demo observation/example-profile headings.
- Documentation gate still fails on the two previously recorded unrelated
  route references in the home-network guide and this verification document.
  No remote deployment or backend check is claimed.

### Consistent compact Setup editors (2026-09-12)

- Presentation-only follow-up across Required, Routines, Semester planning,
  fixed commitments and summary. Start ritual retains the approved layout.
  No controller, validation, model, persistence or remote change.
- Targeted Dart analysis passed. `flutter test test/setup_controller_test.dart
  --dart-define=SETUP_PREVIEW=true --update-goldens`: 15 passed, now also opening
  all optional sections and exercising title edits and commitment duplicate/
  removal at 390, 1280 and 320/200% text. Existing save/retry tests remain green.
- Reviewed mobile fixture renders for the expanded routine, semester and
  commitment editors. Diff hygiene passed; Docs still reports the pre-existing
  route-reference error and its earlier verification-note duplicate.

### Direct Start ritual icons (2026-09-12)

- Position-only follow-up: field, checkbox, down/up arrows side by side and
  delete at the right. Icon spacing is tighter with targets at least 44 px.
  The same three layout/interaction checks passed again; callbacks are unchanged.

- Replaced only the preparation-item menu with direct up/down/delete icons;
  checkbox, callbacks and boundary disabling stay unchanged.
- The three `Setup reference layout` widget checks passed at 390, 1280 and
  320/200% text, including toggle, reorder and removal. Local Flutter restarted
  and loopback HTTP returned 200. Diff hygiene passed; Docs retains the known
  unrelated route-reference errors. No deployment.

### Compact Start ritual item rows (2026-09-12)

- Preparation items combine the existing text input, include checkbox and
  labelled move/remove menu in one row. Routine/commitment secondary actions
  use tooltip-labelled icons. Validation and persistence remain unchanged.
- Targeted Dart analysis passed; `flutter test test/setup_controller_test.dart
  --dart-define=SETUP_PREVIEW=true --update-goldens` passed all 15 checks,
  including checkbox mutation, disabled first move, reorder/removal and the
  existing save/retry tests. Widths include 390, 1280 and 320 at 200% text.
- The expanded 390 px fixture render was visually inspected. Diff hygiene
  passed; Docs retains the already recorded unrelated route-reference errors.

### Compact grouped Setup follow-up (2026-09-12)

- One Optional setup frame now contains all four independent accordions.
  Shortened copy preserves activation, recovery and local-only checklist meaning.
  No controller, model, validation, save, backend or deployment changes.
- `flutter test test/setup_controller_test.dart --dart-define=SETUP_PREVIEW=true
  --update-goldens`: 15 passed. Layout checks additionally enable Focus and
  exercise preparation-item reorder/removal at 390, 1280 and 320/200% text.
- Reviewed the local 390 px collapsed and expanded Focus fixture renders.
  `git diff --check` passed. Docs gate still reports the existing unrelated
  route-reference error and its earlier verification-note duplicate.

### Setup reference presentation (2026-09-12)

- Setup-only layout and styling; controllers, validation, persistence and APIs
  unchanged. The reference stepper is deliberately omitted and existing theme
  colors retained. Copy meaning is unchanged; Optional moves to visible badges.
- `flutter test test/setup_controller_test.dart --dart-define=SETUP_PREVIEW=true
  --update-goldens`: 15 checks passed, including layout at 390/1280 px and
  320 px with 200% text, expansion, editing and existing save/retry behavior.
- The ignored `.tools/setup-390.png` fixture render was visually inspected;
  this is not a live-account save or installed-device claim.
- Targeted Dart analysis of `onboarding_page.dart` and `git diff --check` passed.
- Documentation gate retains the unrelated local Markdown route error at
  `Heimnetz-Handy-VPS-Dev-Anleitung.md:257`; no deployment is claimed.

### Stable Planner day viewport (2026-09-12)

Seven focused widget checks passed on task base `002c968`: three new viewport
checks at 390px, 1100px and 320px/200% text, plus the four existing reference
layout checks. Empty, one-, three- and six-item days retain the same frame and
following-section position; overflow remains scrollable, the last item keeps its
action, and date navigation returns to the top. Days/List selection and mobile
horizontal swipe remain covered. Mobile/desktop fixture renders were inspected.
Only Planner presentation/tests and their owning docs changed; no shared Today
widget, backend, data or scheduling authority changed for this task.
`git diff --check` passed. `verify:docs` still fails on the pre-existing
local-guide Auth endpoint (token/password grant), unrelated to this viewport.

### Explicit single-account demo transfer (2026-09-12)

On task base `002c968`, a separately user-authorized, gitignored one-off transfer
copied the existing private-development Student App data into one verified Google
Pilot account. Matching live migration/column/constraint/trigger state was checked;
the original six destination App rows were backed up before replacing three content
rows and updating the profile/preferences. No source account or Auth credentials,
roles, Google identity, participation, operational ledgers, RLS, grants, schema,
runtime, or other destination account was changed. Normal seed guards remain intact.

The first rolled-back trial detected the existing reflection timestamp trigger.
The second trial compared every imported content/identity field while accepting
only its two server-owned timestamps, passed, and verified the original destination
unchanged. The same content-checked account-locked serializable transaction was
committed. Readback verified all 361 rows in 22 tables and preserved identity fields,
including 44 daily logs, 37 Focus sessions/reflections, 3 Habits, 4 Tasks, and 5
calendar events. Browser rendering and a fresh Coach response were not tested.
The local backup/mapping/receipt and removal instructions are under
`.tools/transfer-student-20260912/`; these private artifacts must not be committed.
This account-specific approval does not create general Pilot seeding authority.

### Local Cloud proxy origin follow-up (2026-09-12)

The running laptop proxy rejected `localhost:7357` with 403 while the same
synthetic invalid-bearer request from `127.0.0.1:7357` reached upstream (401).
The focused Node proxy test passed after allowing both exact loopback browser
origins; foreign origins/ports remain rejected and upstream auth is preserved.
After the scoped restart, Flutter served HTTP 200, both allowed origins returned
204 for preflight and upstream 401 for a synthetic invalid bearer; port 7358's
browser origin remained blocked with 403. No real account credentials were used.
The user's actual login method/host and successful sign-in remain unverified.
This changes only the optional laptop transport, not hosted Auth, APK or Vercel.
`git diff --check` passed. `verify:docs` remains blocked by the pre-existing
invalid local-guide route described in the Planner baseline below.

### Reference-based Planner presentation (2026-09-12)

On the uncommitted branch based on `002c968`, six focused Planner checks passed
across the final runs: reference layouts at 390px, 834px, 1536px and 320px/200%
text, desktop section/create-action access, and unchanged unscheduled-task edit
identity. The mobile layout check also exercises horizontal day swipe; all four
sizes check Days/List selection retention and zero mutation requests while
browsing. Six shared day-card action/semantics/focus/layout tests passed.
Rendered fixture screenshots were inspected against both supplied references;
they do not prove live account data or a hosted release. No backend/API/model
or scheduling code changed. `git diff --check` passed; `verify:docs` still fails
only on the pre-existing local-guide route at line 257 described below.

### Composer model dialog and local CLI access (2026-09-12)

All 13 tests in `coach_page_test.dart` passed for the composer model dialog,
including 320px/200% text, provider refresh and visible error states. Matthias
confirmed a real local Standard/Project Coach answer before this UI relocation.
The local Supabase CLI help and project listing now succeed for Staging and
Production; the earlier Windows CLI-block observation is no longer current.
No VM/VPS login, deployment or remote configuration mutation was needed.
Read-only Production config comparison confirmed Google enabled, Turnstile
enabled, the reported Vercel Site URL and matching Vercel/local redirect entries.
This does not prove a successful Vercel OAuth round trip or identify its failure.

### Coach selector follow-up (2026-09-12)

The follow-up adds the fixed 8px chat inset, selector on capability errors and
Project Coach default after profile initialization. Related test expectations
were updated; no new Flutter test run was requested for this small follow-up.
The 23-test result below predates these changes and is not their pass evidence.

### Fixed Coach chat viewport (2026-09-12)

On the uncommitted branch based on `002c968`, all 23 tests in
`coach_page_test.dart`, `app_page_navigation_test.dart` and
`coach_app_lifecycle_test.dart` passed. Coverage includes the permanent outline,
fixed provider/composer positions, initial latest-message scrolling, large-text
provider controls, draft/turn navigation survival and visible-answer notices.
This is widget evidence, not live provider or installed-device acceptance.
The docs gate still reports the pre-existing local-guide route error below.
No backend, hosted release or Auth configuration was changed.

### Private Cloud-account transport and CAPTCHA sizing (2026-09-12)

On the uncommitted branch based on `002c968`, four focused Node tests passed:
the loopback proxy's Host/Origin/path/header/bearer boundaries and upstream-error
preservation, plus Turnstile token binding, invalid-action rejection and compact
versus flexible sizing. The Cloud launcher compiled the local frontend and
served HTTP 200; its unauthenticated proxy probe returned 401. Actual Google
sign-in, a live Project Coach reply and the real resized widget remain manual
acceptance, not evidence from these tests. No hosted release or server/Auth
configuration was changed. The confirmed failing Production Vercel origin has
valid API CORS, uses Pilot Supabase, and public API readiness returned 200;
its post-login failure still needs the actual failing browser request. The
separate Preview CORS/target findings are not its diagnosis. Supabase connector
was disconnected, Windows application control blocked the installed CLI, and
Home-server SSH became unreachable. `verify:docs` still reports the known old
local-guide route error described below; `git diff --check` passed.

### Recording composer interaction (2026-09-12)

On the uncommitted branch based on `002c968`, focused Coach page tests passed
including draft preservation and explicit direct-send dispatch. Six dictation
tests passed, including the 320px recording bar, discard, Stop, Send gating,
guest denial and disclosure. Recorder tests use a fake platform; result-dispatch
tests inject recognized text, so they do not prove end-to-end microphone upload
or provider availability. Matthias reported local transcription working before
this UI change. The new controls still need his manual browser acceptance.
`git diff --check` passed. `verify:docs` remains blocked by the pre-existing
invalid route in the local `Heimnetz-Handy-VPS-Dev-Anleitung.md:257`.
No deployment or server/Auth configuration was changed for this UI task.

### Speech sidecar preparation (2026-09-12)

On the uncommitted working branch based on `002c968`, targeted Coach page and
lifecycle tests, dictation guest/disclosure tests, and the separate service's
auth/body/busy/installer tests passed. VPS preparation used only a new OPS-owned
directory; no existing runtime was replaced. A public German model sample
(2.75 seconds) transcribed in 10.16 seconds including model startup, with 832 MiB
peak child RSS under a 2 GiB / 150% CPU user-unit limit. The additive Caddy
candidate parsed successfully. Matthias subsequently ran the privileged installer;
read-only checks confirmed Speech/Caddy active, speech health HTTP 200 through
the laptop tunnel, existing production/development API health HTTP 200, and
unauthenticated speech HTTP 401. Authenticated microphone upload, external HTTPS
acceptance, hosted frontend deployment and physical Android behavior remain
unverified. This is installation/liveness evidence, not full product acceptance.

### Matthias project-maintainer installed (2026-09-07)

Gregor ran the reviewed administrator package with SHA256
`f022cf1d1be36bb9d29a43bfaf8860af1a4d9c2d19ea6402ec90db8fcd0b025c`.
The installer returned `state=prepared`, `rootless_docker=true`,
`project_commands=true`, `general_sudo=false` and
`application_state_unchanged=true`. In this output, prepared means the maintainer
role and development environment are installed; it does not mean the application
has been activated. The supplied output explicitly showed a fresh clone into
`/home/mylifegraph-matthias/MyLifeGraph` from the reviewed source bundle at
`9c7b399daee9bdebae647fe61ff9f46e4c3f351c`. The installer checked
Matthias's native rootless Docker socket/security options and allowed sudo status
command before reporting success. No credentials were copied.

A subsequent independent project SSH connection confirmed both installed project
entrypoints as root-owned mode 0555, `user@1003.service` active, and effective
slice limits of 4,294,967,296 bytes, `CPUQuotaPerSecUSec=2s` and 2,048 tasks.
API, executor service/socket and Caddy remained inactive. The new Docker daemon's
native check was performed by the administrator installer; this independent
unprivileged connection does not read Matthias's private home/socket.

Matthias still needs to reconnect for the new SSH forwarding policy, source his
development environment, and verify Docker/project commands from his own login.
Domain/key entry, application activation, Vercel build/connection and browser
acceptance remain his next steps. The packaged checkout and this repository's
maintainer changes have not been pushed to GitHub by this agent; installing a
Git bundle does not publish its branch or update main.

### Matthias project-maintainer preparation (2026-09-07)

Task base: `8489a0554bfe0cb62eecd5344248613d4dd3666d`. Gregor explicitly authorized
Matthias to maintain the complete project on the VPS with his agents, including
editing/testing the server checkout and project deployment/configuration. General
host administration remains excluded. Gregor confirmed that GitHub, Supabase and
Vercel access already exists and reported a successful Matthias SSH login; the
two devices have not been individually attested.

The new role prepares a private working checkout, separate rootless development
Docker, a root-controlled user-slice limit and loopback local SSH forwarding.
It delegates one fixed command dispatcher plus exact-path sudoedit for the three
project environment files. This is deliberately elevated project authority,
including runtime data/secret access through deployed code, not general sudo or
independent server-side proof that uploaded artifacts came from reviewed main.
The initial RC4 archive and application source remain unchanged. Runtime code,
rootful Docker, Coach's separate daemon, database and provider credentials are
not modified by preparation.

Read-only VPS checks found existing Git, Node/npm, Python, Docker, rootlesskit,
slirp4netns and newuidmap; Matthias already has a dedicated subordinate-ID range.
The host has 8 GiB nominal RAM and about 27 GiB free disk. Flutter/Android/browser/
Supabase SDK installation remains a user-space development task; no missing host
package or alternate infrastructure is silently installed.

Focused tests cover invalid commands/tags, exact upload checksums/limits/replay,
clean root environments, interactive setup dispatch, exact sudoedit paths,
loopback/public release checks, and atomic SSH/sudoers publication failures.
The isolated Ubuntu rehearsal uses real sudo, SSH and Git; systemd actions are
substituted and no live rootless Docker or application activation is claimed.
All seven focused tests pass. The real Ubuntu sudo/SSH/Git rehearsal passed
fixed-command authorization and denials, an editor running as Matthias, immutable
uploads, local-tunnel success, remote-tunnel denial, and checkout creation/replay
without overwriting work. The installed VPS Docker binary accepted the proposed
loopback binding flags in validation-only mode; a local Supabase gateway inspect
showed no explicit host IP, allowing that daemon default to apply. No new VPS
Docker daemon was started during these checks.

The captured-base full affected workflow passed source, Flutter analysis/tests,
1,722 backend tests with two explicit opt-in skips, isolated/current local database
checks, web build and all eight browser journeys with cleanup. Root-policy
publication failures were tested both before and after publication; API checks
cover exact release/migration identity on loopback and public HTTPS. Final docs
checks and whitespace checks pass. No application-code changes were required.

At the end of preparation, target-host installation, the actual development
daemon/resource limits and the new sudo role were still unverified. The later
administrator installation and independent readback are recorded above.

### Matthias SSH enrollment installed (2026-09-07)

The administrator supplied successful v2 preview/apply output for the prepared
two-device bundle, bound to confirmation
`5ff8b86b481640cc95d75474ed35d03801a86873a4618d4654ba4ab721e0e443`.
It adds SSH access only for `mylifegraph-matthias`, retains the automation key,
and creates no accounts or sudo grants. A subsequent independent connection
using the existing automation key confirmed Matthias's UID 1003, `/bin/bash`,
primary group plus `mylifegraph-work`, root-owned mode-0644 managed keys, and the
root-owned mode-2770 shared workspace.

Both installed public-key fingerprints match the supplied devices:

- Laptop: `SHA256:yE6ilp3Q5UxMcyRZKtb01XNDJO08D5aBhWwv2/UkHSw`
- VM: `SHA256:KTB0BfjSBl9Fx7s9o8EpJOen1LqIbgDZ2auyMmm8pT8`

The same trusted connection read the server's Ed25519 host fingerprint:
`SHA256:T3cGRrXwo6ao6ECqPGoPlvSTwyDUBtaP/IoaHoLbV+0`.
No user private key was requested, read or used. Actual login and permission
acceptance from Matthias's laptop and VM remain outstanding. No application
activation or deployment authority was added by this operation.

### Multiple-device SSH enrollment preparation (2026-09-07)

Task base: `6df56f25ab87e26ac5682021b978a4eef47c0967`. The access installer now
prepares v2 per-login key lists and reads the existing v1 manifest/receipt form.
It permits additions only, rejects duplicates across devices/accounts, binds
added device fingerprints into confirmation, and preserves existing keys and
shells on enrollment errors. Key/receipt publication is atomic; rollback attempts
all restorations and explicitly reports incomplete cleanup. Runtime identity,
sudo denial, managed SSH restrictions and the separate administrator preview/apply
boundary are unchanged. Machine-specific public keys remain outside Git.

All 14 targeted tests pass, including a pre-publication write failure,
post-publication receipt failure with exact restoration, and an injected first
rollback failure proving later restoration attempts. The isolated real Ubuntu
SSH rehearsal passes v1 receipt upgrade, both Matthias device logins, preservation
of existing logins, a later third-device addition, no-op replay, removal denial,
managed-key enforcement and sudo/account-drift denial. No user private keys or
VPS access are used by that rehearsal. Independent review of source, bundle and
administrator preview command found no remaining material finding.

The prepared files were uploaded through the existing project SSH connection to
`/srv/mylifegraph-work/matthias-access-staging/` and readback hashes matched:

- `bootstrap_access.py`:
  `2994633eac0646c51c9b4c8d7bcbb27f180d27fb470bb8671ffc98a6458f5314`
- `access.json`:
  `6c9e8aa9d042576245f88c5af564ae8930b9d5be20b7b077148ea7fd1d56f4b4`

The manifest contains the two user-supplied Matthias public keys and preserves
the existing automation key; it contains no private keys. At the end of preparation, no administrator
preview/apply had run on the VPS. That SSH read still found Matthias's
nologin shell and empty managed key file. The reviewed operator command preserves
the previous root-owned installer bundle before sealing the v2 installer and
running preview only. The captured-base full affected workflow passed source,
Flutter analysis/tests, 1,722 backend tests with two explicit opt-in skips, local
database/isolated compatibility checks, web build and all eight browser journeys
with process/user cleanup. No reset or migration apply was authorized or used against the normal local
database; compatibility checks apply schemas only in disposable isolated targets. Preparation did not claim live SSH acceptance: the
project connection then observed Matthias's nologin account and empty managed
key file; the existing automation public-key fingerprint matched prior acceptance.
The SSH configuration is not readable by that project account and was not
inspected through elevated authority. Administrative preview still checks it.

### RC4 administrator handoff (2026-09-07)

The independently reviewed RC4 completion package targets application commit
`7228d0e18d371ee6c9a0a3a25553c673df67e017` and release
`v0.1.0-pilot.1-rc.4`. The annotated tag was created locally; no remote tag
publication is claimed. The source was already on remote main before this
separate documentation handoff. The artifact remains bound to that application
revision even when later documentation commits are pulled.

Project SSH upload and readback verified
`/srv/mylifegraph-work/rc4-staging/setup.tar` with SHA256
`4dbb604dc2798ec545bc083517ce713304f464af46f79225e899415a6b8336ce`.
The archive contains eight flat regular files, sealed with an internal checksum
list plus installed helper/unit/Caddy-file expectations. The initial handoff
copy is alongside it as `README-MATTHIAS.md`; the maintained continuation guide
is now [VPS handoff](vps-matthias-handoff.md).

Real isolated Ubuntu preparation installed the locked dependencies and checked
API UID 995, Coach UID 994, immutable release ownership/tree, repeat preparation,
and preservation of the pre-existing private journal directory. The 43 existing
VPS tests and documentation gate passed. Six activation scenarios exercised real
temporary-file writes/permissions, success, rollback after promotion/Coach/partial
enable failures, and preservation of an independently replaced executor file.
A real subprocess timeout killed a TERM-ignoring descendant whose leader exited
and whose pipes were closed. Systemd, DNS, credential entry and root ownership
were simulated in the activation harness; that is not live-host activation proof.

Ten database-preflight cases passed using native Settings, the native REST
client, contract validators and real temporary journal permissions with synthetic
HTTP responses. Coverage includes invalid credentials, incompatible schema/gate,
pending deletion and unsafe journal permissions. UID and release metadata were
simulated; no real credentials or network were used in that harness. A discovered
integer-Literal parsing issue was resolved in the packaged configuration by
omitting four redundant fixed quota overrides and asserting the native defaults
of 5 per-user requests/day, 15 global requests/day, one concurrent request and a
15-second retry interval. No application-code or policy change was made.

The final independent source/archive/handoff review found no remaining material
finding. After upload, project SSH rechecked that API, executor service/socket
and Caddy remained inactive; before upload they were also disabled. The existing
Matthias account still had a nologin shell. RC3 remains the held installed release;
RC4 is staged, not installed or promoted. Domain, protected backend-key entry,
public HTTPS/readiness, boot enablement, Vercel build repair/connection and browser
acceptance remain outstanding. Installer service/configuration rollback cannot
undo database reconciliation or requests already handled by a started API.
No backup automation, model request, hosted database mutation or VPS activation
was performed during this handoff preparation.

### Optional pilot confirmation (2026-09-07)

The user authorized optional confirmation for the current small pilot. The
new `PILOT_PARTICIPATION_REQUIRED` setting defaults to true in backend/Dart
configuration; the VPS template explicitly selects false, and hosted Flutter
builds default to false for pilot and true for staging. Exact overrides pass
through Vercel's public allowlist and both Android build workflows. Read-only
participation checks and hosted API readiness require the database gate to
match the configured mode, including exact false/null/null in optional mode.

Optional confirmation removes the signup/product-access prerequisite without
recording acceptance automatically. Hosted users can explicitly confirm later
through Settings and leave the existing confirmation page without submitting.
Authentication, owner isolation, CAPTCHA, hosted guest denial, contact/HTTPS/
release validation, and account-deletion locks remain independent. Readiness
still verifies deletion recovery and the release's migration identity. No SQL,
RLS, migration or public wire-version change was needed; the remote gate was
already disabled and no remote state was changed.

Focused backend auth/readiness/configuration tests pass all 52 cases. The
complete backend suite passes 1,722 tests with two intentional provider/image
opt-in skips. Flutter's focused suite and analysis pass; the added failure
regression passes in the five-test confirmation-page suite and verifies that a
failed optional save preserves authentication and permits Back to the dashboard.
Build/configuration and documentation checks pass. Independent review found no
remaining findings after clarifying voluntary-save wording and adding that
failure regression. The captured-base full affected workflow passed source,
Flutter, backend, local database/isolated compatibility and web-build checks,
plus all eight browser journeys with fixture and process cleanup. Final
source/test/docs review has no remaining findings.

These are local implementation checks. The installed VPS remains held RC3;
optional API/client configuration is for the next release and is not yet a
claim about a running hosted app. Previously recorded acceptances are retained.

### Direct MCP database attestation after reauthentication (2026-09-07)

After native MCP OAuth reauthentication with supported scopes and a client
restart, the direct `supabase` MCP successfully queried the intended pilot
`oscrunlndfrecjilojja`. The installed hosted-database-contract RPC returned the
exact RC3 prefix and current identity: 69 migrations ending at
`20260820200000_account_deletion_replayer_role_guard_v2.sql`, SHA256
`e1c5fe56d8a359f4aa08248e5363a2cdbafd518c09e4046d48ccf1ae7f4f8ff9`,
and `prepared_deletion_pending_guard=true`. Deletion recovery reported zero
pending intents and revoked direct legacy deletion.

The participation gate is still disabled, with null project/notice bindings.
A separate aggregate read found one profile and zero current-notice acceptances.
Those reads changed nothing; no acceptance was recorded for a user and no gate
was enabled. The result accepts SQL access and the queried database contracts,
not complete API readiness. Native Vercel project/domain reads also confirmed
`my-life-graph-mu.vercel.app` as the verified domain assigned to the existing
project; no Vercel setting or deployment was changed.

### Held RC3 and VPS journal installed (2026-09-07)

PR #10's six selected required CI jobs passed; the separate migration job was
path-skipped. The user explicitly confirmed the protected fast-forward from
`18e681d2e584ea3913a79b7d87b207de883c1808` to
`bd8aac2dff01f1abcf4858c3b0db7a32e8dcc6a8`; local and remote main matched,
and GitHub marked the PR merged. The separate Vercel preview remained failed
and was outside the required status contexts. The normal source-bundle helper
created local annotated `v0.1.0-pilot.1-rc.3` from that exact main commit;
no remote tag publication is claimed.

The RC3 source archive SHA256 is
`bc827b1a47d7a51606f0f5c619dc54ddf016d80eda10aa9312d7ddaf3a3c0290`,
and its source-manifest SHA256 is
`68c3e405692104bb277cdf76d78cd1a53b79dfa227cde10a29f669ca4e2462ff`.
The independently reviewed eight-file administrator archive has SHA256
`47d158ab09da301476e43effcf80b32ffcf8599a9cf5c0a1079b3dd8613ee4f7`.
Before handoff, the final bounded Ubuntu rehearsal passed real dependency
installation, target-UID imports, release sealing, helper updates, filesystem
journal checks and initial-only replay refusal. Only systemd state reads were
substituted. Review changed directory creation to atomic mkdir plus descriptor-
based ownership/mode updates, so an intervening directory cannot be adopted,
and named the same-process retry result `fresh_writer_retry_verified`.

The administrator subsequently executed that hash-verified archive on the VPS.
The supplied output confirms held RC3 installation, runtime and fixed tool
policy under API UID 995 and Coach UID 994, and a successful `vps_file` probe.
The real API identity wrote synthetic data in a temporary child of the newly
provisioned private journal, reopened it through a fresh writer, rejected a
conflicting retry, and removed all synthetic files. No database request or
model turn was sent. The wrapper also checks project-role traversal denial,
the final release seal, absent current link and stopped application units.

Independent follow-up project-SSH reads confirmed the installed host-check
hashes match the reviewed new sources, all four application units are inactive
and disabled, Docker/Hermes/Coach user manager remain active, and the build/API
UIDs have no running processes. The project SSH identity cannot inspect the
protected release or journal directly; their acceptance above is based on the
administrator output. This accepts held installation and the tested filesystem
journal behavior, not an API HTTP start, real account deletion, restored data,
public deployment, or a new RC3 model turn. API configuration remains open;
the subsequently restored direct-MCP SQL attestation is recorded above.

### Explicit VPS file deletion journal (2026-09-07)

The user authorized the small `vps_file` pilot and accepted loss of the journal
with the VPS, while deferring AWS and backup automation. The implementation
retains the existing deletion intent/receipt/completion and reconciliation flow,
canonical V2 envelope, logical receipt key and public contracts. No migration,
new service identity, daemon or dependency is introduced. The hosted default
remains S3; the VPS template explicitly selects the private file backend.

The file writer requires a provisioned API-owned mode-0700 directory and never
creates or repairs missing storage. It writes private canonical receipts with
atomic no-overwrite publication, synchronizes the file, journal directory and
its existing parent before acknowledgement, and verifies exact retry content.
The tests cover concurrent retries, process exit before and after publication,
thread-waiter cancellation, corrupt/non-regular/symlink entries, restrictive
umask and failures at each synchronization stage. Account-service integration
proves write failures remain pending without journal acceptance or completion,
and a later retry can complete. Host preflight tests exercise both profiles and
reject missing/unsafe file storage. The recovery-page message now confirms a
durable request without claiming off-site storage; its existing widget test
covers durable pending without premature completion or sign-out.

The final backend gate passes 1,713 tests with two intentional live-provider/
real-image opt-in skips. The VPS gate passes 43 tests and the focused account
controls widget gate passes all 10 tests. The captured-base affected selector
selected the full local verification workflow, which passed source/Flutter/
backend checks, local database verification and isolated compatibility checks,
the web build, and all eight browser journeys with fixture/process cleanup.
After the review corrections, the complete backend, focused widget checks and
web build were repeated successfully. Independent review found no remaining material
issue after the neutral UI wording and additional crash/cancellation evidence.
The final documentation and whitespace checks pass.

The file profile has no WORM/off-host guarantee, automatic pruning, or supported
database restore/reopening procedure, including Supabase Auth/Data API. Existing
S3 recovery tooling remains S3-only. This section records local implementation
checks; the subsequent main update and held RC3 installation are accepted above.
No remote migration, API activation or new model turn is claimed.

### API configuration preflight, not started (2026-09-07)

Direct Supabase MCP project-URL reads verified the intended pilot target as
`oscrunlndfrecjilojja`; the connector named `supabase_pilot` instead points to
staging `kvdunemnuqcvbhrlfnsh`. Connector names are not environment authority.
The pilot's migration-list call returned 69 entries ending at
`20260820200000_account_deletion_replayer_role_guard_v2.sql`, the same count and
last identity as the RC2 source. SQL-based checks failed with `Insufficient
scope`, so current participation-gate, deletion-recovery and installed runtime
contract attestation remain unverified. A matching migration-list head/count
is not a substitute for those checks or the ordered-identity digest.

Source inspection of RC2 confirms hosted API composition constructs the S3/KMS
journal writer during startup, and its lifespan reconciles Coach and deletion
state. Starting it against the real database is therefore not a read-only
connection probe. A secret-free configuration draft has the verified project
refs; credentials, journal destination and real origin are unresolved. No API
start, database change, AWS provisioning or backup configuration occurred.

### Single model turn through the RC2 service accepted (2026-09-07)

After the internal control-path acceptance, the user authorized one synthetic
model turn through that service. The new administrator handoff archive has
SHA256 `cd00a222bcb7ab41db8a942cb7dfcfd2ae615d617afa96f4dcbeda28ce8a9e34`.
It reuses the held RC2 service override and the prior direct-test fixture,
executes the actual socket client as API UID 995, and permits one execute frame
without retry. It checks the returned model identity when present, reply,
three completed data tools, snapshot integrity and cleanup. The pinned model
configuration does not independently identify a model when `model_reported`
is null.

The new client passed real local Unix-transport rehearsals against a fake
provider for success, provider failure, invalid trace and cancellation, with
exactly one execute and empty client/executor temporary directories each time.
Wrapper success and injected start/API/stop failures passed with substituted
systemd/host reads. Real dummy process groups exercised both graceful and
forced termination after a client timeout. No real model was called during
these local checks. The target's normal 180-second model limit remains;
the temporary service lifetime is 240 seconds and its API probe has a
210-second process-group watchdog plus a 10-second kill grace period.

Cleanup checks stopped services, removed runtime configuration, unchanged
persisted configuration and release link, absent analysis containers and restored
application temporary-directory entry sets. This does not claim removal of
native CLI cache or OAuth helper state.

The administrator subsequently ran the hash-verified archive on the VPS.
The supplied output reports `passed` for exactly one execute request through
the real service, with all three tools (`inspect_data`, `query_data`,
`run_python`) completed, three trace rows and a 994-character reply. The fixture
was synthetic, its snapshot was unchanged, and API temporary-file removal
passed. Configured model was `gpt-5.5`; `model_reported` was null, so the result
does not independently confirm model identity or delivered service tier.
Cleanup reported no failed checks: analysis containers and application temporary
files were cleared, the runtime override removed, services stopped and persisted
provider enablement left false.

Independent follow-up project-SSH reads confirmed API, executor, socket and
Caddy inactive and disabled with empty `DropInPaths`, the runtime override
absent, Docker/Hermes/Coach user manager active, no API-UID processes and only
the pre-existing user-manager/rootless-Docker processes under Coach UID 994.
This accepts one synthetic live turn through the installed systemd executor,
its native Codex/MCP path and isolated analysis tools on this machine/account.
It does not accept API HTTP/persistence, durable quotas, public TLS/browser
operation or general response quality. No extra model turn was sent during
follow-up checks; backups and domain setup remain deferred.

### Internal RC2 executor service accepted (2026-09-07)

The user authorized an internal systemd/socket test while deferring backups
and domain setup. Fresh project-SSH inspection found the API, Coach executor,
executor socket and Caddy inactive and disabled, with the installed executor
unit/socket matching the repository definitions. No service was started by
that inspection.

The administrator handoff temporarily selects the sealed RC2 release through
an override below `/run/systemd/system`, preserving the installed service
sandbox. It enables the executor only through a temporary environment file,
uses the actual API adapter as UID 995 to trigger socket activation and check
readiness, reserve/busy/release and malformed-request rejection, and checks
API denial of the analysis socket plus automation/filesystem and Coach/peer-UID
denial of the executor socket. No execute frame or model turn is sent. Cleanup
attempts both stops, override removal, unit reload and unchanged-state checks
even after a probe or cleanup-step failure. The persisted environment and
public release link are not changed; this is not an API or public deployment.

All 11 existing executor tests passed with local Unix-socket I/O enabled. The
new API probe also passed against the real local protocol server with a fake
provider; target UIDs and Docker-socket denial were simulated in that rehearsal.
Success, start failure, API failure, peer-probe failure and socket-stop failure
were exercised with real temporary override files and substituted manager/host
reads. Cleanup continued after the injected stop failure and reported failure
rather than claiming successful restoration. Those local rehearsals alone do
not prove the target host's systemd execution.

The administrator subsequently executed the independently reviewed handoff
archive with verified SHA256
`4cc2638b3441d1c3d18e755059a9ca9f9a1c3746a0b258291f66b7d3799f9868`.
The supplied output reports successful socket activation of the actual service
under Coach UID 994 and `ready` through the API adapter. Busy rejection,
reservation release, malformed-request rejection, API denial of the rootless
Docker socket, wrong-peer-UID rejection and automation socket denial all passed.
Cleanup reported no failed checks, removed the runtime override, stopped the
services and verified persisted provider enablement remained false. No model
request was sent.

Independent follow-up project-SSH reads confirmed all four application units
inactive and disabled with empty `DropInPaths`, the temporary override directory
absent, and system Docker, Hermes and the Coach user manager active. Only the
existing user-manager/rootless-Docker processes remained under Coach UID 994.
This accepts the installed systemd activation, control protocol, native readiness
and tested access boundaries. The subsequent synthetic model turn through
systemd is accepted above. API persistence and quotas, browser/TLS and public
deployment remain separate acceptance steps. Backups and domain setup are
still deferred by the user.

### Authenticated RC2 Coach smoke on the VPS (2026-09-07)

The administrator ran the independently reviewed readiness probe as Coach UID
994 against the installed RC2 runtime and protected executor configuration.
It reported `ready`, CLI `0.153.4`, configured model `gpt-5.5`, and persisted
provider enablement `false`, without sending a model request. Only native CLI
status was inspected; no raw OAuth state was exposed or copied by the diagnostics.

The administrator then ran the root-sealed live probe with SHA256
`f97a9f692268f6f892da346138ea73da72e2f760f08cd69a29dc6907116de754`.
Its supplied output reports `passed` for one direct Coach turn using only
synthetic data, bounded to 180 seconds. All three tools (`inspect_data`,
`query_data`, `run_python`) completed, producing three trace rows and a
1,149-character reply. Snapshot integrity, analysis-container cleanup and
temporary-file removal passed. GPT-5.5 and Fast were explicitly configured;
`model_reported` was null, so there is no independently reported model identity
or service-tier confirmation. The probe enabled dispatch only in memory;
persisted provider enablement remained false.

Subsequent independent project-SSH reads confirm API, executor, executor socket
and Caddy inactive, system Docker and Hermes active, and no remaining Codex
process under the Coach UID. This accepts the direct authenticated provider/MCP
path for this machine/account and fixture. It does not accept the systemd
executor/socket path, API persistence or quotas, public TLS/browser flow,
general response quality, or shared-account policy. Those release gates remain
separate; no second live turn was sent during the follow-up verification.

### Held RC2 installed with tool policy (2026-09-07)

PR #9's required CI completed with five successful jobs and two path-selected
skips; the user confirmed the exact protected fast-forward to
`18e681d2e584ea3913a79b7d87b207de883c1808`. Local annotated tag
`v0.1.0-pilot.1-rc.2` identifies that source. Its archive SHA256 is
`3719cbe717c0d3a6561fd052875d865f4e40d8524765c28b4f19162ba949f0c4`;
the source manifest SHA256 is
`526f0d63cc2ede53cbadbcf274c6f5954d3b1012a3e044b17110a49f61d13e5e`.
No remote tag publication is claimed.

The administrator ran the independently reviewed, root-sealed RC2 package on
the VPS after verifying its outer SHA256
`47559444e94e106f6c684768149f3b4df42edf08fe5f4aaf899c3601531daa16`.
Its output confirms source/helper hashes, real locked dependency installation,
the held release at `/srv/mylifegraph/releases/v0.1.0-pilot.1-rc.2`, and runtime
imports plus the fixed tool-policy hash under both API UID 995 and Coach UID
994. The root script's final seal and stopped-service checks passed; it did not
switch `current` or modify RC1. These privileged results come from the supplied
administrator output; the project SSH identity cannot traverse the release tree.

Subsequent independent project-SSH reads confirm API, executor, executor socket
and Caddy inactive, system Docker and Hermes active, Codex `current` at 0.153.4,
and no remaining build-UID process. This accepts the installed held candidate
and policy readability, not an authenticated provider turn or public release.
Login and direct live model/tool/event acceptance were subsequently exercised
in the scoped smoke above. Account/terms and privacy decisions, domain/TLS and
other public-release gates remain separate.

### Codex Coach tool authority (2026-09-06)

Task base is `fbdf39500bd55ba9c4f8cc002bdf583e6c0cd6f2`. The VPS has the
installed CLI 0.153.4 but its application/provider remain held. An actual CLI
run against a simulated loopback Responses endpoint inside a networkless
container exposed the old configuration's built-in apply-patch, search,
request-input and resource tools; the three data tools were deferred behind
tool search. No account, real model request or personal data was involved.
Exact-source review rejected PreToolUse hooks as a hard boundary because
failure cases can continue execution and CLI JSONL omits hook lifecycle events.

The implemented adapter uses the complete selected upstream GPT-5.5 metadata
with only its apply-patch/shell/tool-search fields changed and its empty
experimental-tool list retained. Its fixed hash is verified before readiness
and every dispatch. Actual data-agent wire capture from the implemented adapter contains
exactly the three data tools plus three resource helpers, with file editing,
web search, planning and user-input tools absent. The metadata's static model
manager prevents remote refresh from restoring those fields. The three resource
helpers remain visible, but the sole Coach server rejects all resource methods;
the event allowlist has not been expanded.
A separate actual wire capture for the implemented legacy response path
contained no model tools, preserving its no-MCP behavior.

Focused provider/MCP verification passed 100 tests with one intentional
real-image opt-in skip. New checks cover upstream metadata preservation,
missing/tampered/symlink/oversized/FIFO profiles, cached-readiness invalidation,
and hostile resource methods including a host-file URI with no file, snapshot,
trace or data-tool effects. The captured-base selector chose Source and Backend;
both passed, including 39 VPS tests, 16 backup tests and 1,691 backend tests with
two intentional skips. It did not select Flutter, Database or Browser for this
backend-only change. Documentation/diff checks also passed. This
implementation is local; it has not changed the immutable installed RC, started
the provider or authenticated Codex. Live response/event acceptance remains open.

### Requested Codex CLI 0.153.4 upgrade (2026-09-06)

Upgrade base is `15b6b6c66ca44d3a1b655edee36b84c7d79d6f46`, the local
package-installer fix; protected `main` and the installed held RC still identify
`73206e7aeb96fef018e86f54be5522a209fb7339`. The user requested the newest stable
CLI before installing 0.148.0. Official release metadata identifies 0.153.4,
published on 2026-09-04; its asset digest, official checksum-list entry and
downloaded x86_64 musl archive match
`a822187e1a2420c61c5926721bfbd878701ed95547c9bb0d4de4498a16ba1821`.
The complete layoutVersion1 package shape is unchanged. Manifest, executor
version pin, current examples and pin-specific tests now agree on 0.153.4;
generic version-validation fixtures and prior evidence retain their original
versions. The explicit Coach model remains `gpt-5.5` with Fast mode.

All 39 VPS tests and Ruff pass. A networkless Ubuntu check installed the actual
package twice under the isolated Coach UID for its version probe. Actual global
help, exec help and feature output pass the existing provider compatibility
parsers; its generated exec argv parses and its MCP configuration is accepted.
Inspection subcommands omit the exec-only `--strict-config` flag. The effective
feature view retains `unified_exec=true`, while `shell_tool=false` prevents
shell/unified-exec registration in the exact-tag source. Other non-removed
features are disabled except Fast. This is not proof of an exclusive three-tool
model surface: model-driven ApplyPatch and MCP-resource handlers are also
registered, as they were in 0.148.0. Do not enable the provider until that
existing integration gap has a proven control and live acceptance; event
rejection is unchanged. Full verification against the upgrade base passed:
39 VPS and 16 backup tests, 1,057 Flutter tests, 1,683 backend tests with two
intentional skips, Web, 24-file/486-assertion final-state pgTAP on isolated
PG15/PG17 and the normal local database, and all eight browser journeys without
retries. Documentation/diff checks pass as well.

The concrete root-sealed handoff was rehearsed with the actual package in a
networkless Ubuntu container: unexpected executor configuration drift was
refused before replacement, old files were backed up, and only the expected
CLI version changed in the preserved executor configuration. That wrapper's
systemd state reads were substituted in the container; real VPS state remains
separate evidence. Independent source/handoff review passed. The six-file
flat bundle is staged on the VPS and its outer transport hash matches
`77516d216ceeb783424749a65493fdd8570e55e6006ee4bfb3dbdf8d94dca55b`.
The administrator subsequently ran that exact package successfully: archive,
payload and prior-state hashes passed, Codex 0.153.4 installed, and the executor
version pin updated. Independent project-SSH reads confirm `current` points to
`/opt/mylifegraph/codex/0.153.4`, the version directory/main binary/code-mode
host are root-owned mode `0555`, and package metadata is root-owned `0444`.
Installed helper and manifest hashes match the reviewed inputs. API, executor,
executor socket and Caddy remain inactive; system Docker and Hermes remain
active, with about 27 GiB disk space free. The privileged installer output is
the evidence for its version probe/configuration update; the project SSH user
cannot independently read the protected executor environment. No OAuth login,
provider call or application activation is claimed. The tool-surface acceptance
gap above still blocks provider enablement.

### Codex package installer correction and VPS analysis acceptance (2026-09-06)

Task base is `73206e7aeb96fef018e86f54be5522a209fb7339`, the clean protected
`main` result of PR #8. Its complete manual CI passed all seven jobs; regular
PR CI passed its five selected jobs and legitimately skipped Web/Database.
The exact fast-forward succeeded after PR checks appeared in GitHub's rollup.
The manual run alone had been rejected by branch protection despite passing;
the manual-CI promotion instructions below are not proof of GitHub acceptance.

The user installed the local annotated RC `v0.1.0-pilot.1-rc.1` from that SHA
on the VPS through independently checked root-private source inputs. The
administrator-run analysis acceptance then passed final-path API/Coach imports
(UIDs 995/994), the release-bound rootless image build and synthetic MCP checks.
The image revision is
`4d47a6a1688e4706587f85027a6ebc35a98041e4a15b9b92aa7401e11c067ca9`;
its host-local image ID is
`sha256:6179930c000bc64ff45f131713fb768af13e1b34173b9152e5204200161bd245`.
Observed limits were 512 MiB memory, no swap, one CPU and 64 PIDs, UID 65532,
no capabilities, no-new-privileges, loopback-only networking and a read-only
root/snapshot. Host-file/environment access and a network connection were
denied; the snapshot stayed unchanged. Synthetic error and actual 30.3-second
timeout cleanup left no analysis containers. Final release-seal verification
passed; API, Coach executor and Caddy stayed stopped. These are scoped host
acceptance results, not memory/PID exhaustion, reboot, provider or public tests.

The subsequent genuine Codex archive rehearsal exposed a pre-existing installer
defect: the pinned `0.148.0` archive contains a package, not a standalone binary.
The correction on `fix/vps-codex-package-installer` retains the exact version,
archive checksum and manifest authority, validates the full fixed package and
metadata, and verifies every installed file before accepting a repeated install.
Four focused package tests and Ruff pass. A networkless Ubuntu rehearsal with
the actual official archive passed installation, the unprivileged exact-version
probe, repeat integrity and restrictive `umask 077`. Sidecar-only tampering was
rejected with the main binary and `current` symlink inode unchanged. The empty
probe home uses a disposable root-created `/var/lib` tree to satisfy Codex's
PATH-helper rules without touching real OAuth state. Independent review passed
after that correction. The full affected gate against the task base passed:
39 VPS tests, 16 backup tests, Flutter's 1,057 tests, FastAPI's 1,683 tests
(two intentional skips), Web, the 24-file/486-assertion final-state pgTAP suite
on isolated PG15/PG17 and the normal local database, and all eight browser
journeys without retries. No reset or remote migration ran. The corrected
installer is staged but has not been installed on the VPS; no login has occurred.

### Release candidate and local analysis image (2026-09-06)

The reviewed access/runtime work is committed locally as
`70fddd6d24a8cd0a1692da127181df82a00766a0` on `setup/vps-project-access`, based on
`3693aeca71f78b9805c9fb953f0c58541d522981`. The independent candidate review found
no source blocker; two stale documentation statements were corrected before
commit. Runtime/application code is unchanged from the completed Full run
recorded below. This follow-up runs Docs/diff hygiene and explicit real-image
checks rather than repeating unchanged broad product suites.

The existing image preparation script built the source-bound local image with
revision `4d47a6a1688e4706587f85027a6ebc35a98041e4a15b9b92aa7401e11c067ca9`.
Its local Docker image ID is
`sha256:f58b777c46f7faedf2590a644106f4b5d1d8c1d8af80a40a2b1bedf8fc6aee3c`;
this is an image ID, not a published registry-manifest digest or RC artifact.
The existing opt-in real-image pytest passed (one test): synthetic snapshot
queries succeeded, snapshot/host-file writes or reads were denied as appropriate,
the host environment was absent, networking was inaccessible, and cleanup passed.

A supplemental real-container probe through the existing MCP executor observed
UID 65532, zero effective capabilities, `NoNewPrivs=1`, a read-only root mount,
only the loopback interface, `memory.max=536870912`, `memory.swap.max=0`,
`cpu.max=100000 100000`, and `pids.max=64`. Synthetic error cleanup passed; an
actual endless program hit the host's 30-second deadline in 30.21 seconds and
was removed. The snapshot remained unchanged and no analysis test container
remained. This is local Docker evidence, not VPS rootless-container, provider,
reboot or public-release acceptance; memory/PID exhaustion stress was not run.

Read-only GitHub inspection found `main` still at the base commit above, with
all seven required CI checks, strict status checks and administrator enforcement;
force pushes/deletion remain blocked and PRs are optional. No repository ruleset
was returned, and the required `pilot-release`/`pilot-backup` environments were
not present in the environment listing. Their release-authority configuration
must be completed separately before those protected release operations.
The working branch has not been pushed and no candidate CI run or RC tag/source
bundle is claimed. The official source-bundle helper still requires an annotated
tag on the exact clean commit contained in reviewed `origin/main`.

### Runtime foundation host acceptance (2026-09-06)

The user applied the independently reviewed, root-sealed runtime package on
`openclaw-01`. Installer SHA256 was
`5de96e256726ad56166ed8a7de83fc067e454f1f457d0df4e446af9fb1071bc7`;
the copied manifest SHA256 was
`27547dc00a2e98e31bec96629c9bfb58a66b59e0f50d08750c8b976766129cef`.
The installer reported successful completion after its rootless/cgroup capability,
socket ownership, API/deploy/automation socket-denial and existing-Docker checks.
Those installer checks are distinguished from the subsequent direct SSH evidence.

Read-only verification as `mylifegraph-agent` independently observed Caddy
2.11.4, the existing system Docker still active at PID 1200, and Hermes active.
The Coach user manager was active with `MemoryMax=2147483648`,
`CPUQuotaPerSecUSec=2s`, and `TasksMax=512`. Its kernel cgroup files contained
`memory.max=2147483648`, `cpu.max=200000 100000`, and `pids.max=512`, with
`cpuset cpu io memory pids` available. The running rootless dockerd PID 451065
belonged to `/user.slice/user-994.slice/user@994.service/app.slice/docker.service`,
beneath that limited manager. Its user-namespace maps bound inner UID/GID zero
to host UID 994/GID 980, with the remaining 65,536 IDs starting at 427680.
The project automation socket connection raised the expected `PermissionError`.

Caddy, API, Coach executor/socket and disk-monitor timer were all inactive and
disabled. No HTTP/HTTPS or public Docker listener appeared; SSH and the existing
loopback listeners remained. About 6.6 GiB RAM was available. The independent
review accepted this scoped interpretation and requested the daemon cgroup
membership check, which then passed.

This accepts installed runtime foundations and configured aggregate kernel
limits, not a complete application release or stress proof. Real analysis-image
execution, per-container resource/network/filesystem isolation, cleanup,
daemon restart/reboot, provider login, deployment and TLS acceptance remain
open. This follow-up changes evidence documentation only; Docs and diff hygiene
cover it, while the prior Full run covers unchanged runtime/application code.

### Runtime foundation preparation (2026-09-06)

The runtime follow-up retains task base
`3693aeca71f78b9805c9fb953f0c58541d522981`. Read-only VPS inspection confirmed
the existing Ubuntu Docker engine and an APT simulation with six additions,
zero upgrades, and zero removals. No runtime package was applied during that
local preparation phase; the later host acceptance is recorded above.

An independent review/fix/retest loop corrected the rootless executable PATH,
aggregate limits on the root-owned user-manager cgroup, post-APT venv probing,
explicit permission-denial detection, startup cleanup coverage, child daemon
notification and user D-Bus dependencies. The final independent source review
reported no remaining material finding. Local Ruff, 35 VPS tests and the
Ubuntu installation rehearsal passed. The rehearsal verifies actual account/
file permissions, pinned Caddy parsing, preview/stale-confirmation behavior,
held application files, socket denial and exact no-op replay. Its kernel,
AppArmor, service-manager and Docker-capability substitutes do not prove live
rootless startup or cgroup enforcement; those remain target-host acceptance.

`RESET_DB=false APPLY_MIGRATIONS=false npm run verify:affected -- --base-ref
3693aeca71f78b9805c9fb953f0c58541d522981` selected Full and passed on the corrected
source: Source/Docs/Visual, 35 VPS tests, 16 backup tests, Flutter analysis and
1,057 Flutter tests, FastAPI Ruff and 1,683 tests with two intentional skips,
the Web build, isolated migration/restore/replay checks, and all eight browser
journeys without retries. The 24-file/486-assertion pgTAP corpus passed on both
pinned majors and the normal local database. Normal migration history matched;
no reset or normal-database migration was performed. Browser test-user/process
cleanup completed. The final evidence-only documentation update is checked with
Docs and diff hygiene separately. This is runtime preparation evidence only;
public services, provider login, release installation and remote resource
enforcement are not claimed.

### Project VPS access acceptance (2026-09-06)

After local preparation below, the user separately approved the package upload
and ran the root-sealed preview/apply on `openclaw-01`. The applied installer
SHA256 was `ea549cba80e2997ca1a884ccda8642a6e0a0ba373652b22a096d5d2b4282c0c0`.
This supersedes the preparation-only host status for the access stage, not the
application release gates.

A subsequent real SSH connection authenticated as `mylifegraph-agent` using
its dedicated key with `IdentityAgent=none`, `IdentitiesOnly=yes`,
`BatchMode=yes`, and strict known-host verification. The observed UID was 1004,
with only its primary group and `mylifegraph-work` supplementary membership.
Create/read/delete of an exact temporary workspace file passed and left no file.
Noninteractive `sudo true` was denied. Directory traversal was denied for
`/root`, the existing `ops`/`agent` homes, both personal project homes, and the
API/Coach/deploy private state directories. Writes to the root-managed agent
authorized-key file, project SSH configuration, and host Docker socket were
denied. An SSH attempt to `ops` using only the project key was denied.

All seven project accounts were visible through NSS. Gregor, Matthias, deploy,
API, Coach, and build retained `nologin`; only project automation had a Bash
shell. Both `hermes-gateway.service` and `ssh.service` reported active. These
are scoped access checks, not a complete audit of other applications or proof
of VM-like isolation. No package installation, application service, domain/TLS,
provider login, rootless Docker setup, or deployment permission is claimed.
Only the documentation evidence changes in this follow-up require Docs and
diff hygiene; the previously completed Full run still covers unchanged code.

### Project VPS access preparation (2026-09-06)

This task captured clean base `3693aeca71f78b9805c9fb953f0c58541d522981`.
The initial project-account bootstrap work was local preparation only. Its separate disposable
Ubuntu 24.04/OpenSSH rehearsal passed preview non-mutation, stale-confirmation
denial, real per-user SSH login, private-path/managed-key boundaries, sudo
denial, no-op replay, later Matthias key enrollment and account-drift refusal.
The rehearsal substitutes only SSH service reload with SIGHUP; it does not prove
VPS/systemd installation, provider access or public deployment. The actual VPS
was not changed during that preparation phase; subsequent access acceptance is
recorded above.

`RESET_DB=false APPLY_MIGRATIONS=false npm run verify:affected -- --base-ref
3693aeca71f78b9805c9fb953f0c58541d522981` selected Full and passed: source and
documentation/visual gates, 25 VPS tests, 16 backup tests, Flutter analysis and
1,057 Flutter tests, FastAPI Ruff and 1,683 tests with two intentional skips,
the debug Web build, and all eight browser journeys without retries. Normal
local migration history matched; no reset or normal-database migration was
performed. Isolated migration/restore/replay gates and the 24-file/486-assertion
pgTAP suite on both pinned majors and the normal local database passed. Browser
test-user and process cleanup completed. The final evidence-only edit to this
document is checked separately with Docs and diff hygiene.

### Scoped simplification (2026-09-05)

This task captured clean base `6384f8a7372364bd86de2b1e3bd774aa17dee13f`
and prepared its code candidate at
`e75125dc81f708c3725636d5afff12e16151d328` on
`simplify/maintenance-and-verification`. The seven bounded fixes and subsequent
Settings-copy correction each completed independent read-only review; review
findings were corrected and reviewed again before their local commits.

`RESET_DB=false APPLY_MIGRATIONS=false npm run verify:affected -- --base-ref
6384f8a7372364bd86de2b1e3bd774aa17dee13f` selected Full and passed:
Flutter analysis and all 1,057 Flutter tests; FastAPI Ruff and 1,683 tests with
two intentional skips; the shared source/documentation/visual gate; and the
debug Web build. The first Full attempt found one Account Controls assertion
affected by unnecessarily reworded budget help. The correction preserved the
original truthful wording, removed only the obsolete marker promise, and added
focused assertions before the successful complete rerun.

Normal local history matched all 69 repository migrations. No migration was
applied to, and no reset performed on, the normal local database. The separate
Goal, Exam Health, Multi-Exam, and pinned PG15/PG17 transition checks passed.
The complete pgTAP suite passed 486 assertions in 24 files on each pinned major
and the normal local database; the PG17 owner/ACL restore and deletion replay
also passed. Browser run `20260905T070556Z-1355173` passed all eight journeys
without retry and completed run-owned Auth and process cleanup.

These results supersede the earlier dated entries below for this code
candidate. They are local evidence, not hosted CI, remote migration, provider,
or deployment evidence. The final baseline-only documentation update is
verified separately with Docs and diff hygiene.

### Targeted maintenance (2026-09-04)

This task captured clean base `71164bb28b13bb5c361af3c466c6f76c00169203`.
Its working-tree changes share the local/CI source gate, correct Planner
timezone display/input/conflicts, retain visible Assignment Series exact
recovery, and translate Deadline-source Planner conflicts. Each code package
has passed a separate independent review and its focused diagnostics. On
2026-09-04, `npm run verify:affected -- --base-ref
71164bb28b13bb5c361af3c466c6f76c00169203` selected and passed the Full lane:
Flutter analysis and all 1,115 tests; FastAPI Ruff and 1,683 tests with two
intentional skips; the shared source/documentation/visual gates; and the debug
Web build. An initial Fast attempt found a banned phrase in an internal code
comment; its comment-only correction and the complete Full rerun passed.

The normal PostgreSQL 17 migration history matched all 69 repository versions;
no migration or reset was performed. Pinned isolated PostgreSQL 15 and 17
full-chain checks and the normal database each passed 486 pgTAP assertions in
24 files, including the new cap/replay fixture. The PG17 owner/ACL-preserving
restore and deletion replay also passed. Browser run
`20260904T213333Z-1058142` passed all eight journeys without retry and completed
all run-owned Auth and process cleanup. This is evidence over the local
uncommitted candidate, not a release or deployment. Earlier dated runs below
do not prove these changed files.

The direct project-scoped Supabase MCP was used for read-only checks on
`oscrunlndfrecjilojja`: its 69 listed migration versions exactly match the
repository through `20260820200000`. The Security Advisor reports one warning
for [disabled leaked-password protection](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection).
The Performance Advisor reports 16 legacy CamelCase RLS-initplan warnings,
29 unindexed-foreign-key notices, and 70 unused-index notices. These notices
are not a measured query-performance regression or permission to change indexes.
The MCP table summary reports RLS enabled for all 66 listed public tables;
that flag alone does not prove row isolation or least-privilege grants.
The MCP refused the aggregate SQL inspection with `Insufficient scope`, so
matching migration identities do not attest live function bodies or grants.
The separate staging target was not inspected through this project-bound MCP;
no Vercel MCP was available to inspect current deployments. No remote mutation,
deployment, provider call, or credential retrieval was performed by this task.

### Earlier recorded evidence

The preceding Vercel-build-fix candidate's task base was
`3def90d2ed84b0c22c2541329077c8a012c3c3dc`, the protected-`main` result after
PR #3 removed the standing external-account approval requirement while
retaining the technical branch protections. That base contains the reviewed
promotion merge `f9198ce2a9560916e8d3c440ea31a6097a651fef` plus the bounded
Supabase-runner diagnostics, image-identity fixes, and checkout-complete CI
toolchains, including the shared exact ECR/GHCR allowlist for validated running
and explicitly requested isolated Postgres images, and pins every Android CI,
staging, and release workflow to guarded Java 21. It also removes the optional
`rg` runtime dependency from database harness error, role, archive, and source
classification in favor of baseline `grep`. The post-base correction makes
fresh database CI fetch both pinned PG15/PG17 compatibility images before the
gate instead of relying on the normal stack's different PG17 image. The
promotion merge integrates
GitHub `main` commit `87277e704f318bc569d12c88d665759a22eda2f1`
without rewriting either history. Its captured-base selector chooses the Full
lane. The complete captured-base Full selector passed on 2026-08-21: Flutter analysis passed with
1,100 tests, FastAPI Ruff passed with 1,681 tests and 2 intentional skips, and
the debug web bundle built successfully. The source group in the same Fast run
passed the documentation, visual, E2E-split, VPS, backup, Vercel, Android,
Turnstile, staging, participation-operator, and local-safety gates. The normal
PostgreSQL 17 migration history already matched all 69 repository migrations;
the run neither reset the database nor applied SQL. The Database gate passed
against that normal PG17 state and the pinned isolated PG15/PG17 full chains,
including the PG17 owner/ACL restore and deletion replay. Full selector browser
run `20260821T150712Z-550816` passed all eight independent UI journeys without
retry and with exact run-owned Auth cleanup. This is a pass over the local
merge candidate selected from the captured base, not a tagged or deployed
release identity.
The Vercel fix's captured-base selector again chose the Full lane and passed on
2026-08-23. Flutter analysis and all 1,100 tests passed; FastAPI Ruff and all
1,681 tests with 2 intentional skips passed; documentation/source guards, the
debug Web build, the normal PostgreSQL 17 history, pinned isolated PG15/PG17
chains, restore/deletion replay, and all database assertions passed. Browser
run `20260823T164225Z-1487184` passed all eight independent journeys without
retry and removed every run-owned Auth identity. This local evidence includes
the SHA-bound hosted identity change and the Vercel build-user tool-trust fix;
it is not by itself a successful provider deployment claim.
GitHub PR #2 then ran all seven protected required checks against source head
`76fa77097dfae53b7d571523b262a8c96acc7ead` in Actions run `32496871368`:
classification, documentation/visual contracts, Flutter/Android, complete
FastAPI, debug web, fresh migrations/pgTAP, and full browser E2E all passed.
The PR merged normally without an administrator bypass on 2026-08-23, producing
protected `main` commit `f1556bc7a4aac8d0d00228428e9f05e668fb0671`.
PR #3 then produced protected `main`
`3def90d2ed84b0c22c2541329077c8a012c3c3dc`. The linked MyLifeGraph Vercel
project's Production deployment `dpl_9KsQf5crXUpQuF18TEAEXvqrjWoy` failed
before Flutter with the filtered provider error
`system tool ownership is invalid: node`. The repository check had incorrectly
required root ownership even though Vercel's version-managed Node binary is
provider-owned rather than root-owned. The current fix keeps Git, curl,
sha256sum, and tar root-only and gives only the exact resolved
`/node24/bin/node` path plus its two consistently owned provider parents an
exception.
It additionally requires Node major 24, regular/executable tools, refusal of
checkout/temp/home paths, no group/world-writable tool or parent, and the clean
public child-environment allowlist. It also derives the Web build SHA and `main-<SHA>`
or `preview-<SHA>` identity from Vercel's exact provider context instead of a
mutable project value or an annotated tag. PR #4 Preview deployment
`my-life-graph-qxrknizc4-my-life-graph-s-projects.vercel.app` from source
`1010607` reproduced the same ownership error and proved that Vercel's Node
owner is also distinct from the build shell EUID. The follow-up therefore
keys its exception only to the exact resolved provider path, consistent
non-root parent ownership, safe modes, and Node 24; executable negative tests
deny non-root Git/download/checksum/archive tools, wrong Node paths or parents,
foreign owners, and writable modes. Preview deployment
`dpl_4MJ7MY6pjBgptLGznyGWHetoFaXf` from the resulting source `e3737c0` then
passed Node trust, checkout identity, and the pinned Flutter archive checksum.
It exposed the next provider mismatch: root-run tar retained the archive's
numeric Flutter owner, so Git refused the extracted temporary SDK as dubious
ownership. The current follow-up extracts the checksum-verified SDK with
`--no-same-owner`; it does not broaden Git `safe.directory`. A new successful Production build
is not claimed until the protected PR merge and live provider verification.
No successful tagged artifact or VPS/Android deployment is claimed.
The pre-domain VPS-handoff task captured base
`bd963d97b6173c096a1ff1bd7bca058aaf6b75f6`; its working-tree selector chose
the Full lane and passed on 2026-08-26. Flutter analysis and all 1,100 tests
passed; FastAPI Ruff and 1,681 tests with 2 intentional skips passed; the debug
Web build, normal PostgreSQL 17 state, pinned isolated PG15/PG17 full chains,
restore/deletion replay, and all database assertions passed. Browser run
`20260826T081628Z-98397` passed all eight independent journeys without retry
and removed every run-owned Auth identity. The same task's focused source gates
passed 16 VPS tests, 16 backup tests, the Vercel and Android release guards, and
documentation consistency. This is local default-off deployment/readiness
evidence only; it does not prove a domain, remote pilot project, target VPS,
Codex account permission/login, live provider, signed APK, or deployment.
The former
2026-08-19 counts belong to the pre-Coach-V4/pre-hosting predecessor and are
retained only in
[Verification History](verification-history.md); they do not prove this tree.

Current 2026-08-26 repository evidence includes 16 VPS tests, 16 backup tests,
3 Vercel-release tests, 5 Android-release tests plus the static Android guard,
documentation consistency across 96 Markdown files and 82 FastAPI routes, the
complete Fast suites above, and the debug web build containing the Turnstile
assets. The tracked, checksum-verified Gradle 8.14 wrapper also completed the
Android `testDebugUnitTest` and `lintDebug` gate successfully on Java 21. The
Android source guard requires that same exact Java version in CI, staging, and
release workflows so Android 36/Robolectric tests cannot regress to the
unsupported Java 17 runner. The normal local
PostgreSQL 17 database and pinned, physically separate
RAM-only PostgreSQL 15 and 17 runs apply the complete 69-file repository chain.
The Recommendation transition suite passed 53 assertions on both pinned
majors, the real multi-session Coach harness passed global 15-of-16 dispatch
admission, 5-of-6 per-owner UTC admission, exact replay, and reconcile/delete
interleavings, and an intentionally compromised pre-existing
deletion-replayer role was refused before its first grant. After trusted
isolated cleanup, PG15 created the exact role without membership while PG17
created only its bootstrap-granted, ADMIN-only creator edge with `SET` and
`INHERIT` disabled. The complete final-state pgTAP corpus passed 475 assertions
in 23 files on pinned PG15, pinned PG17, and the normal PG17 database. The PG17
lane additionally passed a full owner/ACL-preserving dump/restore into a second
RAM-only target and a restored deletion replay. This is local
migration/concurrency/recovery evidence, not remote migration state.

A separate pre-migration rehearsal used the confirmed Staging PostgreSQL 17.6
source at its 59-migration
`20260815082606_coach_byok_completion_dispatch_v1.sql` boundary. It restored the
captured application plus managed Auth/Storage schema into a disposable PG17.6
target, applied the ten recovery migrations to the 69-file head, and matched
raw DDL plus ACLs against an independently migration-built PG17 reference. The
role guard and required deletion-replay transition also passed. This local,
ignored plaintext rehearsal set is pre-migration safety evidence only: it is
not an encrypted off-host Restic snapshot, contains no Management-API Auth
configuration inventory, and did not exercise an off-host deletion journal.

After that rehearsal, independent review, and the full local gate, the user
authorized the exact ten-migration Staging apply from migration-source commit
`2723ab641518e4cd4e68f2f0a45e055926f55f4b`. Supabase CLI 2.107.0 first
reconfirmed project ref `oscrunlndfrecjilojja`, the 59-migration remote
boundary, and an exact ten-file dry-run. The push completed through
`20260820200000_account_deletion_replayer_role_guard_v2.sql`; the post-push
linked listing matched all 69 repository versions and a new dry-run reported
the remote database up to date. A newly authenticated direct Supabase-MCP audit
then passed the PG17.6 Hosted Database Contract, prepared-deletion guard,
version-aware deletion-role attributes/membership, postgres global/public
default-ACL boundary, six-table explicit-grant set, and zero-row classic/vector
Storage inventory. It also confirmed that the participation gate remains off.
The aggregate MCP result is `post_migration_pass=true` and
`overall_pass=false` solely because the Advisor clear-flags are false. Provider
findings remain: leaked-password protection is disabled; 16
RLS-initplan performance warnings belong to retained legacy CamelCase policies;
and 29 unindexed-FK plus 70 unused-index notices are informational. This is
Staging database evidence only; no application, Auth-setting/provider, VPS,
Vercel, or public-pilot deployment is claimed.

On 2026-08-26 the user explicitly reassigned that inspected project
`oscrunlndfrecjilojja` as the real-data pilot candidate and the separately
created pristine project `kvdunemnuqcvbhrlfnsh` as staging. Fresh direct MCP
aggregate checks found the pilot candidate still on PostgreSQL 17.6 with the
exact 69-migration head, one non-scenario Google identity, one profile, two
Daily Logs, three Schedule Items, zero Scenario users, and no accepted pilot
participation. Its Security Advisor still has the single leaked-password
warning. The new staging target has PostgreSQL 17.6, zero users, identities,
public tables, application migrations, or Storage rows, and zero Advisor
findings. These were read-only checks; they do not prove identity ownership,
staging bootstrap, hosted keys/Auth settings, backup/restore, two-user
isolation, Vercel, VPS, or public release.

The hosted-role source task captured base
`fcbf76e4201909783c682e0fef7109ff00d4da1b`; its affected selector chose the
Full lane and passed on 2026-08-26. Flutter analysis and all 1,100 tests passed;
FastAPI Ruff and 1,681 tests with 2 intentional skips passed; documentation,
source, debug Web, normal PostgreSQL 17 history, pinned isolated PG15/PG17
chains, 23-file/475-assertion pgTAP, owner/ACL restore, and deletion replay all
passed. Browser run `20260826T161609Z-816225` passed all eight independent
journeys without retry and removed every run-owned Auth identity. This proves
the local ref-guard/documentation change from the captured base, not the
pending remote staging bootstrap or any deployment.

| Lane | Latest recorded evidence | Scope limit |
| --- | --- | --- |
| Current VPS/backup/Vercel/Android source gates | The captured-base rerun passed on 2026-08-26, including the default-off shared-provider templates and Vercel identity/environment/secret-isolation guards; Docs passed across 96 Markdown files and 82 FastAPI routes. Current evidence includes VPS 16, backup 16, Android 5 plus its static guard, and the earlier checksum-verified Gradle 8.14 `testDebugUnitTest`/`lintDebug` pass. | Templates/unit and local JVM/lint checks only; the observed Vercel failure is provider evidence, but no successful new deployment, VPS, signing-key, APK-device, or physical Focus Protection execution is claimed. |
| Current Flutter/FastAPI/Web | The 2026-08-26 captured-base Full pass includes Flutter analysis and 1,100 tests, FastAPI Ruff and 1,681 tests/2 skips, and the debug web build. Browser run `20260826T081628Z-98397` passed 8/8 journeys without retry and with exact cleanup. | Local browser/fake-provider evidence only; no successful hosted public-origin or real-provider claim. |
| Current database | Normal PG17 plus pinned RAM-only PG15/PG17 69-migration runs again passed on 2026-08-26, including both 53-assertion transition proofs, hostile pre-role refusal/safe clean retry, real multi-session Coach races, 23-file/475-assertion final-state pgTAP, and PG17 owner/ACL restore plus deletion replay. The pilot candidate has the matching 69-migration head; the assigned staging target is pristine at zero migrations. | Hosted evidence is read-only role-assignment/inventory evidence only; staging bootstrap, encrypted off-host restore/replay, Auth configuration, and real public operation remain unproved. |
| Historical pre-migration restore | Confirmed PG17.6/59-migration dump from the then-Staging project restored to disposable PG17.6, advanced to 69, matched strict DDL/ACL reference, and passed role/deletion-recovery postconditions. | Local ignored plaintext rehearsal only; no off-host Restic, Management-API Auth-config inventory, or deletion-journal replay claim. |
| Historical browser/Android/local-provider/staging | See Verification History and the dated remote staging section below. | Historical evidence only; never a claim about this checkout. |

Product lanes above remain lane-specific evidence; they are not permission to
claim remote migration state, deployment, installed-device behavior,
push/background delivery, model availability for another account, participant
results, or longitudinal outcomes.

This section is the sole current source for exact test counts, commit ids, E2E
identities, and checkout evidence. Other current documents link here instead of
copying those values.

## Task Base And Affected Selection

Capture the task base before the first change:

```bash
git rev-parse HEAD
```

Run affected selection only with that captured commit:

```bash
npm run verify:affected -- --base-ref <task-base-ref>
```

The wrapper fails closed when `--base-ref` is absent or invalid. It combines
the committed diff from `<task-base-ref>` through current `HEAD` with staged,
unstaged, and untracked paths, classifies them, prints the selected gates, and
runs those gates. Passing `HEAD` covers only current working-tree changes; once
the task creates commits, it omits the earlier committed portion of the task.
Always retain the commit captured before work began.

Expected path selection is conservative:

- documentation-only paths select Docs and Visual;
- ordinary backend paths select Source and Backend;
- ordinary Flutter paths select Source, Flutter, and Web;
- the exact `app_spacing.dart` and `app_radii.dart` files below
  `apps/mobile/lib/core/constants/` also select Source, Flutter, and Web locally;
- Auth, routing, core, configuration, schema, mixed-stack, or unknown paths
  otherwise retain Full. Adding such a path to a presentation-only change
  broadens the selection to Full.

These narrower commands apply locally. Path categories and all CI selection
outputs remain unchanged, including Full E2E for the two core constants.

## Verification Levels

Project account/bootstrap unit tests run in `npm run verify:vps` and the Source
gate. The optional real Ubuntu SSH rehearsal and its exact isolated Docker
commands are documented in [Project access bootstrap](../deploy/vps/ACCESS.md).
Neither path uses a VPS, real SSH credentials, database, or provider account.

Use the lowest level that covers the complete change.

| Level | Command | Purpose | Destructive |
| --- | --- | --- | --- |
| Docs | `npm run verify:docs` | Documentation tests, links, routes, current versions, owner coverage, current claims, and docs-impact rules. | No |
| Visual | `npm run verify:visual` | Frontend visual-system tests and source contract. | No |
| Source | `npm run verify:source` | Shared documentation, visual, shell, deployment, and source contract checks used locally and by CI. | No |
| Release retention tests | `npm run verify:release-cleanup` | Isolated release and build cleanup fixtures cover publication failure, drift, links, tracked outputs, Gradle protection and repeat runs. No real GitHub publication or service changes. | Deletes only disposable fixture outputs. |
| Affected | `npm run verify:affected -- --base-ref <task-base-ref>` | Classifies every task path and runs the required gates. | Depends on selected gates; never grants reset authority. |
| Fast | `FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run verify:fast` | Docs/visual/source checks, complete Flutter analysis/tests, complete FastAPI checks, and diff hygiene. | No |
| Flutter | `npm run verify:flutter` | Flutter dependency resolution, analysis, and the complete Flutter suite. | No |
| Backend | `npm run verify:backend` | Python compilation, Ruff, and the complete FastAPI suite. | No |
| Web | `FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run verify:web` | Builds the Flutter debug web bundle. | No |
| Database | `npm run verify:db` | Requires matching local migration history, runs the isolated transition harnesses including the pinned PG17 migration/restore/replay lane, then the complete normal-local pgTAP suite. | No |
| Reviewed migration apply | `APPLY_MIGRATIONS=true npm run verify:db` | Applies reviewed pending local SQL, rechecks history, then runs database verification. | May change or delete local rows. |
| Full | `FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run verify:full` | Runs Fast, Database, Web, and all browser journeys. | No reset; browser tests create and remove exact local users. |
| Browser smoke | `FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run e2e:web:smoke` | Runs four representative independent UI journeys. | No reset; removes exact test users. |
| Browser full | `FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run e2e:web:full` | Runs all eight independent UI journeys. | No reset; removes exact test users. |
| Demo seed | `npm run seed:demo` | Recreates only the four named local demo accounts. | Destructive only to those local demo identities. |

`FLUTTER_BIN` falls back to `flutter` and may be set to another executable by
the caller. Do not document or commit a workstation-specific SDK path.

## Documentation And Visual Gates

Run the documentation gate for every repository documentation change:

```bash
npm run verify:docs
```

It runs the documentation regression tests and the live consistency checker.
The checker validates:

- Markdown links and anchors;
- the strict sorted `docs/current-contracts.json` schema;
- every registered code selector and owner version;
- exhaustive named Flutter/FastAPI version-pair coverage within the registry's
  scope;
- the latest migration owner;
- documented FastAPI routes and methods;
- centralization of current checkout evidence;
- known superseded current-state claims.

Changed-code documentation ownership is reported separately as non-blocking
review hints when an owning document is absent from the diff. Review whether
behavior, contracts, commands, or guarantees actually changed; update affected
documentation or briefly explain why it is still accurate in the fix report.
A hint is not a consistency error and does not require a cosmetic document edit.
Missing registered owners, code/owner version mismatches, broken links, route
contradictions, and the migration inventory still fail the gate.

The docs-impact checker compares uncommitted local changes with `HEAD` by
default. CI supplies `DOCS_BASE_REF` so committed pull-request changes are also
included. For whole-task product-gate selection, use the captured task base with
the affected command above; these are related but distinct comparisons.

Run the visual contract separately when selected:

```bash
npm run verify:visual
```

It pins the local font/icon/brand foundation and rejects uncontrolled Material
icons, gradients, colors, radii, fonts, and route-local text styles. It does not
replace viewport screenshots, accessibility checks, or human visual review.
The hosted equivalent is the `docs-visual` job in
[`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

## Current Version Coverage

Exam Plan Health is tracked as shared named `exam-plan-health-v1`. Focused
verification covers strict FastAPI/Dart envelopes, exact threshold boundaries,
shared Exam priority and consumers, Focus/reservation arithmetic,
Calendar-window and DST Unknown behavior, owner-derived GET/preview routing,
untruncated one-RPC parsing, Flutter Guest/Mock zero-call guards, editor preview
generation races, Preparation values, Planner combined-empty semantics, Today
non-green filtering, transport-vs-Unknown copy, and 320 px/200% layout.
The focused boundary also covers block-linked versus proposal-time Focus
credit, retained 120-block exhaustion, previous-day overnight and DST anchors,
new/existing preview identity and base revision, Health independence from an
overfull legacy feed, Assignment Series exact-retry invalidation, and previous-
value Async loading/error states.

Multi-Exam balancing is tracked as shared named `multi-exam-plan-v1`.
Focused verification covers strict union/key/revision/change-axis parsing,
explicit target/revision binding, retain-and-supplement and target-only stages,
exact cardinality/tie ordering and search-limit failure, unchanged-plan
canonicalization, single-plan one-time adoption, batch list/detail/confirm/
cancel routing, immutable exact retry across same-principal refresh and
transient Auth error recovery, terminal
proposal replay conflict, stale/saved-refresh confirmation authority, all
competing batch-child mutation guards, shared mutation gating, deep-link/detail
recovery under failed/limited or late bounded feeds, selected-detail versus
list-detail success/error race ordering with source-bound retry authority,
fail-closed DST conversion, valid current-profile IANA confirmation authority,
Guest/Mock zero calls, and populated
narrow/large-text presentation. Backend API/service/repository tests cover
owner-derived identity, one-snapshot authority, total planner-evaluation bounds,
stable `55P03`/`40P01` conflict mapping, learned-timing permission/provenance
CAS, all-or-none result handling, and request replay.

Today Full week is tracked as shared named `today-week-agenda-v1`. Focused
backend coverage proves bearer-derived ownership, exact profile-local
Monday-through-Sunday bounds, one call per source seam, dedicated bounded
owner/range queries and fixed non-rowwise relation reads, canonical
current-revision Preparation credit/lifecycle, current Calendar-import
authority, disconnected-empty and stale-unavailable behavior, all seven
categories/actions, independent partial failure, route-wide profile/timezone
`503`, and DST fold/gap behavior. Focused Flutter coverage proves the strict
temporal envelope including overflow-component rejection and valid fractional
offset timestamps, the identity/action/status union, no device-local time
conversion, guest zero calls, lazy open/retry, midnight-safe Habit navigation,
source-partial rendering, current action mapping, whole-row actionable
semantics and two-pixel schedule-row/accordion keyboard focus rings,
two/two-and-a-half-card mobile widths,
weekend clamp, day snap and week bounds, the 208-pixel seven-column threshold,
dense 320 px/200-percent layout, refresh mapping, and independent 44/24-pixel
information/accordion controls. The old two-source rating/`fullyRated` week
projection is not compatibility behavior; Today at a glance remains unchanged.

The generic Today Recommendation and Decision Feedback retirement is verified
across FastAPI route composition, strict scheduler input, Briefing V2, Weekly
Review V3, Account Export V6, Personal Snapshot V3, Coach prompt V4/context V3,
Flutter provider/surface absence, notification source parsing, and preserved
Sleep Recommendation/Skillset/Insight/Memory/controlled-Coach concepts. The
isolated migration proof uses two owners, a real concurrent lock timeout with
SQLSTATE `55P03`, rollback residue checks, exact structured sanitization,
content-free Coach tombstones with usage retention, current writer/grant/RLS
checks, and the complete final-state pgTAP suite. Historical immutable
Recommendation transition tests remain source evidence but are not current
product-surface evidence.

The [contract registry](current-contracts.json) is the source for exact current
versions, code selectors, and their contract, persistence, or operational owners.
This runbook describes verification coverage rather than maintaining a second
version table. General READMEs, architecture/product overviews, development and
verification runbooks, and copy/visual guides are not mandatory locations for
repeating version identifiers. Their behavioral documentation still needs to
stay accurate when the behavior it describes changes.
Operational READMEs that define a compatibility boundary, such as the backup
journal contract, remain registered owners.

Feature contracts remain the complete wire-format and compatibility authority.

## Fast Verification

Run the standard non-destructive source gate from the repository root:

```bash
FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run verify:fast
```

`npm run verify` and `scripts/verify.sh` are compatible aliases. Fast runs the
documentation and visual gates, shell/source contract tests, Flutter dependency
resolution, clean Flutter analysis and the complete Flutter suite, Python
compilation, non-mutating Ruff, the complete FastAPI pytest suite, and
`git diff --check`. Its independent source, Flutter, and backend groups may run
concurrently.

`npm run verify:flutter` and `npm run verify:backend` select just their existing
group through `scripts/verify_fast.sh --group flutter|backend`. The runner also
accepts `--group source`; unknown or incomplete arguments fail before any tool
runs. With no arguments it still runs all three groups. Each selected group
propagates failure. Runner regression tests use isolated substitute programs
to prove group selection and failure handling without starting product stacks.

The source group delegates to `scripts/verify_source.sh`, also exposed as
`npm run verify:source`. The existing CI `docs-visual` job runs this same entry
point, including the Vercel/CSP, Turnstile, affected-selection, VPS/backup, and
local shell-safety tests. This group needs Node.js and Python, but no Flutter
SDK, live database, provider account, or deployment credentials. Any failed
check fails the shared entry point and its caller.

For a focused Deadline allocation diagnostic before the selected gate, run:

```bash
cd services/ai_service
./.venv/bin/python -m pytest -q \
  tests/test_planning_availability.py \
  tests/test_deadline_plan_service.py \
  tests/test_assignment_series_service.py
cd ../../apps/mobile
"${FLUTTER_BIN:-flutter}" test test/deadline_plans_page_test.dart
```

These files cover kind-specific placement, budget/busy/recovery/remainder/DST
constraints, series windows, internal fingerprinting, and Flutter default/value
retention. A focused pass is diagnostic and does not replace Fast, Web, or the
task-base affected gate.

For a focused Planner Overview V2 diagnostic, run:

```bash
cd services/ai_service
./.venv/bin/python -m pytest -q \
  tests/test_planner_service.py \
  tests/test_planner_api.py \
  tests/test_planner_repository.py \
  tests/test_today_overview_service.py
cd ../../apps/mobile
"${FLUTTER_BIN:-flutter}" analyze
"${FLUTTER_BIN:-flutter}" test \
  test/planner_contract_test.dart \
  test/planner_page_test.dart
```

`test/planner_timezone_test.dart` additionally checks profile-local agenda and
stored-preview clocks, retained and edited timestamps, and gap/fold rejection
through the real Task and fixed-commitment dialogs. The Planner page suite
covers profile-local weekly conflict previews including recovery and midnight.
Backend Planner API regressions exercise the real service and route with both
direct and shared-context Deadline conflicts, preserving the existing `409`
status/detail instead of an unhandled `500`.

This pair covers the strict V2 projection and cross-runtime parser, the
unchanged V1 mutation seam, Planner/Today integration, guest call suppression,
bidirectional Task lifecycle/reason relations, current-fact pending staleness,
target-/preview-bound draft cleanup, post-mutation projection locks, and narrow
large-text presentation. Changes limited to those application and
documentation boundaries do not select the database lane because Overview V2
adds no schema, migration, RLS, grant, or RPC; the captured task-base affected
gate remains authoritative if another changed path broadens that scope.

For a focused Today Week Agenda diagnostic, run:

```bash
cd services/ai_service
./.venv/bin/python -m pytest -q \
  tests/test_today_week_agenda_repository.py \
  tests/test_today_week_agenda_service.py \
  tests/test_today_week_agenda_api.py \
  tests/test_today_overview_service.py \
  tests/test_today_overview_api.py
cd ../../apps/mobile
"${FLUTTER_BIN:-flutter}" test \
  test/dashboard_full_week_api_test.dart \
  test/app_schedule_day_card_test.dart \
  test/dashboard_sections_test.dart \
  test/dashboard_page_test.dart \
  test/projection_refresh_coordinator_test.dart
```

The focused run verifies contract/projection/query/action/layout boundaries but
does not replace full Flutter analysis/tests, FastAPI Ruff/compilation/tests,
Docs, Visual, Web, or the task-base affected selector.

Database integration is deliberately separate. A deterministic fake Coach
provider/process seam is mandatory for standard verification; Fast must not
depend on Codex installation, OAuth, model access, subscription status, or an
external network call.

## Local Supabase Verification

`supabase/tests/deadline_plan_limit_test.sql` adds rollback-only execution
coverage for the existing 50-open-plan cap: Series rejection leaves no partial
occurrences or retry ledgers, and an exact successful request remains replayable
at the limit. Flutter Series regressions cover visible errors before a saved
card exists, retained values, exact retry, and reload/competing-action locks.

The pending Exam Plan Health migration has an additional dedicated
`scripts/lib/exam_plan_health_migration_harness.sh` path. The harness proves
that its target is the physically isolated RAM-only container, applies the full
migration chain there, runs `supabase/tests/exam_plan_health_v1_test.sql`, and
compares the normal local migration history before and after. It never applies
the pending migration to the normal local database. The pgTAP contract checks
service-role-only execution, the inclusive 366-day Exam horizon, exact Focus
credit, confirmed consumer inclusion, and authenticated denial. This isolated
gate is wired into the migration-aware fast/local verification scripts; a
normal local apply still requires the repository's separate explicit opt-in.

The Multi-Exam migration has its own
`scripts/lib/multi_exam_plan_migration_harness.sh` full-chain proof. It uses the
same labeled RAM-only isolation and history-before/after checks, then runs
`supabase/tests/multi_exam_plan_v1_test.sql`. Each of its 104-assertion passes
is run twice against the same isolated database to prove fixture cleanup and
repeatability. The assertions cover the five
private tables, forced RLS and least privilege, composite ownership and bounds,
referencing indexes, service-role-only public RPCs, ungranted inner helpers,
canonical context and learned-timing marker sources, the shared owner-lock
triggers on legacy direct-write authorities, real concurrent Proposal/Task and
Confirm/Habit owner-lock exclusion, explicit committed-fixture/helper cleanup,
owner/request/row-lock order, and failure-reentrant cleanup of its fixed test
owner, helpers, and login. Its second sessions use an expiring test login with
a random SCRAM secret held only in `pg_temp`: normal non-superuser verification
connects through the server interface where password authentication is
required, while the physically isolated superuser target uses its allowed
loopback path. The login receives only exact execution of the Proposal and
Confirm RPCs plus its private fixture/helpers; it never receives
`service_role`. No credential is hard-coded, printed, or retained. If the test
must install `dblink`, the same transaction persists a marker bound to the
extension OID, owner, schema, and version. Cleanup drops an extension without
`CASCADE` only when that exact marker validates; a markerless pre-existing
extension is preserved, and a later run repairs an interrupted marker-owned
installation. Coverage also includes
append-only identity, all single-plan proposal/replan/confirm/complete/cancel
batch-child guards, exact batch replay, cancel cleanup, preference/pilot stale
confirmation, cancel-only-staged semantics, the disjoint
retained/shifted/removed/added review math, and a transactional two-Exam
proposal/stale-confirm/cancel/re-proposal/atomic-confirm lifecycle. The harness
never applies the migration to the normal local database and does not claim
remote state.

The Recommendation/Decision Feedback erase migration has the dedicated
`scripts/lib/recommendation_retirement_migration_harness.sh` full-chain proof.
It uses the same labeled RAM-only isolation and compares a deterministic
SHA-256 over every ordered normal-history `version`, `name`, and `statements`
fact after each stage, applies filled two-owner fixtures, forces a
concurrent-writer `55P03` timeout and verifies full rollback/no helper residue,
then succeeds and runs 53
transition assertions plus the complete final-state pgTAP suite. Its disposable
bootstrap mirrors normal Supabase `service_role BYPASSRLS` and
`"$user", public, extensions` session semantics. The gate runs the complete
chain on pinned `public.ecr.aws/supabase/postgres:15.8.1.085` and
`public.ecr.aws/supabase/postgres:17.6.1.113`, independent of the normal local
major. PG16+ full-chain harnesses keep bootstrap superuser OID 10 separate from
a non-superuser `postgres` migration identity with `CREATEROLE`. The PG17 lane
verifies the automatic ADMIN-only creator edge, runs the complete 23-file pgTAP
corpus, then full-dumps the final database, restores it with owners/ACLs into a
second RAM-only PG17 target, and executes one restored deletion replay before
cleanup. The proof never applies the erase migration to the normal local
database and grants no remote authority.

The local harness refuses to download either compatibility image implicitly.
Fresh database CI explicitly pulls both pinned compatibility tags before
invoking the same gate; the configured normal Supabase start's separate PG17
image is not accepted as an implicit substitute.

Read `docs/supabase-current-state.md` and
`docs/local-database-safety.md` before database work. Inspect installed CLI
flags with `--help` instead of guessing them.

The normal gate is:

```bash
npm run verify:db
```

It uses the real Supabase CLI and Docker, starts or reuses the local stack,
redacts keys and database credentials, requires repository and local migration
history to match, runs the physically isolated Goal-removal transition harness,
and runs the complete final-state pgTAP suite. It never resets the normal local
database or applies pending SQL automatically.

During database verification and browser E2E, `supabase start` writes its raw
progress to a mode-`0600` temporary log. A successful start emits one stable
marker; a failed start emits only the final 200 sanitized lines and preserves
the CLI failure. The raw log is trap-cleaned. This keeps GitHub Actions log
backpressure from turning a successful multi-image pull into a false failure
while retaining bounded diagnostics. Running-target validation and explicit
isolated-image requests share one allowlist for only the official ECR and GHCR
Supabase Postgres namespaces. Expected lock-timeout/role-guard and Coach-limit
classification plus backup archive and safety source scans use baseline runner
text tools and have no optional `rg` dependency.

Migration verification has separate complementary layers:

- Python source guards preserve rollout-sensitive historical migration text.
- The isolated transition harness proves the bounded multi-migration and lock
  behavior in a separate Postgres process with no normal Supabase volume.
- `supabase/tests/*.sql` proves the final applied schema, RLS, grants, triggers,
  constraints, and database behavior.

The Deadline Plan kind-authority coverage pairs a source guard for wrapper
signature, lock/replay ordering, inner/base-function authority, and Assignment
Series delegation with final-state pgTAP for denied direct service-role base
execution, draft and active mismatches, unchanged roots/request ledgers, valid
same-kind writes, and exact replay. The
scheduled-Focus pgTAP also starts and finishes both missed and upcoming
Deadline blocks at supplied server time while proving immutable planned origin,
terminal replay, and exactly-once remaining-minute credit.

A history mismatch fails before pgTAP. After reviewing the pending SQL and
affected local rows, apply it intentionally only with:

```bash
APPLY_MIGRATIONS=true npm run verify:db
```

That operation may change or delete local rows. It is not a reset and must not
be described as non-destructive.

### Backup And Reset Boundary

Normal verification, local-stack, and E2E commands reject `RESET_DB=true` and
have no reset branch. Create a full restore-verified archive with:

```bash
npm run db:backup:local
```

If the user explicitly intends to destroy the exact normal local database,
start with the non-destructive preview:

```bash
npm run db:reset:local
```

Only the content-bound command printed by that fresh preview may execute. The
wrapper creates and restore-verifies another complete backup, rejects target
drift, and invokes only `supabase db reset --local`. Raw reset, `--db-url`
reset, `--linked` reset, a temporary database inside the normal cluster, and
remote reset are forbidden. Follow `docs/local-database-safety.md` for recovery
and approval hygiene.

## Browser E2E

Install the committed Node dependencies and Playwright browser when needed:

```bash
npm install
npx playwright install chromium
```

Run either the representative or complete suite:

```bash
FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run e2e:web:smoke
FLUTTER_BIN="${FLUTTER_BIN:-flutter}" npm run e2e:web:full
```

The smoke runs Setup, Auth/Capture/Today, Planner confirmation, and fake Coach.
The full suite adds Exam-Week Outlook, Notification Lifecycle, Account Controls,
and Personal Learning. The Account Controls journey opens Profile and checks
the timezone action, then uses Settings search to reach Privacy & data
before testing export and confirmed deletion on its disposable account.
`e2e/web/journey-manifest.mjs` is the canonical journey
registry. Every spec owns a fresh account and exact cleanup; cleanup failure
fails an otherwise passing run. Old E2E identities are outside normal cleanup
and use the separate fingerprint-confirmed `npm run e2e:cleanup:local` flow.

The runner requires matching migration history and never applies SQL or resets
automatically. It starts checkout-owned loopback FastAPI and Flutter processes,
uses the deterministic fake Coach provider, keeps service-role and scheduler
credentials out of Flutter, and writes run-specific logs/screenshots/traces
under `.tools/e2e/runs/<run-id>/`.

A single manifest journey may be selected through the focused command described
by `docs/local-dev.md`. Focused execution is diagnostic and never substitutes
for the selected smoke or full gate. If a fresh normal database is genuinely
required, finish the separate guarded reset workflow first and then run the
ordinary E2E command without reset authority.

## Android Verification

Named Android blocking plans add pure JVM domain/Strict/combined-rule/usage
reduction tests and Flutter model, four-tab viewport and Strict-control tests.
The native/Dart `blocking-plans-v2` contract uses explicit registry coverage;
the source validator accepts Kotlin selectors as well as existing source types.
Opt-in synthetic blocking screenshots use the existing `UI_CATALOG` capture
workflow, not a real account. None of these tests proves installed-device URL
adapters, background survival, NFC, Wi-Fi or system escape behavior. Android
publication remains held until explicitly authorized; no migration is required.

For Android Focus Protection or Android platform changes, use the SDK setup and
physical matrix in `docs/android-focus-protection-v1-contract.md`. The local
source/build commands use a caller-provided Flutter executable with fallback.
The Gradle 8.14 launcher scripts and wrapper JAR are tracked, so a fresh CI
checkout can run the JVM/lint gate. `verify:android-release` rejects an ignored
or missing wrapper, a wrapper JAR that differs from Gradle's published SHA-256,
or wrapper properties with missing, commented, duplicate, unexpected, or
mismatched active values. It also requires exactly one active Java 21 pin in
each Android CI, staging, and release workflow. Git pins the Unix launcher to
LF, the Windows launcher to CRLF, and the wrapper JAR to binary treatment:

```bash
FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
cd apps/mobile
"$FLUTTER_BIN" analyze
"$FLUTTER_BIN" test
cd android
ANDROID_HOME="$PWD/../../../.tools/android-sdk" \
ANDROID_SDK_ROOT="$PWD/../../../.tools/android-sdk" \
./gradlew testDebugUnitTest lintDebug
cd ..
"$FLUTTER_BIN" build apk --debug
```

JVM, lint, and APK success does not prove Accessibility blocking, DND/OEM
behavior, calls/alarms, process death, boot, or an installed-device layout.

## Phase 10 Provider Verification

### NFC enrollment dialog regression (2026-10-08)

The Flutter enrollment dialog previously reported its route as hidden to native
Strict visibility, allowing that command to cancel its own pending reader scan.
The regression assertion failed before the fix and passed after establishing
visibility before starting enrollment, just as for unlock verification. Missing
protection now opens its existing setup instead of dispatching an invalid Strict
activation; channel errors use readable messages. Adjacent Strict test fixtures
now explicitly enable protection rather than simulating impossible activation.
The focused Blocking/Strict/widget stress suites passed, including retry,
retained draft and timer/visibility paths. No native UID format, tag payload,
unlock requirement or stored schema changed. Empty/written tag behavior follows
the existing UID-only reader; a physical NFC/tag test is still pending. These
results are local, not APK publication evidence. The task-base affected gate
could not execute through the current Windows WSL shell.
Focused static analysis also failed at analysis-server shutdown because the
local Dart performance-witness file could not be deleted (Windows error 1920),
not with a reported source diagnostic. This is an unresolved tooling failure,
not a clean analysis pass. No external cache/user files were removed.

### Sol CLI compatibility follow-up (2026-10-08)

On the pilot, the existing 0.153.4 CLI returned an `unavailable_model` CLI
event for `gpt-6.1-sol`. A separately staged, SHA-256-verified official 0.161.0
package completed a synthetic empty-data turn under the existing Coach account.
The response did not include a reported model identifier; this is not evidence
of explicit model reporting. No response-validation or fallback check was removed.
The upgraded installer fixtures and real official archive inventory/metadata
validation passed on Linux; documentation consistency passed locally.
The task-base affected runner could not start its gates because the selected
Windows WSL shell could not find Node. These focused results do not replace a
complete CI result or prove authenticated APK/API persistence.

The ops-only runtime update is prepared with exact input hashes, root-private
configuration/helper backups, retained previous CLI, service/health checks and
a real post-restart synthetic turn. Failure restores the previous configuration,
helpers and CLI link and reports rollback status. The operator executed the
guarded v2 update and reported `live_success` with `codex-cli 0.161.0`,
`gpt-6.1-sol`, reasoning `low`, and a retained root-private rollback backup.
Post-restart service checks and a synthetic turn succeeded; an authenticated
APK conversation remains a separate acceptance check. No APK or
database change is necessary for this server-runtime correction.

### Analysis image verification without a model

The existing opt-in Docker test uses synthetic SQLite data and no provider
credentials. It verifies the real image through the MCP executor, including
read-only snapshot/host isolation, absent host environment and no network.
From the repository root, with local Docker and the backend test environment:

```bash
cd services/ai_service
analysis_revision="$(python3 app/analysis_image.py coach_analysis)"
COACH_ANALYSIS_IMAGE="mylifegraph-coach-analysis:sha256-$analysis_revision" \
  bash ../../scripts/prepare_coach_analysis_image.sh
COACH_REAL_ANALYSIS_IMAGE_TEST=1 \
  COACH_ANALYSIS_IMAGE="mylifegraph-coach-analysis:sha256-$analysis_revision" \
  .venv/bin/python -m pytest -q \
  tests/test_coach_data_mcp.py::test_real_analysis_image_enforces_isolation_and_conservative_scope
```

This test is intentionally separate from the default fake-only test suite. It
does not authenticate Codex, create a release tag or attest another Docker host.

### Optional live provider verification

Standard FastAPI, Flutter, database, and browser checks use fakes. The separate
real-model smoke is optional, explicit, network/account dependent, and skipped
by default:

```bash
npm run prepare:coach-analysis
cd services/ai_service
RUN_LOCAL_CODEX_SMOKE=true ./.venv/bin/python -m pytest -q \
  tests/test_local_codex_smoke.py
```

A valid result must prove the contract's exact model and Fast configuration,
required MCP startup, multi-tool synthetic-data execution, and matching
backend-derived trace/source scope. It must not print the prompt, answer, OAuth
state, account data, raw event stream, stderr, paths, or tokens. It proves only
the exact machine, CLI, image, login, account, and date. It does not prove
FastAPI persistence, Flutter presentation, production readiness, or another
developer's availability. Missing capability is an honest failure, never a
reason to add a key, model fallback, or standard-tier downgrade.

## Demo Seed

For repeatable local real-data exploration:

```bash
npm run seed:demo
```

The seed refuses non-loopback Supabase URLs and recreates only the four named
local demo accounts. It verifies the incomplete Setup account and the populated
Student, Worker, and Recovery scenarios. Rerunning invalidates their existing
sessions. The command is not authorized for a remote project and does not
replace browser or product verification.

## Secrets And Logs

- Never paste, print, or commit Supabase keys, database passwords, scheduler
  tokens, bearer tokens, `.env` contents, or Codex OAuth state.
- Current publishable and legacy anon keys are valid client configuration but
  still credentials in chat and logs. Current backend secret keys and legacy
  service-role JWTs remain FastAPI/Node-only and are stripped from Flutter
  build/start child environments.
- Sanitized `codex login status` is the maximum routine OAuth inspection. Never
  read or copy `~/.codex/auth.json`.
- Use run-specific ignored artifacts under `.tools/`; do not install replacement
  tool binaries there.
- Redact any unexpected credential output before sharing logs.

## Continuous Integration Gates

### Conservative build reuse

Dependency caches retain SDKs and public package downloads only. Android caches
contain only `modules-2` and wrapper distributions, not Gradle's whole cache,
project build state, keystores, signing files or generated Firebase/define files.
Resolved Java, OS/architecture, Android SDK/build-tools, Flutter version, Gradle
configuration and Pub locks identify Android download caches. Pub caches include
only hosted packages and their hashes; lock-enforced resolution still runs.
Python installs remain hash-enforced and npm still uses `npm ci`.
Only Main saves verification Gradle downloads after tests and lint. PRs
restore them read-only. CI builds the debug Web bundle on its disposable
runner without uploading a per-commit cache. Local Web reuse is unchanged.

`scripts/web_build_cache.mjs` optionally reuses the debug verification bundle
only. Its exact key binds the current commit, tracked/non-ignored mobile inputs,
build scripts/workflows, package metadata, actual Flutter/engine/Dart/Node
versions, OS/architecture, runner image and fixed build arguments. Changes,
missing outputs or manifest/checksum mismatch cause a fresh isolated build.
No prefix restore is used for build output. The build uses an allowlisted
environment and source-only temporary directory; ignored local credentials and
release defines are never copied. Cache integrity is not an independent security
attestation: GitHub branch cache isolation and separate signed/verification
namespaces remain part of the trust boundary.

Tests, analysis, database checks and security gates are not skipped by cache
hits. E2E, Vercel and signed APKs have different build identities/settings and
never consume this verification bundle. Signed candidates are freshly built,
bound to the current SHA/tag and certificate verified before upload.
`npm run verify:build-cache` tests identity invalidation, corruption handling,
environment isolation, local retention and retained workflow gates. It is
part of the source gate. The [local build profiles](local-dev.md#small-local-android-test-builds)
are optional device-test commands. They never substitute for universal APK,
signing, lint, device or CI verification. Local retention protects the current
verified Web output and the newest other valid one. Safety tests cover
unexpected files, redirects, hardlinks, concurrent locks, dry runs, age limits
and idempotence. Only the normal cached local path performs maintenance.

Both signing workflows write temporary Flutter timing data outside the
upload directory. The report lists kernel milliseconds, the number of AOT
compilations and the longest AOT duration. Those compilations can overlap.
Use the signed build step and complete workflow timestamps for elapsed time.
The diagnostic report never substitutes for signature or identity checks.
Both signed jobs wait for Gradle setup and Flutter checks before loading keys.
The Android jobs prepare the pinned Flutter NDK, SDK and build tools alongside
locked Pub resolution and wait for both before starting Gradle.
The database worker fetches its three pinned images concurrently and checks
all three results before running the migration and pgTAP suite.

Manual verification/on-demand APK workflows accept `no_cache=true`; repository
variable `CI_NO_CACHE=true` covers all build workflows, including tag builds.
This bypasses both restores and saves. Locally use
`npm run verify:web -- --no-cache` (or `node scripts/web_build_cache.mjs --no-cache`);
this also isolates Pub downloads. Installed toolchains are not reinstalled.
The separate Vercel production builder retains its checksum-verified SDK cache
and always recompiles; it is not covered by this GitHub/local opt-out.

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) defines the current
hosted workflow:

- `docs-visual` always runs the shared source gate, including documentation,
  visual, shell-safety, deployment, and source contract tests;
- Four Flutter shards, analysis and Android run concurrently. The required aggregate
  rejects every unexpected skip or failure. Only the explicit Markdown guides
  in `guidesOnly` skip both suites on PRs. FastAPI and source checks still run.
  For isolated Dart presentation changes in dashboard, planner, insights,
  weekly_review or tasks, Android runs on release Main alongside signing.
  Mixed, native and sensitive paths retain both PR suites. The path selector
  checks both sides of renames. Android retries one transient download only.
- Manual Main runs default to full. Opt-in `reuse_pr` accepts a recent (under
  six hours), successful, same-repository merged PR for the exact checked-out
  tree. Reuse Flutter only with all four shards plus analysis and Android only with its own
  successful worker. Both require the mobile aggregate. Browser requires all four
  isolated Playwright shards and its aggregate. Missing or ambiguous evidence runs
  the corresponding suites again. No-cache runs bypass reuse. Source, backend,
  database, web build, signing and deployment checks run independently;
- path classification adds a web build for Flutter changes;
- schema/database paths add a fresh local migration chain and pgTAP;
- Auth, routing, schema, core/configuration, unknown, or cross-stack changes add
  full browser E2E; and
- scheduled workflow runs execute full browser E2E;
- manual workflow runs execute every required check, including Web and Database,
  so a candidate can be verified without a pull request.

For a user-requested promotion without a PR, push the candidate to its working
branch and run `gh workflow run ci.yml --ref <candidate-branch>`. Inspect the
completed run and the required checks on the exact candidate SHA. Successful
manual jobs provide test evidence, but do not alone establish that GitHub will
accept the protected update: confirm that all required contexts also appear
and satisfy protection in the candidate's status-check rollup. The 2026-09-06
candidate's manual jobs were omitted from that rollup and its direct push was
rejected. A separately user-authorized PR supplied eligible PR checks for the
same candidate; the protected fast-forward then succeeded. If manual checks
are omitted, create a PR under the user's task-scoped publication/merge authority
and run normal PR CI; ask only when that authority is absent. Do not synthesize
statuses or weaken protection. Manual and
scheduled documentation checks compare against `origin/main`; PR runs retain
their exact PR base SHA. Required checks and administrator enforcement stay
enabled when the PR requirement is removed. Once verification is complete,
follow the authorization rule in `AGENTS.md`: an explicit "test, then make live"
instruction covers the necessary branch/PR/check/Main/release/production steps
within the current task; a narrower Main-only request covers branch/PR/check/merge
without adding production authority. Do not request duplicate approval.
Otherwise ask for the concrete current/proposed Main
update before proceeding. Always inspect exact commits, required checks and
target drift; approval never waives branch protection or expands task scope.

Fresh hosted runners obtain an empty local stack through normal startup. CI does
not set `RESET_DB=true` and cannot call the guarded reset execution path. A local
run is evidence only for the local checkout; do not report a hosted pull-request
gate until that hosted job succeeds.

The staging-APK, signed-pilot-APK, and pilot-backup workflows pin every
third-party Action to an immutable full commit SHA while retaining the reviewed
major version as an inline comment. Updating one of those SHAs is a separate
supply-chain review; a moving major tag is not accepted in these
credential-bearing workflows.

## Current Automation Gaps

- Hosted CI evidence must come from GitHub; repository source or a local run
  proves only that the workflow is defined.
- Release/HTTPS/VPS/signing observations are recorded in the dated baseline,
  not perpetually pending. Each promotion still needs sealed-tree, readiness,
  retained-analysis-image and rollback-boundary verification on its target.
- The Daily Preparation endpoint has no deployed cron. Android push instead has
  an optional worker inside the existing API process. It is not a background LLM.
- Android push is implemented; FCM acceptance cannot prove device receipt.
  Browser/iOS push and email remain unimplemented. Permission, offline,
  force-stop and manufacturer behavior still require device acceptance.
- Installed-device Google OAuth/recovery, device-specific layout/accessibility,
  and best-effort authenticated guest-capture migration still need manual
  acceptance.
- Calendar coverage uses selected local `.ics` bytes, not provider OAuth,
  refresh/revocation, URL fetch, live sync, provider writes, or native picker
  behavior.
- OpenAI/Gemini adapters have deterministic HTTP coverage. Live-key probes and
  model availability are time/account-specific; use dated evidence, not the
  catalog alone. Same-user Codex remains development-only; Standard uses the
  separate hosted executor. Answer quality and concurrent capacity are not
  proved by a successful mock or a single successful model request.
- Hosted Turnstile acquisition/reset/cancel/error source now covers each
  protected email Auth operation on web and Android, but the real widget,
  domain, Supabase provider/secret, browser, accessibility, and physical-device
  acceptance remain unverified. Release-day Google OAuth/redirect settings are
  also external gates. Shared-provider global admission/budget and invalid-BYOK
  no-fallback have deterministic repository coverage but remain unverified
  through public origins.
- Separate Staging and Pilot projects have recorded operator observations.
  Recheck their actual migration/auth/configuration state for the candidate;
  no source document proves current key rotation or dashboard settings.
- Pre-stream HTTP 429 admission, same-id retry without claim/budget, executor
  reservation cleanup, and race/disconnect behavior are implemented and
  deterministically tested. The global UTC-day aggregate is tested to survive
  owner/account deletion while personal dispatch linkage cascades; public/VPS
  acceptance remains open.
- An opt-in protected GitHub workflow can create encrypted checksum-verified
  Restic snapshots, enforce empty Storage, retain 7 daily/4 weekly, and call an
  off-host heartbeat. Do not claim an active unattended backup/monitoring service
  without its own current observation. One-time backup/restore tests and local
  recovery archives are separately recorded evidence, not an ongoing schedule.
- `account-deletion-v2`, `account-deletion-status-v2`, the
  `account-deletion-journal-v2` writer/exporter, dedicated-role replay, and
  watermark checks exist in source. No real object-locked journal, encrypted
  snapshot, isolated database restore/replay, or recovery cutoff has passed;
  an older backup must not be opened as if post-backup deletions were already
  preserved.
- The manual student usability study and longitudinal product-outcome evidence
  remain unrun.

When changing browser flows, keep the journey manifest, Playwright config,
fixtures/specs, split-contract guard, runner, local-development guide, and this
runbook aligned.
