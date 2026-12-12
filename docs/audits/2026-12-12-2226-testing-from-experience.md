# Local performance, usability and regression review — 2026-12-12

Started at 22:26:11 CET on the existing local changes over main. Planned
duration 70 minutes. Local work only. See the [catalog](../testing/experience-catalog.md)
and [verification evidence](../verification.md#current-verified-baseline).

## Plan and prior evidence

Use deterministic synthetic input. Keep device and provider limits distinct
from locally executable tests. Earlier work recorded a 320-wide Series
overflow with real fonts, API shape errors and six component image mismatches.
Reproduce these observations before assigning causes or changing code.

| Wave | Catalog IDs | Mechanism and expected behavior |
| --- | --- | --- |
| 1 | EXP-004, 005, 006, 019, 020 | Assignment deadline, keyboard, text scaling and retries. Preserve exact request identity. Reject malformed check-ins before writes and retain old versions. |
| 2 | EXP-001, 002, 003, 007, 008, 009, 010, 011 | Block plan status, catalog races, taps, drag handles, row identity, scroll anchors and editor swipes. Keep current data under refresh. |
| 3 | EXP-012, 013, 014, 015, 016, 017, 018 | Unlock, lifecycle, tab return, notifications, foreground intervals and service recovery. Exercise Flutter fakes and Kotlin state transitions. |
| 4 | EXP-004, 005, 006, 010, 019, 020 | Transfer to other tabs, compare work for short and long inputs, check render output and run final regressions. |

## Results

### Input validation and dates

- Replayed invalid Daily Capture V4/V5 categorical objects and arrays, large
  numeric values and offset timestamps outside the representable UTC range.
  The contract raised TypeError or OverflowError before the normal client
  error handling. Validate the original type, range and UTC conversion first.
  The route now returns 422 in each replay without a repository write.
- Reproduced the Series calendar overflow with the actual application font.
  A large header exhausted the portrait layout, a two-digit day exceeded its
  cell and today's selected number had identical foreground and background
  colours. Use compact calendar-local typography where needed and restore
  state-dependent theme colours. Verified day width and contrast in each theme.
  The separate check-in calendar retains its existing appearance and rules.
- Editing a task or commitment beyond the creation horizon passed an invalid
  initial date to Material. Bound the picker cursor only. Cancel and save
  preserve the original instant. For an expired exam a planning start after
  the last permitted day produced an invalid interval. Show the existing
  finish-by validation instead. No deadline or series authority changed.

### Native state transitions

Ran Android JVM tests and debug lint offline, including schedule edges,
timer and unlock state. No native regression was established. Existing lint
warnings remain. These checks do not prove physical NFC reads, device-specific
notification delivery or the operating system's background timing.

### Insight computation and matrix

Replayed ordered, reversed and seeded sparse observations. A differential
probe serialized all selected metric pairs, coefficients, confidence, wording,
ranking and check-in points. The bytes matched. Confidence now evaluates
chronological halves directly on the same pair columns. It never uses the
calendar midpoint in place of the median shared observation. Tests retain an
independent comparison using separate half reports, constant signals and
missing days. The renderer indexes both directions for larger matrices and
keeps direct lookups on small ones. No persistence, ranking threshold, consent
or source precedence changed.

### Plan editor

- Selecting the last missing member of Games at a deep scroll position
  briefly constructed the whole app catalog. Counting only settled rows
  missed this. Counted distinct row keys during the operation, then limited
  the moved set to new members. A second tap neither rebuilds the list nor
  removes manual picks. Verified the physical row position and saved IDs.
- Tested searches, distant tab switches and independent scroll state. Saved
  the intended app and site IDs. Budget and Block now accept valid custom
  minutes at high scale and reject invalid input even above a keyboard.
- The editor passed oversized hostnames and oversized app/site sets to a
  save callback that Android would reject. It also offered to save a
  retained budget with new targets after losing usage access. Reject these
  requests locally, keep the draft, and retry after correcting one entry or
  removing the budget. Native save and permissions remain authoritative.

### Timezone consistency

A pre-existing service test failed under Windows because the timezone
filesystem accepted a trailing space. The profile request model already
rejected padded text. The same issue reproduced on personal evidence reads,
and a trailing tab could surface as a filesystem exception. Both paths now
validate identifiers before the timezone lookup. Tests assert no write and
no subsequent evidence query, including in the absence of a web request.
Valid IANA keys still use the same zone data, revision checks and owner.

### Last performance pass

Five independent, read-only reviews examined the Insights merge, target list,
Focus timer, Series cards and the separate check-in calendar. The first
proposal would move the boundary between two evidence sources. Defer it
until there is a measured need and a separate mixed-source comparison.

- A regression test counted reads from the old search results when a fresh
  list contained the same IDs. The editor compared every ID even when there
  was no extra bottom spacing to clear. It now compares the lists only while
  that adjustment exists. Preserve the existing anchoring and list order.
- A controlled recovery tick recreated the unchanged end-time label.
  Only the countdown and its spoken label now watch the clock. The parent
  still watches the profile timezone and the controller still owns expiry.
  The test crosses the minute boundary, then skips the break.
- Assignment Series used to rebuild an occurrence-ID set inside the loop
  over all plans for each series. The page now indexes feed plans once on
  first use. Each row still reads its occurrence ID and a missing plan stays
  missing. Filtering of active and pending revisions remains in place.
- The check-in calendar computes a profile-local date range once per build
  and shares one date key per cell across its status and both widget keys.
  The same eight date-specific reads, unknown statuses, navigation bounds,
  manual dates and colours remain. No status request was batched or cached.
  These last two changes reduce loop work by inspection. Only the dedicated
  computation benchmark supports a timing claim.

These are internal changes. The feature owners already describe the same
Focus recovery, Series and check-in behavior and require no new public
contract. The calendar presentation, invalid-input handling and editor
feedback changes have separate owner updates.

## Handoff

The local [verification log](../verification.md#current-verified-baseline)
records the timing method, test totals and separate component comparison.
The label and countdown probes use synthetic dates. Local captures are in
`.tools/polish-2226` under `before-<theme>.png` and `final-<theme>.png`.
The Windows component reference failures are unchanged. Keep those
references for a separate renderer comparison. A physical phone, live
provider or hosted test is still independent work. No user account, live
service, signing key or release artifact was involved.
