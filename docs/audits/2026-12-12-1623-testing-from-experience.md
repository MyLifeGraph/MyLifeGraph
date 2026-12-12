# Flutter refactoring audit, 12 December 2026

Started 16:23:17 CET. Local behavior-preserving maintenance, including the
uncommitted performance work from earlier today. No remote operations or
personal data. The [experience catalog](../testing/experience-catalog.md)
contains the history, scope and invariants for the following checks.
[Verification](../verification.md#current-verified-baseline) owns suite counts.

## Coverage plan

- EXP-001–006. Plan states, permissions, deferred catalog, stale completions,
  pending saves and stale plan revisions. Exercise empty/loading, retry and
  delayed results. Keep permission and save authority in the same layer.
- EXP-007–011. Identity and positioning after selections, icon bytes on a new
  catalog, nested vertical scroll, horizontal swipes, rapid navigation and
  reordering. Preserve keys, scroll controllers and the original widget tree.
- EXP-012–014. Unlock intent, timer lifecycle, NFC cancel and replacement.
  Keep native operations and all dialog results and route ownership unchanged.
- EXP-015–019. Native app/browser escape, notification shade, usage recovery,
  rebind and time boundaries. Exercise JVM tests separately from Flutter.
- EXP-020. Check layout and refresh, including typed drafts, keyboard, text
  scale and retained panes. Compare synthetic Flutter captures of equivalent
  states before and after the edit, independent of stored design goldens.

## Evidence

### Plan editor baseline and extraction, 16:23–16:36 CET

The opt-in screenshot test tried to locate the Rules section by text alone.
The tab has the same name. The unmodified app reproduced the ambiguous
finder. Restricting that test to the Rules panel restored capture of all
four editor states. No product behavior changed. The other catalog tests
completed with the original code. Captures are local synthetic Flutter renders.

The new preset probe uses a duplicate package with a conflicting Games label,
then opens Apps, applies Games and deselects the same game. Before indexing,
it observed 206 category reads on opening and 412 by the end, for 103 unique
packages. The same check now observes 103 reads total. This measures dictionary
lookups, not wall time. The previous mixed selection, retry, save, locked-screen
and scrolling tests passed after extracting the parts. The first run exposed
a compile error in the new boundary check (collection-for inside a const map).
The corrected check and the probe passed together. EXP-003, 004, 005, 007–010,
012–014 and 020 remain covered by the same public page and editor entry points.

### Lists and navigation, 16:36–16:42 CET

EXP-007–011, 020. For 250 visible IDs including selected and missing entries,
the ordering probe originally saw 500 membership checks, then 250. The
divider uses the same partition. The ordered result stays independent when
the selection is empty. Fixed and variable-height target rows, preset
changes and viewport anchoring passed. The new delayed icon fixture needed
intermediate frames while the progress indicator was still active. After
pumping the transition the old selection survived, its old Games category
disappeared and the newly supplied PNG was displayed.

The extra header test ran first against the initial code. Back-button
width, title width and stacked menus preserved their original layout.
Interrupted long jumps, Settings pushes, rapid root changes, resizing,
diagonal swipes and reduced motion passed after extracting staging and
notification handling. Synthetic jump events never own a second navigation.

### Coach and Insights, 16:42–16:54 CET

EXP-001, 004, 005, 010, 020. Checked input validity including a whitespace-only
draft, emoji and drafts at and above the 2,000-code-point limit. A pending
send, load or delete cannot send again. Exact replay for a lost last-quota
response, retry cooldown and text-counter changes remain distinct. The same
new rule table ran on both versions. The long-message counter/selector probe
used six long drafts with and without a retry and one warm-up followed by
nine batches of 1,500 evaluations. Identical checksums, local test VM medians
314,727 and 96,817 microseconds. Range 240,916–719,739 and 92,790–103,040.
These figures do not measure app latency or upstream response time.

For synthetic accounts the original Overview → Advanced → Overview sequence
asked for the unused example ranking three times in each of two fixtures,
empty and populated metrics. After consolidating the cards both counts are
zero. Example cards still request their observation. The overlap policy
was checked against the former set-based rule for all ordered pairs of
registered signals plus an unknown ID. The same sparse and full-report retry
targets, comparison controls, early observations and retained panes passed.

### Today and platform checks, 16:52–17:02 CET

EXP-004–006 and 020. 250 archived tasks gave indexed access counts
[1,500, 750, 750] for first render, expansion and collapse. The same fixture
now sees [0, 250, 0]. The legacy path still needs open items to populate
the first section. The dated/undated filters only apply to history.
Command precedence for deleted, restored and locally completed tasks was
retained. A stale-write retry still refreshes the projection only.

EXP-012–019. Offline JVM tests re-executed the blocking, foreground,
browser recovery, notification, budget, unlock, time and lifecycle checks.
No Android runtime code changed. No physical device or live app observations
were used. The existing six local component reference failures were repeated
with isolated copies of the test and goldens. All failure diagnostics matched
the prior checksums. No reference or original failure file was replaced.

### Visual parity and differential checks, 17:02–17:20 CET

EXP-001–008 and 020. The broad Flutter run covered the final application
and test sources. The only exclusions were the separately checked component
goldens above. The opt-in UI catalog now completed, including the Rules
panel. All comparable renders matched by SHA-256, including narrow and
desktop Coach and Today fixtures. The local catalog pair is under
`.tools/ui-catalog/refactor-20261212-{start,finish}`. Supplemental captures
and throwaway Dart probes are under `apps/mobile/.dart_tool/refactor-20261212`.
The probes compared extracts of the initial and final code with synthetic
metadata. They are local evidence, separate from the repository tests.

- Seed 20261212 varied restored, locally completed and deleted task IDs,
  dated history, search terms, retained sites, missing permissions, existing
  budgets and metric order. The lists, limits and metric choices agreed.
- The Coach matrix combined whitespace, combining characters, unpaired
  surrogates, emoji, retry text, unavailable responses, quota errors,
  cooldown and busy states. The enabled actions and counters agreed.
- Seed 12122026 varied package order, conflicting duplicate IDs, changed
  labels, valid and malformed icon data, search and selected IDs. Each
  snapshot replaced the previous index. Presets, matches and repeated
  icon reads agreed even when the new snapshot was empty.

### Review and limits

One independently reproduced tooling issue was fixed in
`apps/mobile/test/blocking_editor_polish_test.dart`. The Rules tab and
heading collided in the optional capture test. The scoped finder now
captures every planned state. No new app defect was confirmed. The existing
component golden differences are still open. No baselines were regenerated.

Public page classes, explicit widget keys, weekday names and display text
were checked against the initial working tree. NFC dialogs moved intact.
The feature-boundary check also covers the new private library parts.
The Coach, Today and Daily Capture owners remain accurate. There are no
new routes, data formats, claims, account permissions, or persistence changes.
This local comparison cannot establish phone latency, OS behavior, hardware
NFC, or production/provider performance. No commit, release or deployment.

The code and differential review ran from 16:23 to 17:21 CET. Final
documentation and working-tree checks followed within the hour. The
formatter preview also identified line-wrapping differences in a mix of
pre-existing and edited source. No blanket file reformat was applied.
