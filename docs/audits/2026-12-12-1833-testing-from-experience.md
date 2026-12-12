# Project cleanup and regression review, 12 December 2026

Started 18:33:41 CET. The comparison uses the uncommitted local sources present
before this cleanup, including earlier performance changes. No remote writes.
See the [experience catalog](../testing/experience-catalog.md) for prior cases
and the [verification record](../verification.md#current-verified-baseline)
for the suite results.

## Scope and comparison plan

- EXP-001 through EXP-006. Recheck blocking state, permissions, late loads,
  write conflicts, stale results and duplicate saves. Extend the lost-response
  case to the Planner. Use a transport fixture to check method, path, body and
  request ID on replay, followed by a failed overview read and a successful
  reload. Keep unconfirmed, stale and current states distinct.
- EXP-007 through EXP-011. Exercise selection order, icons, scroll position,
  nested gestures and reordering in the local Flutter suites. Compare rendered
  snapshots with the initial tree. Preserve keys and existing route boundaries.
- EXP-012 through EXP-014. Keep Discipline, NFC cancellation and alternate
  unlock flows unchanged. Use simulated platform responses.
- EXP-015 through EXP-019. Review app/browser exit, usage, notification,
  rebind and day-boundary regressions. Distinguish native results from any
  Flutter mocks. No physical phone, NFC reader or device restart is inferred.
- EXP-020. Exercise Today, both check-ins, retained drafts, Habit completion,
  course and exam planning, calendar busy time, Focus and Coach. Compare the
  strict capture validators and keep current and older formats readable.
  Include double submit, missing data, changed owner and failed writes.

## Safeguards

Count moved code and new production files, separating test and documentation
cost. Inspect direct and indirect references before removing unused symbols.
Keep version-specific fields, error order, API boundaries, reviewed voice draft
checks, ownership and mutation authority. Preserve the earlier working tree
and original image references. Do not select migrations, signing material,
deployment code or generated sources for mechanical deletion.

## Results and limitations

The Planner shares the confirmed-write and reload sequence. The individual
requests still own their payloads. Proposal comparison checks the target,
date, request, base revision, operation and the full typed draft. The
Habit views share a generation guard and display state while loading their
own scopes. Both check-ins use the same draft identity checks. They still
keep separate editors, prior-evening read behavior and save paths.

Unused internal UI helpers, icon declarations, uncalled data helpers and
unused Python functions were removed after reference checks. The legacy
guest reader, historical capture parsing, authenticated writes, theme
primitives, Focus protection, migrations and retry behavior remain in place.
The code owners and compatibility documentation already describe these
behaviors. No feature or public contract edits were needed. The verification
record and the regression catalog have been updated.

The new replay tests and catalog comparison found no new product regressions.
Existing image discrepancies were retained. The Series overflow reproduces
with catalog fonts at double text scale. It also occurred before edits.
A separate API fixture confirmed that a list or object sent as the optional
evening focus band raises a type error before persistence in both versions.
An out-of-range mood returns a validation response. Invalid input handling
was intentionally left for a separate behavior change. Counts and limits are
recorded in [Verification](../verification.md#current-verified-baseline).

## Additional local disk cleanup

The laptop ran out of free space while compiling the Planner tests. The
interrupted run was repeated after freeing space. The additional cleanup
request covered old local copies only. Unpublished or unverified files,
personal data, credentials, signing files and rollback installations remain
protected. No Git history, other projects or remote assets were removed.

The independent store preview before and after the one-time deduplication
selected no removals. The second preview initially returned HTTP 403, then
succeeded on retry. Both previews kept the oldest release, the pinned
release and the latest one. Their APKs, SBOMs, metadata and checksums also
matched the local receipts after deletion. Copies in separate old download
folders and archives were compared against GitHub uploads and streamed
SHA-256 before deletion. A mismatched QA baseline was preserved.

Only individually checked files in this checkout were removed. The isolated
Gradle test entries were checked against existing matching library bytes
and results in the normal user cache. The normal cache was not modified.
The next run can recreate these isolated entries. Old web verification
outputs were compared to their own manifests. The most recent folder was
retained. A concurrent change in available disk space was larger than the
removed files. Only the recorded file lengths count toward cleanup totals.
