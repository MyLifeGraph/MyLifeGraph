# MyLifeGraph experience-based regression catalog

Project: MyLifeGraph Flutter. Updated 2026-12-12.
Current run: [Local polish and regression review](../audits/2026-12-12-2226-testing-from-experience.md).
Previous runs: [2026-12-12 project cleanup](../audits/2026-12-12-1833-testing-from-experience.md),
[Flutter refactoring](../audits/2026-12-12-1623-testing-from-experience.md),
[Flutter performance](../audits/2026-12-12-1536-testing-from-experience.md)
and [App blocking](../audits/2026-12-12-testing-from-experience.md).

EXP-004, 005, 006, 019 and 020. Exercise Material date controls with actual
fonts, high scaling, selected today, out-of-horizon saved commitments and
expired plans. Check full day labels and contrast in addition to exceptions.
For Daily Capture send containers in categorical fields, out-of-range numbers
and timestamps that cross a UTC boundary. Assert a client error and no write.

EXP-002, 003, 007 and 008. With a long catalog, leave one distant member of
an additive preset unselected. Count all distinct tile keys built through
settlement and a second tap. A small settled widget count alone can hide a
full intermediate rebuild. Verify the same visible anchor and saved package
set. Check normalized host length and per-type targets at and above native
bounds, then correct the draft in place. Retry a retained budget with changed
targets after losing access in the [editor tests](../../apps/mobile/test/blocking_editor_polish_test.dart).

EXP-004, 005 and 019. Exercise per-pair confidence with unequal missing dates,
odd sample counts, constant halves and reordered inputs. Compare against
independently analyzed halves. Check the first result for reversed duplicates
and diagonal cells in the [matrix tests](../../apps/mobile/test/correlation_analyzer_test.dart).

EXP-004, 005, 006 and 020. Combine a lost mutation response with an overview
failure after exact replay. Compare HTTP method, path, serialized body and
request ID, then recover with a read only. Cover confirmation, cancellation,
creating, updating and archiving a commitment and the calendar preference in
[Planner replay tests](../../apps/mobile/test/planner_mutation_replay_test.dart).

EXP-003, 007, 008 and 020 variants. Count category reads with a duplicate
package and conflicting category. Check single taps, presets, missing IDs
and in-place selection changes against the original list. Scope screenshot
finders to the panel when a tab and its heading share the same label.

EXP-001, 004, 005, 010 and 020 variants. Compare draft limits at whitespace,
one message, exactly 2,000 code points and one over. Test a retry with zero
remaining requests, both during and after a cooldown. Navigate from real
Overview cards to Compare and back. Verify that only displayed evidence is
ranked and that the sparse and populated refresh paths keep their distinct
retry scopes. Count full-history reads while the Today section is closed,
then verify the expanded list with pending or restored items and date filters.

EXP-003, 007 and 008. Replace an app catalog while preserving the selection.
Reuse a package ID with different label, category and icon bytes. Check that
the first duplicate wins within one snapshot, a later snapshot replaces all
three values, and an empty catalog never exposes stale rows. Include invalid
base64 and repeated lookups. Keep the viewport and selected-first order
independent of the index. See the delayed-catalog case in
[`blocking_target_icons_test.dart`](../../apps/mobile/test/blocking_target_icons_test.dart).

Editing and navigation variants for EXP-001, 004, 006 and 020: keep a draft
open while typing, moving the cursor and transferring focus. Check both the
live count and the surrounding widget identity. Verify that deferring the
first Advanced mount still retains a visited pane and its controls.

On a four-tab pager, go from the first to the fourth, interrupt the slide
with a second selection or a Settings push, then return and drag back. Count
mounted destinations, verify the final route and ensure synthetic scroll
ends never select a skipped page. When opening All tasks, check that Today
keeps its overview mounted unchanged. Compare sparse and complete matrix
samples against the date pairs exposed to the chart, including nonfinite gaps.
The Liquid Glass guest router regression in `app_router_deep_link_test.dart`
counts Insights reads while jumping directly between Today and Planner,
then verifies that explicitly opening Insights still loads it. Time saved
and unnecessary reads removed are separate measurements.

This catalog records mechanisms, not a count of current bugs. Historical evidence
comes from the existing regression tests, owning contracts, dated verification
entries and user reports in the current task history. Independent historical
case counts are unknown; repeated reports are not counted as separate cases.
The external examples in the skill are test ideas, not evidence about this app.

## Categories and invariants

| ID | Mechanism and historical evidence | Required behavior / new variants | Other plausible seams | Current check |
| --- | --- | --- | --- | --- |
| EXP-001 | Ambiguous status colors/labels; current Games report and Blocking UX tests | Native Tracking means remaining budget; Active means blocking; never infer working protection from an enabled flag | Plans, daily allowance, combined OR rules | 2026-10-29; see run evidence |
| EXP-002 | Missing/revoked capability presented as usable; Blocking consent regressions | Native master, Accessibility, usage and effective-target gates remain authoritative; no fabricated green state | Web-only plans, essential apps, revoked usage | 2026-10-29; see run evidence |
| EXP-003 | Slow catalog blocks opening; RC38 verified reproduction | Open editor while catalog is pending; Rules/name/sites remain usable | First Add, repeated Edit, Retry | 2026-10-29; see run evidence |
| EXP-004 | Late asynchronous completion belongs to obsolete visit; stress/page tests | Closed/replaced editor and older refresh responses cannot overwrite current state | Catalog, status, insights refresh | 2026-10-29; see run evidence |
| EXP-005 | Editing/dismissal during pending Save; Blocking picker/stress tests | Freeze inputs, prevent duplicate writes and retain drafts after failure | Keyboard, Back, scrim, pull-dismiss | 2026-10-29; see run evidence |
| EXP-006 | Stale revision or deleted ID resurrects definitions; page/stress tests | Preserve opening revision; fail stale saves, do not recreate a removed plan | Detail-to-edit, catalog latency, menu actions | 2026-10-29; see run evidence |
| EXP-007 | Selected targets fail to reorder or viewport jumps; target-list regressions | Current selections first, deselection restores source order, visible anchor stays stable | App/site lists, category presets, search | 2026-10-29; see run evidence |
| EXP-008 | Icons follow list indices rather than identity; target-icon tests | Package/domain image follows stable identity; corrupt/missing icon has safe fallback | Picker and usage Insights | 2026-10-29; see run evidence |
| EXP-009 | Mid-scroll reversal dismisses modal; RC38 gesture regressions | Only fresh vertical pull starting at top can dismiss; saving blocks it | Plan editor, Customize | 2026-10-29; see run evidence |
| EXP-010 | Horizontal swipe conflicts with nested/focused controls; root pager/section tests | Existing pager owns intended tab swipes, preserves drafts/independent offsets | Rules/Apps/Websites, Content/Style/Delay | 2026-10-29; see run evidence |
| EXP-011 | Reorder interferes with scrolling/refresh or rule authority; plans/reorder tests | Handle-only 500ms arm, stable ID permutation and rollback on rejected write | Long/offscreen lists, locked mode | 2026-10-29; see run evidence |
| EXP-012 | Unlock starts too early, wrong intent or extra completion; Strict request tests | Explicit choice starts wait; temporary/permanent intent stays bound; native completion only | Zero wait, unmet conditions, rapid taps | 2026-10-29; see run evidence |
| EXP-013 | Lifecycle resets/finishes wrong timer; Strict visibility/session regressions | Stay policy applies only when configured; route/app leave differs from notification shade | Tab switch, Back, background, resumed request | 2026-10-29; see run evidence |
| EXP-014 | NFC duplicate scan/cancel/replacement corrupts flow; NFC policy/request tests | Consume one request, require removal where applicable, cancellation retains locked idle state | Lost chip, eight-chip replacement, failed scan | 2026-10-29; see run evidence |
| EXP-015 | Returning reopens blocked app/browser loop; RC34 native regressions | App Return goes Home; denied tab neutralization cannot release rules or affect other tab/package | Browser adapters, stale window identity | 2026-10-29; see run evidence |
| EXP-016 | Notification shade mistaken for app exit; foreground/budget policy regressions | Shade open/close retains same visit notification; actual exit clears it; deliberate dismissal stays dismissed | Foreign windows, System UI, overlapping activities | 2026-10-29; see run evidence |
| EXP-017 | Usage intervals lost/double-counted; usage sequence/reducer regressions | Nonnegative bounded union of real foreground intervals; stale pause cannot erase current app | Same-package activities, day boundary, other blocker | 2026-10-29; see run evidence |
| EXP-018 | Service rebind/reboot loses foreground; RC30 recovery tests | Recover only eligible foreground observation; denied access never fabricates tracking | Startup, rebind, screen off, stale observation | 2026-10-29; see run evidence |
| EXP-019 | Time boundary/DST/expired plan mislabel; plan summary/timer tests | Exclusive end, overnight start-day and actual elapsed time; expired differs from future schedule | Daily reset, weekly boundary, shared budgets | 2026-10-29; see run evidence |
| EXP-020 | Layout/refresh hides control or discards valid data; polish/pull-refresh tests | Four themes, narrow/large text, reachable Save/error/Retry; failed refresh preserves prior data | Short pages, Customize, Insights | 2026-10-29; see run evidence |

## Transfer limits

The December Blocking run extends EXP-004/020. Test both a late completion and
already displayed data when changing filters. Previously accepted results can
be just as misleading as a stale response if the selected period changes.
Exercise pending *errors* across tab changes as well as successful responses.

### Current transfer evidence — 2026-11-05

All twenty categories have current automated regression coverage. EXP-004/005/013
transfers to Focus confirmations left open across background/resume: stale
dialogs can target a replacement active session or invalidate a pending read.
Bind confirmation to its opening ID and a successful idle revalidation; a valid
same-session refresh remains allowed. EXP-004/006 independently transfers to
Focus reflection save/delete: a delayed older history read can undo confirmed
visible state. Merge only newer local per-session mutations, then accept future
fresh canonical reads. Both groups have red/green regressions; no other confirmed
new app bug is claimed. See the audit for counterexamples and exact boundaries.

Native usage/notification tests add real emulator shade, Home, screen-lock,
rebind and measured intervals. Slow reboot/System UI recovery and missing
pre-reboot Android usage events limit the reboot claim; available post-boot
events agree with the app. Physical Samsung and NFC remain unverified. Expanded
Insights source/window perturbations pass without changing correlation logic.
The category table's older dates identify original regression evidence;
this current run and Verification own the new execution results.

### Earlier continuation evidence — 2026-10-29 18:37

The Android emulator now boots with a host GPU in a read-only/no-snapshot copy.
EXP-016–018 were expanded to actual notification-shade/Home/sleep/wake events,
Usage Access revocation, Accessibility rebind, timed foreground intervals and a
real reboot. Startup recovery is delayed and is not claimed instantaneous.
Physical Samsung/OEM behavior and NFC hardware remain unverified.

EXP-015 transfer found a distinct website-recognition cause: Chrome's known
unfocused address-bar node appends `. Connection is not secure` to the visible
host in the tested English configuration. Strict URI parsing rejects that value.
An actual failed interception and a failing deterministic JVM test confirm it.
The narrow parser strips only that observed Chrome suffix before normal domain
validation; saved-domain input, search text and other browsers retain their
existing parsing. Native unit rechecks pass; final installed recheck is recorded
in the continuation audit. Other localized annotations are not claimed covered.

EXP-007/009/010/011 also have actual native UI evidence: selected targets reorder
without moving neighboring visible rows, deselected sites regain their original
position, reverse scrolling keeps the sheet open, section swipes preserve edits,
and handle drag changes plan order without changing rule payloads. Customize
keyboard Save/reopen and delayed native Return are checked as EXP-005/015/020
variants. An early Home press leaves the countdown overlay; ready Return exits
the denied target without a loop.

EXP-012/013 actual acceptance covers automatic permanent unlock in the background,
automatic temporary unlock, shade preservation, tab-reset, Stay focused
cancellation, and locked-policy immutability. Temporary-release persistence also
survives sleep/wake. Full fifteen-minute device expiry and physical NFC remain
outside the timed run. Use a UI reader that preserves Accessibility services;
`uiautomator dump` suppressing the service is a tooling effect, not an app defect.

Two new seeded picker sequences and two keyboard/late-Coach-reply variants pass.
They transfer anchoring, cancellation and stale-completion checks without
introducing additional product changes. Exact final results belong to the
Verification owner and the linked continuation audit.

### Earlier run evidence — 2026-10-29

EXP-007/020 transfer: selection anchoring followed by a shorter search result
set exposed stale bottom slack. Reproduced with 25 and 250 targets; reset the
temporary spacer when source result IDs/order change.

EXP-007/004 transfer: two actual row taps before layout picked a row already
moving from the first selection as anchor, jumping the viewport to the top.
Track all pending moving IDs until the latest layout callback. Apps and Websites
share this widget; these are two independent causes, not separate bugs per list.
Both fixes pass their regression and adjacent editor/icon checks.

All twenty categories were exercised by current Flutter and native test runs.
Additional transfer checks cover shuffled check-in input, Coach scroll/follow,
calendar status, streak grace and sleep boundaries. Actual synthetic-widget
renderings were inspected. No installed Samsung, physical NFC, real notification
shade, live Coach or production data claim follows from these tests. The isolated
emulator did not complete boot. Exact counts and final gate state belong to
`docs/verification.md`; execution details and remaining gaps are in the run audit.

### Historical run evidence — 2026-10-27

All twenty categories were exercised through the broad Flutter run, native
regressions and selected transferred variants described in the linked audit.
Color/status channel races, usage/budget/window oracles and actual virtual
Android status/shade behavior were specifically expanded. No newly confirmed
product bug was found. The approved red/green presentation is local only.
The whole Flutter run retains the known Windows component-golden discrepancies;
the broad affected gate is not green on this Windows environment. Exact counts,
commands and the final checked state belong to the current Verification owner.

These are historical regression categories, not twenty newly confirmed bugs.
The current specific cause of Games showing Scheduled is unconfirmed until a
real production-path mismatch is reproduced. Mock channel data proves decoding
and presentation, not installed Android permission/service state. Native JVM
policy tests do not prove Samsung/OEM or hardware NFC behavior. See the run
report for actual executions and unresolved coverage.
