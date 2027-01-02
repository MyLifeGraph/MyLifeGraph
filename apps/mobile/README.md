# MyLifeGraph Mobile App

## Date controls

Setup, Planner and Deadline Plans share the Material date dialog, including
year navigation and keyboard entry. Large text and short landscape layouts
use compact calendar typography. Opening a date outside the editable range
positions the picker at the nearest allowed day. Cancel preserves the draft.
Morning and Evening retain their separate check-in calendar.

## App blocking validation

The Android plan editor reports per-plan app or website limits before sending
a save. If usage access is missing, a retained daily budget can cover the
original targets or a subset. Remove the budget or restore access to add new
targets. Corrections stay in the same draft.

In the plan editor and Block now, **Websites → Enable websites** opens the
website disclosure. **Rules → Allow usage access** opens the budget disclosure
and, if needed, Android usage settings. **Set up protection** opens Permissions
& limits. Returning refreshes access on the same tab. Consent applies to the
device immediately. Only Save writes the plan.

## No limit Focus

Manual Focus supports `focus-open-end-v1` with a true elapsed stopwatch and manual
Finish/Abandon. The equal 3×2 choices are 25/45/50, 90/No limit/Custom; large text
wraps to fewer columns. Fixed scheduled Focus remains timed. No limit requires
its authenticated backend capability and additive migration; an old server gives
an honest error without a legacy write fallback. Timed V2 responses remain
unchanged; nullable open-end rows require updated clients. Coach/Insights support
absent planned time while retaining actual minutes. Android's optional local
notification counts up without an expiry alarm. Phone Lock uses its independent
Timer or NFC; emergency access is unchanged. Notification-shade resume no longer
triggers a network reload that temporarily disables active-session controls.
Release and hosted-migration evidence is recorded separately in
[Verification](../../docs/verification.md#current-verified-baseline); physical
Samsung notification/background acceptance is not inferred from those checks.


Focus uses a compact header/start card and pull-to-refresh instead of a header
refresh action. Duration, optional linkage, recovery and canonical start/finish
behavior remain unchanged. Phone lock setup exposes an actionable
`Permissions & limits` button when native readiness is missing; returning from
that setup, foreground resume and pull-to-refresh recheck readiness while keeping
the Timer/NFC/allowed-app draft. A Phone-app prerequisite has its own short hint.
Ready devices retain the existing review/confirmation flow in both entry paths.

Android Phone lock is a separate Plans entry below Block now, also an optional,
initially-off Focus start row. The shared `/settings/focus-protection/phone-lock`
sheet reviews Timer/NFC and allowed apps. Focus returns a draft there and activates
it only after canonical start; retrying failed device activation does not start a
second Focus session. The failure and retry action appear together above
the running timer so a transient message cannot cover the action. During a running Phone lock, native control/overlay surfaces
retain Phone / Emergency, allowed apps and disclosed NFC recovery. Home/ordinary
apps are covered, essential system/dialer functions remain available, and the
consumer Android/OEM limits still apply. Existing plans/Discipline/Focus records
retain separate authority. See [native contract](../../docs/android-focus-protection-v1-contract.md#phone-lock-additive-device-local-mode).

Normal Android Focus sessions also have a device-local ongoing countdown and a
one-time timer-ended reminder, independently of app-blocking. Permission denial
does not stop Focus; notification tap opens the existing session route and expiry
never completes a record. Background delivery has the Android limits documented in
[Notification Delivery](../../docs/notification-delivery-v1-contract.md#local-android-focus-timer).

An already loaded active Focus session retains its timer on foreground
refresh, with the clock corrected immediately after suspension. The canonical
read still runs; completion/protection actions wait for it, and read errors use
the existing Retry surface. Cold starts still load authoritative session data.
Abandon and emergency-release confirmations stay bound to the session that
opened them; a replaced/ended session or unfinished/failed refresh requires a
fresh review. An older in-flight history read cannot undo a confirmed reflection
save or deletion; subsequent fresh reads remain authoritative.

Blocking plan status uses existing semantic colors: native daily-budget Tracking
with remaining allowance is green; effective Active blocking is red, including
weekly or other OR rules while budget remains. Scheduled/Paused/Expired stay
neutral. Rim, icon and pill agree without layout, label, permission or enforcement
changes; remaining minutes alone never fabricate working tracking.

App and website pickers keep the reader's viewport through rapid selections and
new website additions. Temporary anchoring space does not survive a changed search
result set; short filtered lists do not retain empty scrollable tails. Selection,
icons, saved targets and native rule authority remain unchanged.

Compact editors use the same themed fields, heading, scrollable content
and action layout on phones and desktop. Confirmations name the affected
item and make removal distinct from going back. The in-page Inbox gives
message titles the full width and puts controls below the message. Push and
in-app reminder options group delivery and schedule separately. The Quick
actions list groups check-ins above Focus and Habit completion. Weekly review
shows the totals first and expands Habits for the breakdown. Quick actions keep
saved status in the row and short purpose hints in the accessibility label.
Inbox counters describe the actual loaded list. Personal learning and reminder
limits use on-demand explanations. Password recovery shares the sign-in frame.

Planner's Add menu groups Task and Habit, Exam and Assignment, then Fixed
commitment. One-time and weekly appointments reveal only the applicable
date or weekday and clock controls. Going Back from the review of a new
commitment preserves its local draft. Creation drafts and failed edits stay
separate. Exam settings separate rhythm, limits and availability. Weekly
assignments show the first deadline, workload and planning rules across
three steps. Creating a preview still reserves no time.

Tasks can be reviewed with no deadline, a day or an exact due time. Only
`Plan for me` opens automatic scheduling. Appointments use start and end
times. `No fixed time` offers a task instead. The `Repeat *` selector shows
all three Habit cadences without preselecting one. Descriptions and locations
open on request unless already populated. Calendar import groups read-only/no-sync status and uses
event-local date badges, readable dates and explicit exclusive all-day ends.
Coach phone consent shows three icon-labelled categories with cloud/provider and
deletion disclosures still visible. Speech models share one grouped list; unsupported
devices have a clear 64-bit Android notice and still cannot download or activate.
These presentation refinements do not add a cloud permission or a new API.

Phone lock checks the device's installed-app disclosure before opening the
shared Allowed apps picker. If needed, a separate local confirmation can
update only that consent in a freshly read configuration. Cancel leaves it
unchanged. NFC chip naming, removal and replacement retain their explicit
checks. Native enforcement and unlock proof are unchanged.

Capture editors keep the reviewed owner/date/branch identity with each in-memory
draft instead of silently rebasing at Save. Concurrent edits use the existing
conflict response; calendar reads cannot authorize overwriting newer answers.
Insights Compare/Top patterns retain available correlations on a source refresh
failure while exposing Retry. Legacy Focus foreground recovery enforces the
recovered app immediately on that check, without changing permission gates.

Android website blocking attempts bounded, address-bar-only `about:blank`
navigation of the denied current tab before the existing offline block screen.
The observed English Chrome security annotation is excluded from host parsing;
saved-domain validation and focused-search guards remain unchanged.
Package/window changes and unsupported actions stop that operation; whole-browser
rules keep priority. App Return opens MyLifeGraph directly (Home on launch failure) and
does not release Strict, a Focus lease or any blocking rule. See Focus Protection
for consent, API/browser support and physical-device verification limits.
Recognized Samsung Smart Capture and System UI screenshot events keep the
visible app block and its existing countdown in place.

Android app blocking and Phone lock try to pause the blocked package and
move it to the background once the overlay appears. This requires a matching
application window and keeps the Return countdown. A website-only rule uses
the current tab's local blank page where supported, with no browser-wide media
key. Apps that support background playback can keep playing. The app does not
change system volume or require notification access for this behavior.

Check-in-only Insights supports per-pair exploratory/consistent associations
without Focus sessions. Computable rated-Focus comparisons take precedence
per pair, unchanged; missing comparisons can use check-ins even when some Focus
history exists. Scatter data follows that same source. The fallback reads the
existing Skillset projection only and does not
change backend learning, Planner preferences or sleep recommendations. See the
Personal Learning contract for exact source and confidence gates.

Android app protection now recovers missed foreground events/reconnections using
already-consented UsageEvents and the existing five-second usage cache. Stale,
own/System UI and locked/screen-off observations cannot resurrect a target.
No new permissions, UI-node reads or cloud data are introduced; OEM/force-stop
and missing-access startup limits remain explicit in the Focus Protection owner.

Tap the existing general/early Insights evidence icon for its compact explanation
dialog; long press still shows the short tooltip. Inline layout is unchanged.

Insights Overview now keeps sourced general guidance visible while collecting,
and shows descriptive check-in/sleep or terminal-Focus summaries after seven valid
distinct days per measure. Small red/amber/green evidence marks supplement labels.
Existing mature pattern/sleep evidence, disabled/error states, correlations,
Planner inputs and backend contracts are unchanged; see Personal Learning.

Coach uses the existing full-size More actions / First actions overflow arrow
when its always-open header icons exceed the available width. Other tabs remain
unchanged; horizontal swiping and title-bounded layout are retained.

New Habits without minutes save as manual, unscheduled Habits; entering minutes
keeps the existing planning preview. Settings opens Profile in a separate
view on phones. Back returns to the list. Wide layouts use a detail pane.
Morning Sleep start/Wake time use 15-minute quick
adjustments without rounding imported values. The hosted operator Coach accepts
numbered `gpt-M.m-sol`/Standard provenance (including 6.1 and 6.2) with Fast off.
The label uses the requested ID, and a reported ID must match. This preserves
`gpt-5.5`/Fast replies and the unchanged local-development provider.

The Blocking editor separates Rules / Apps / Websites with adjustment, app-grid
and globe icons in the existing Customize-style selector, retaining its name/icon,
rule drafts and fixed Save action. Apps and websites move selected targets to
the top immediately and restore original order on deselection. After catalog
consent, opening the editor no longer waits for installed-app names/icons; Apps
loads with retry while the draft remains editable. Its 92%-height sheet scrolls
normally; dismissing by pull requires a new downward gesture starting at the top
of both section and active target list, and remains disabled during Save.
Both editor tab sets also use the existing root-page swipe mechanics in their
content area. Section selection and independent scroll positions remain in sync;
focused text editing and horizontal controls keep their gestures. Customize uses
the same top-only pull-to-close rule, including Save protection.
Selection reordering anchors
visible mid-list rows rather than scrolling the user to the top. Website
checkboxes use locally bundled brand geometry for known hosts, neutral fallbacks
for unknown hosts and category suggestions; they make no favicon-service request.
Apps use their actual installed Android icon bytes, retained by package identity
while selections reorder. Time
windows and Shared daily budget expand when enabled; disabled rules are omitted
on Save but preserved in the draft. Plan drag handles use the 500ms Flutter
long-press threshold and preference-aware haptics.

Approved local polish: Morning adds a directly visible compact optional note and
reviewed dictation; Evening adds a right-side microphone at the original field
height without moving its other inputs.
Health Connect shows source-backed Sleep/Steps/Heart rate/Resting cards with
separate heart-data consent and no synthetic Stress value. Coach's header menu
contains optional **Coach data** controls for cloud phone summaries, separate
from local Blocking consent. Daily app time, Top apps and Blocking attempts stay
directly visible; Reload/Delete share a row. Study motivation remains unchanged
behind its existing backend capability gate, above the new Morning note.

Blocking cards open Edit directly; busy taps never open fallback details.
Strict/Focus locks show a short hint, and read-only Details is a separate menu
action. Cards retain persistent drag-handle order and accessible
Move up/down actions. Hold the six-dot handle for 500ms; an armed drag
uses the saved haptic preference. One sliver viewport allows edge auto-scrolling.
Revision-checked exact-ID ordering is available under Strict/Focus without
changing any rule definition. Cards show short rule/time summaries and target counts;
full weekly windows remain in the editor/details. Customize separates Content /
Style / Delay with a compact expandable same-renderer draft preview and Save
fixed outside the scroll area. All existing icon, accent, layout, background,
text and delay choices remain available; large-text/keyboard layouts retain the
preview through Expand preview. Desktop/web preview remains a labelled approximation.
All themes remain supported. Strict Unblock waits only on the visible foreground
Strict screen; leaving or restarting resets the pending request. A notification
shade suspends completion but does not reset it. Unblock offers 15 minutes or
permanent Strict-off before starting its wait, and completion is automatic only
after all native conditions are met. The finite
block-screen Return timer and Android essential exits are unchanged. Planner
creation, rescheduling and drag/drop are explicitly outside this change.

## Android blocking plans

Foreign overlay/keyboard window events are classified through Android window
ID/type metadata, not an AppBlock package blacklist. Confirmed overlays preserve
the budget app/host and its timestamp; true application windows still clear or
replace them normally. The bounded process-local removal cache retains no app
content. No new permission, cloud data, or usage-counting rule is introduced;
unknown/OEM window metadata and physical two-blocker behavior need device testing.

The daily-budget timer ignores System UI and own notification window events when
remembering the budget app. Actual app entry still comes from Activity resume.
Closing the shade is not dismissal; explicit swipe dismissal suppresses the
display for that process-local app/plan visit, without changing protection.
Usage reduction retains time when one same-app activity pauses while another
class remains resumed, without counting overlapping classes twice. Device/OEM
acceptance is distinct from native regression tests.

Pending NFC verification shows only its scan dialog, not timer instructions
behind it. Cancel ends the unlock request and returns to locked Unblock.
A successful scan keeps any remaining configured wait/other conditions; only
a positive remaining wait shows Stay on screen. Immediate NFC needs no warning.

Unlock method lists registered NFC chips by name with compact Remove actions
and Add chip. Registration accepts two matching scans separated by removal;
blank and previously written payloads stay untouched. Up to eight chips may be
registered, including a backup. The old single chip remains Main chip. Changes
require authorized Strict/Focus edit access; the last required chip cannot be
removed and no lost-chip recovery bypass is provided. Successful scans retain
reader ownership until removal to suppress held-chip redispatch. Device/OEM
verification remains necessary; this is local-only and adds no Cloud data.

NFC registration keeps the in-app scan dialog within Strict-screen visibility.
Scan the same tag twice, removing it between scans; payload contents are not
read or written. Verification uses the registered stable identifier. Tags with
empty/random identifiers are unsupported. Missing protection prerequisites link
to Permissions & limits before activation; native Strict checks remain intact.

Blocking modal editors own keyboard insets. The underlying device-tool shell
does not shrink behind them; other routes retain their existing resize behavior.

The Android-only shared header shield and Settings entry open App blocking:
Plans / Strict / Insights / Customize. The dedicated route owns its navigation;
the main shell bar is hidden there. Flutter reuses the existing four themes and
tokens. Named plans combine Focus, weekly windows, timers, Always and daily
budgets. Targets can be apps or explicitly consented website domains and
visible path prefixes. Customize > Delay also configures a separate Emergency
release method. An in-place APK update reschedules saved protection and checks
system grants on return. Native
Strict guards, local usage charts and block-screen customization remain entirely
on-device. Permissions retains the existing master and independent Focus DND
controls; named plans own app/domain selections after migration.
The header retains only Permissions & limits on the right. Pull down at the
top of any Blocking tab to reread local status; Insights also reloads usage.
The theme-owned indicator supports short lists and coalesces repeated requests.
Writes, editors and active reordering suppress refresh; failed reads retain the
previous data. Pulling does not reset a Strict unlock request or upload data.
Switching the usage period clears the previous period's chart and app totals.
A failed read for the newly selected period can be retried with Load usage.
Repeated taps for the same period share one pending read. After 30 seconds the
screen offers another attempt and ignores a late result from the old read.
When a native update reports lost usage access, the screen discards old charts
and pending results. Restoring access requires fresh measurements.
Blocking Insights uses installed Android app icons in the unchanged leading
slot. Missing/invalid icons retain the generic fallback; native PNGs are local,
optional additive response fields, not a catalog upload or usage change.
Plans keeps website limitations at explicit consent instead of a permanent
browser-list paragraph.

`blocking-plans-v2` is checked across the native/Dart device channel (explicit
registry coverage, no FastAPI counterpart). Editors retain their opening
revision. Legacy Focus lifecycle/DND authority is unchanged. Website observation
is opt-in and restricted to known address-bar IDs, not page content or universal
DNS filtering. The offline block page returns Home rather than immediately
revealing a blocked browser tab; it does not rewrite third-party tabs.
See [the complete native contract](../../docs/android-focus-protection-v1-contract.md).
No new cloud data or migration is required. Build/test evidence and outstanding
physical-device checks belong in [verification](../../docs/verification.md).
Settings names the shared entry `App blocking`. Delayed catalog opens are
single-flight, including repeated Strict Wi-Fi/NFC setup activations before the next frame;
obsolete usage results/errors cannot replace the selected range.
Revoked access still permits removing retained domains and reducing/removing
budgets. Plan/Strict/Customize save failures keep drafts; pending saves freeze
keyboard edits. Foreground refresh updates timed statuses and stops when hidden.
An authorized Strict edit can remove a retained Wi-Fi requirement while offline;
adding it still requires Wi-Fi readiness.

The target editor bounds its independently scrolling app list and pins Save,
selection counts and a disclosure icon above keyboard/navigation insets.
Social media/Games presets reflect full installed-category selection while
remaining additive. Larger, high-contrast checks use existing theme colors.
Search/collapse do not save or clear targets.
The active local tab uses a quiet selected pill. Plan cards expose their actual
weekly windows in device time; usage charts show measured durations and range
totals using readable `m`/`h`/`d` elapsed units rather than large minute counts.
Strict keeps its existing layout and Limits, using compact minute units
without an extra explanatory line.
Its controls use shared 16px rounding, at least 48px height and 12px gaps.
Lock now stays primary; Configure is outlined. NFC timer/action/status are
separated, and Unlock choices remain stacked and scrollable on small displays.
Weekly clock rows share the plan-card center axis. Android Customize embeds the
same native `BlockingScreenView` as the actual app overlay, in a bounded phone
frame. Its Return replays only its own preview countdown; it never records an
attempt or changes blocking. Web/unsupported platforms label their approximation.
Saved appearance changes recreate the native preview. Text may wrap and scroll.
The Android preview forwards taps only: swiping over it scrolls the containing
Customize page. Its edit action sits above the preview; the actual block overlay
retains its native inner scrolling. Strict/active-Focus edit guards still apply.
Strict activation shows Active and Unblock without a countdown or NFC scan. Only
explicit Unblock starts the native monotonic wait; completion rechecks every
condition. Invalid boot/start identity requires a fresh deliberate request.
The six selectable icons use fixed outline vectors in native preview, actual
app overlay and offline website SVG (a selected shield is a shield, not a
diamond glyph). Background retains all four independently saved theme choices:
Liquid Glass, Dark, Light and Space, with contrasting text/icon foregrounds.
The delay picker includes 1/3/5/10/15 seconds and minute presets through 15m,
retaining the existing immediate/20s options. The real oval Return fills from
left to right and enables only after a monotonic deadline, rechecked natively.
During a pending app attempt, Home/own-app navigation retains the overlay; Return
removes it immediately before opening MyLifeGraph. Rule expiry and essential
Android safety escapes remain. Emergency release is unavailable until Strict is
disabled, including during its temporary editing window. Normal Return never
releases a plan or unlocks Strict. This is not a tamper-proof/kiosk mechanism;
the separate offline website screen is not the native app preview renderer.

## Branding and native timer display

Android timed blocking plans additionally show a silent native notification with
the plan name and OS-updated countdown. Pause/disable/delete/expiry remove it;
notification permission denial does not disable blocking. This is independent
of FCM and Cloud consent. Tap opens the app. Under App blocking → Permissions
& limits, “Show timers in Do Not Disturb” defaults on for the silent Blocking
timers channel, including foreground daily limits. Android policy access can
allow an exception on an unmodified channel. Check the channel in Android
if prompted. Off hides just these countdowns during DND. Android and Focus
silencing rules can still hide them. Focus timer, check-ins and other push
channels do not inherit an exception.
The launcher/PWA/default app-brand tile now use approved Liquid Glass artwork;
explicit theme-colored marks and status icons preserve the original silhouette.

## Main-page refresh

Today, Insights and Planner support pull-to-refresh at the top of their primary
scroller; Coach does so in its chat scroller without moving the fixed composer.
Below 600px ordinary Insights/Planner/Coach header refresh icons are omitted;
desktop icons and explicit error retries remain. Refresh awaits existing reads,
never sends Coach questions or replays writes, preserves drafts/filters, respects
in-flight command guards, and keeps guest reads local. Today Full week stays
lazy unless expanded. Existing error/stale panels retain their authority.

## Android updates

Settings > Account & app > About MyLifeGraph > Updates reads the installed package version and checks the public
GitHub release feed, including completed pilot prereleases. Numeric build codes
and matching signing metadata determine compatibility. App startup/resume checks
are non-blocking; each newer build can show one device-persisted notice, with
Close and Download now. Manual checks/downloads remain available after dismissal.
Downloads open externally and Android owns installation confirmation. No new
permissions, account writes or web updater are introduced. See the
[Android update contract](../../docs/android-app-updates.md) for failure,
throttling, release-selection and persistence details.

## Reversible flows and wearable suggestions

Morning projects Watch/saved instants into the current profile IANA timezone
once, uses that zone for manual clock edits, and saves canonical UTC timestamps.
DST gaps/folds in manual input require correction; known Watch instants retain
their exact offset-independent identity. Today timed sources and Task deadlines,
Focus clock labels, and Assignment Series editors use the profile timezone too.
Device time remains intentional for guest flows and Android app-blocking rules.

Compact Watch settings retain connect/sync, permission access and overflow
stop/delete actions with unchanged consent. Calendar import groups source and
file selection, hides the never-imported empty events card and keeps Last import
details; desktop puts events alongside the source. For an empty preparation list, Exam and Assignment
are available directly. Exams start with name and profile-local deadline.
Continue opens Study time. Optional Study settings summarize rhythm, limits
and availability and expand one group at a time. Back returns to the preceding
step with the draft intact. Capacity checks and validation remain available.
Its shared account-budget control edits the same daily
limit as Settings: an unset limit proposes 8h in the dialog, saved only by
explicit confirmation. Existing limits and per-plan defaults are unchanged.
Pending Exam previews show To plan/Proposed/Unplaced, compact study blocks and
optional Plan details. A successful Exam proposal opens Review study plan;
Close/Back keeps the preview, and Review preview reopens it from the card.
Confirm/Edit/Discard reuse the existing guarded flows. Confirmation remains
separate from creating a preview. The focused sheets prevent background text
bleed while retaining each theme's palette and Liquid Glass lighting.
These presentation changes reuse existing
Liquid Glass tokens and all original mutation/confirmation boundaries.
The single-plan editor scrolls its fields independently of the action footer.
Paired actions in editors and confirmations fit their labels at the trailing
edge. Long labels stack there without reducing tap targets.
The compact Exam heading stays visible while scrolling; short keyboard-constrained
viewports move it into the scroll area to preserve reachable actions.
Cancel and Continue lead to Back and Create preview above the keyboard. Large text stacks the actions without hiding fields or changing
validation.

Morning/Evening warn before discarding unsaved edits through Back/Close.
Date changes are immediate and retain each visited draft/step in route-local
memory, including notes and edited sleep times. Saving one day does not close
the flow while another visited day has unsaved answers.
This does not persist incomplete forms or protect browser refreshes. A connected
Android device can offer `Watch sleep / Use times` when Morning opens. Acceptance
is explicit; saved/manual/voice values are never silently replaced, and normal
Save remains necessary. Health consent and device permissions are prerequisites.
Inbox adds `Dismissed`, `Restore` and `Load more` (30-row increments, 1,000 ceiling).
Focus history adds `Correct time` for completed sessions within their original
recorded duration. Both commands require the new database/API rollout. History
plans offer `Plan again` as a separate preview, never an automatic reactivation.

Settings search filters available controls on the device, including nested
reminder and account options. It recognizes English labels and common German
terms. Searching does not request permissions or change settings. Selecting a
nested result opens its destination and highlights the relevant control.
On wide layouts, Appearance, Profile, reminders and account details open beside
the menu. An active reminder editor survives narrowing the window.

Settings > This device > Appearance offers Dark, Light, Space, Liquid Glass (default)
and Liquid Glass Legacy. The existing `liquidGlass` choice follows the current
design. Choose `liquidGlassLegacy` to keep the earlier graphite appearance.
Startup, sign-in, guest mode and signed-in pages share the device's choice.
A missing, invalid or unreadable preference uses Liquid Glass without writing
to storage. A saved choice, including Dark, takes precedence.
Settings also offers `Haptic feedback`, default on, persisted on this device as
`app_haptic_feedback`. Shared Capture choices/ratings, Today task/habit actions
and optional-info heading long-press use restrained Android/iOS feedback. Web
and desktop do not vibrate; no backend or account setting is changed.
Shared information icons retain their 44px targets without a resting frame.
Headings provide long-press help in addition to the visible information button.
Long-press help uses a small anchored popover without a Close button; tap outside,
Back or Escape to dismiss. Long explanations scroll; there is no reading timer.
Today puts the progress count, streak in days and available check-in values
above the day plan. A previous check-in carries an explicit date. For today's
values the date is available via tap, tooltip and accessibility label.
Today supports confirmed deletion of ordinary tasks via long press or details.
Task/Habit outcomes and the progress count respond immediately,
unconfirmed failure restores the prior display, but a saved write survives a
failed reload. Conflicting actions remain locked until reconciliation finishes.
Light, Dark, Space, Liquid Glass and Liquid Glass Legacy use the same structure.
Header actions share a floating capsule with the theme's own colors. It reserves
whole 44px action targets and scrolls horizontally on narrow screens.
Large text puts actions above the title. Today's timeline uses a shared spine
with a category dot and a text label for each appointment. Preparation's
shortcuts can wrap below long labels. Planner keeps Add, Days and List together
below the heading if needed.
Island icons have no individual resting tiles; circular interaction feedback
and a visible keyboard focus ring retain their accessible targets.
Both string-title pages and loaded Today/Insights headings reserve title space
for the capsule. Route/tab visibility is subscribed while closed as well as
open, so leaving a page dismisses it. Direct IconButton actions retain labelled
semantics, focus and dismiss on screenreader activation; unread Coach notices
retain the native button tap semantics too. Custom action widgets call
`AppHeaderActions.dismissForAction(context)` before their guarded callback.
Fitting icon rows use all available title-bounded space without a scroll arrow.
Only overflowing rows add `More actions` / `First actions`; their arrow scrolls
to the corresponding end without closing the island. Resizing recomputes whether
it is needed. Exceptionally narrow widths retain swiping and a passive edge cue.
Personal learning and In-app reminders use compact switch summaries; import and
Today omit redundant instructions/category labels. Consent, warnings and state
remain visible. Compare keeps its heading full-width, then places correlation values
and insufficient-data status beside their explanation for every 7/14/30/90-day
window on normal phone sizes, retaining stacked large-text layout. The action says
`Longer period`. Skillset starts with all dimensions selected unless a saved choice
exists. Overview copy is unchanged.
Liquid Glass adds violet lighting and a subtle graph motif across shared surfaces,
navigation and Material menus/controls without moving content. The selection is
device-local (`app_theme_mode=liquidGlass`); no cloud change is required.
High Contrast uses opaque surfaces without decorative glass effects. See the
[visual owner](../../docs/frontend-visual-system-v2.md#liquid-glass).

Manual Morning/Evening supports today plus seven earlier calendar dates using
the existing reviewed Capture save path. The date picker opens/selects directly;
saved complete branches have green outlines, open past days red outlines,
unknown reads neutral, and Today a filled theme-brand circle with a readable
on-brand number. Morning and Evening histories remain separate. Drafts are not
editable during Save (including keyboard/accessibility), and footer Back is
disabled during loading/saving; failures restore editing. Repeated Retry reads
are single-flight, preserving the selected date after delayed responses. Drafts are not
shared across accounts/timezones and are not persisted; historical Morning needs explicit
sleep times. Voice review remains today-bound. Focus's optional start reminders
are a passive list with one Ready & start confirmation, never persisted/scored.
Items remain editable in Settings → Setup → Focus setup. Planner distinguishes releasing time
reservations from removing a Task/plan; Habit management remains ownership-aware.
Historical Focus data and separately imported calendar events are preserved.

Insights → Advanced → Past compares adjacent 7/14/30-day periods or aligned
Monday–Sunday weeks. It reuses Personal Patterns with missing-data gaps and
an exact-values disclosure; Learning/Discipline are labelled trailing summaries.
Rolling includes today with no overlapping dates; Weekdays' current curve and
legend end today, while the previous week covers Monday–Sunday.
The additive API observation `sleep_hours` includes non-Focus Morning check-ins
without changing existing correlation calculations. New API deployment enables
that extra coverage; this change needs no database migration.

Evening Sport/Social choices match stress influence button sizes. Specific
blocker appears immediately below the chosen option within the stress-source
list. Selection first highlights the row and reveals a chevron; a second tap
opens/closes the input. New selections start collapsed; existing text is retained.
The borderless field grows inside the selected card. Each source has its own
rounded, softly tinted surface. A single Info
control beside the question explains the choices. Each row retains its own
tooltip. Check-in ratings and stress
sources distinguish selection from neutral hover and keyboard-focus outlines.
Settings no longer duplicates Coach or Speech controls: both stay in the Coach
composer. The speech sheet shows all model rows directly when On-device is
selected, including after reopening, above Android's navigation inset.
Selected and Downloaded labels distinguish the persisted source and local files.

Coach provider changes invalidate old capability/retry state even during a
pending refresh. Capability and completion provider identities must match the
selection. Upstream account-quota errors use provider-neutral copy even from an
older API; per-provider and account-wide quota policies remain unchanged.

Coach shows remaining turns beneath the composer model name, freeing header
space without changing quota, language selection or provider actions.

Morning and Evening final action labels are simply `Save`; validation,
draft review, retries and persistence remain unchanged.
Manual check-in headers keep their eyebrow/question without an introductory
subtitle. Voice-review and saved-answer update guidance remain visible.

Day plan shows Morning and Evening with quiet status dots. Hover or keyboard
focus reveals the current row's actions. A first touch reveals them and a
second tap on the row or its action goes straight to the matching flow.
An outside tap dismisses the reveal. An explicit Evening entry here opens
today even before noon. Quick actions retains the missing-yesterday shortcut.

Coach and Ultra Quick each have a compact English/German flag toggle, saved
separately on this device, with English as default. Coach uses `coach-language-v1`
for German replies, uncertainty and safety text; the rest of its UI is unchanged.
The language is pinned to exact retries. Ultra Quick changes only the speaking
guide, still accepts both transcript languages, and retains review/final Save.
No app-wide localization is claimed. Updated API deployment is required before
German Coach requests work, together with the additive Coach language-completion
migration. The English request payload remains unchanged.

Gemini BYOK includes a compact Model dropdown (3.6 / 3.7 / 3.8 Flash, default 3.8)
in the existing Coach provider sheet. The non-secret choice is
saved per account on this device; keys keep their existing storage policy.
Coach capability/send headers carry the exact selection, with mismatch rejection
for old servers and a fresh request ID after changing provider/model.
The updated API and additive 3.7 allowlist migration are required before using
3.7; older apps cannot parse its history. Ultra Quick extraction is unchanged.

Mobile/tablet Planner separates `This week` and `Planning` without changing scheduling.
At 1280px and wider with text scale below 150%, all themes show the calendar
beside a Planning column with one `Add` button. Mobile Planning and the desktop
column show calendar preferences after the summaries unless availability needs
setup. List gives an empty day one dated row. Tablet and large-text layouts
retain the two-view flow.
On phones below 600px the Planning Add button fills the content width.
Calendar import sits in the loaded page header, beside Refresh when visible.
The view toggle stays on its own row. This week has an outlined `+ Add` in the calendar
heading; Planning retains a compact Add below the toggle. Only Planning shows
`Plan around calendar events`, avoiding imported busy times without changing
the source calendar. Upward touch swipes starting on Planner's bottom navigation
open the same Add new menu; content scrolling does not.
The calendar's Days/List icons remain beside its heading; all day appointments
expand within the outline and scroll with the page, not inside a capped frame.
Unscheduled Tasks support completion and confirmed removal (restorable in
Today → All tasks). All tasks includes Dated/Undated filters, initially both.
The shared refresh coordinator also refreshes retained Today command views.

The Coach composer's speech-source icon selects
Server (default) or a downloaded multilingual model on 64-bit Android:
Whisper Tiny (~104 MB), Whisper Base (~161 MB), Parakeet V3 (~670 MB).
Tapping On-device reveals model rows for download and activation. Web shows
the catalog with Android-only actions disabled.
Speech source/model sheets sit above app navigation and respect Android's bottom
safe area; all models remain scroll-accessible on short screens and at large text.
Downloads are explicit, cancellable and SHA256-verified; on-device inference
keeps audio local and never silently falls back to Server. Web retains Server.
See the [Coach contract](../../docs/phase-10-controlled-coach-plan.md#flutter-contract).

Android app blocking uses per-app, combinable Focus/weekly/always/temporary
rules, with a reviewed bulk editor and unchanged permission/emergency gates.
Legacy configurations remain compatible; no Cloud schema or API is changed.

Plus also offers **Ultra Quick Check-in** (`/ultra-quick-check-in`): Morning,
Evening, or Quick note. The existing 30-second speech recorder produces editable
text. Morning/Evening explicitly request `daily-capture-draft-v1`, using the
chosen Coach and shared allowance, then open the original form for review and
missing required values. No capture is written until the original final Save.
Proposals are memory-only, owner/day/timezone-bound and applied only after a safe
current branch read; manual form behavior is unchanged. Suggested clocks use the
profile timezone and reject ambiguous DST instants for manual correction.
`quick-notes-v1` saves only explicitly confirmed optional Coach context, not
ratings or streaks. Saved notes can be read/deleted; retries retain identity.
Morning/Evening show a short speaking guide in manual form order. It is an
empty-field hint immediately on opening, without tapping the field, and stays
visible during dictation, including
when earlier text exists. Guide text is never inserted into the transcript.
The three mode choices share one mobile row with wrapping labels.
Guest/mock makes no authenticated calls. These endpoints require the matching
additive Cloud/API release; code presence alone does not prove availability.


Settings also includes optional **Push reminders** (`android-push-v1`). Android
asks explicit Cloud/device-delivery consent and OS permission; sleep, deadline,
pattern, Morning/Evening check-in times and quiet-hour preferences remain
independently editable. Check-in switches default off and appear only with a
supporting API. A saved check-in suppresses that day's reminder. Web can turn
the account setting off, but does not register for browser push. Native data-only
receipt checks the current owner/session/registration and expiry before showing
fixed generic copy. Logout disables receipt before token cleanup; foreground
resume refreshes registration. Force-stop/offline/OS restrictions can suppress
delivery. The existing in-app Inbox remains a separate feature.
The additional default-off **Streak reminders** checkbox appears only when the
server exposes migration-backed support. It requests both ten/five-hour reminders
before a missing day's existing catch-up deadline; master consent and Android
permission are still required separately. Completed/unproven dates and quiet-hour
windows are skipped; tapping the generic notification opens Today. Old servers
hide this control; updated native receipts are required. Existing check-in tap
routes remain supported. Quiet-hour controls wrap at narrow/large-text sizes
without changing the ordinary row or settings semantics.
Builds use the public Firebase client config via `FIREBASE_ANDROID_CONFIG_BASE64`
or ignored `android/app/google-services.json`; no sender/service-account key is
allowed in Flutter. The signed release workflow requires the matching protected
`pilot-release` secret; the existing signing identity is unchanged.
See [Notification Delivery](../../docs/notification-delivery-v1-contract.md).

Settings includes optional [Health Connect](../../docs/health-connect-v1-contract.md).
Android 14+ can explicitly allow steps/sleep reads and Cloud sharing, then sync
the last seven calendar days. Existing consent permits a foreground refresh on
Android app open/resume, throttled to one attempt per 15 minutes; it never opens
a permission prompt automatically. Web/older Android can manage Cloud sharing and
delete imports but cannot read Health Connect. No Garmin developer account is
used. Permission, data availability, Cloud rollout and physical-device behavior
must be verified separately; existing manual check-ins stay unchanged.
Watch data adds a large watch icon and a finite state fade. `Connected` requires
current sharing, matching device, supported Health Connect and permission;
other-device, unavailable, unknown and disconnected states stay distinct.
It is not a Bluetooth or freshness claim and adds no automatic connection.
App blocking uses a green rim for native-active plans, a subdued text-colored rim
for native daily-budget Tracking, and neutral scheduled/paused/expired cards,
with explicit status pills. Move up/down leave the visual menu; drag/drop and
accessible handle reorder actions remain. Discipline's fixed lock has
a slow rotating optical ring only when locked and visible in the foreground;
Reduced Motion freezes it. Unlock method opens Unlock settings, then the method
editor, retaining every condition and named NFC chip control. Stay on screen
defaults off for new/disabled configurations; change it only with Discipline
fully off, never in a 15-minute release. Active legacy configurations keep their
previous stay-required policy until deliberately configured. Optional stay mode
shows an amber warning and resets on tab/app exit, not notification shade.
Stay focused cancels the request without disabling protection. A delayed new
Unlock/NFC start cannot survive a tab, route or app exit;
returning requires a fresh action. Enrollment remains bound to its visible method
editor, while ordinary refresh preserves pending admission. Background mode
retains a deliberate same-boot request and reconciles native conditions through
service ticks/inexact alarm; OS restrictions can delay completion. No exact
background deadline or reboot unlock is promised. `Lost NFC chip?` permits
replacement enrollment while NFC Discipline is locked: two matching contacts,
revision/foreground checks, no unlock proof or other settings changes. Old chips
remain valid; a full eight-chip list requires explicitly selecting one lost chip
to replace. This deliberate self-control recovery is not strong authentication.
Native keys
stay Strict; student-facing copy is Discipline and Block now.

Settings omits its own navigation cog while retaining Coach notices and Back;
its compact header leads to search and Profile.
`Account & app` groups export, deletion and notices in `Privacy & data`.
`About MyLifeGraph` includes build information and `Website`, opening the public product tour
in an external browser (new tab on Web), without passing account data or
replacing the app route. It is also available to guests; launch failure shows
a short message and leaves Settings intact.
The Focus target dropdown
has a viewport-bounded scrollable menu so the final option remains reachable.
Android app blocking offers Focus sessions (the existing default), a confirmed
weekly day/time schedule, or Always block. Weekly windows use device time and
support overnight intervals. Notification silencing remains Focus-only.
Independent-mode emergency release turns off app blocking until re-enabled;
no Focus session is created or changed. The Android service, not Flutter or a
Cloud scheduler, evaluates these device-local rules. OS suspension can delay
checks; installed-device acceptance remains necessary.
Its app list can collapse from either end, clear all selections, or add an
installed-only Social media preset while preserving manual choices. All remain
device-local and locked during an active protection lease. The native overlay
ignores its own window-event feedback; actual app resume clears it separately.
Pilot privacy notice is available in hosted Pilot/Staging on Web and Android,
not in the local Development configuration.

Supporting copy is concise on mobile and desktop: Settings section summaries,
the duplicated Required Setup explanation, and the second empty-Coach notice
are omitted. Today retains its independent information controls with shorter
descriptions; Planner uses a plain-language subtitle. State, errors, consent,
costs, data-quality and preview/confirmation guidance are unchanged.

The Turnstile challenge uses its container width at initial render: compact
below 300px, flexible otherwise. Page padding is included in the viewport width;
the widget is not cropped or scaled. Token/origin validation is unchanged.

Android declares `POST_NOTIFICATIONS` for the recorder package's bundled service;
this build declaration neither requests permission nor enables OS/push delivery.
Coach dictation adds a microphone immediately before Send on Web/Android. The
user confirms server-side transcription once per signed-in app session and
records at most 30 seconds. The memory-only acknowledgement survives route
revisits, not sign-out/account changes or a full reload. Microphone permission
still applies. Remaining seconds and voice-level bars appear while recording;
display-only logarithmic scaling makes normal speech visible without modifying
audio, and reduced motion removes transitions rather than level feedback. The input
becomes a recording bar: X discards, square Stop inserts text for review, and Send
transcribes and explicitly sends through the existing Coach flow. Automatic stop
only inserts text; it never sends. Recording and pending transcription are
cancelled when another page covers Coach, its root tab becomes hidden, or the
app backgrounds; late results cannot update the draft. The pre-recording
consent dialog remains usable. See [Speech setup](../../services/speech_service/README.md).
The recording widget uses a cancellable domain request; HTTP and transport
errors stay in Coach data and `ApiClient`. Discard/account change suppress late
text and errors. Uploads set `followRedirects: false` for native adapters;
the existing web adapter leaves redirect handling to the browser, so the
configured endpoint must remain canonical. No UI or wire-format change is
implied by this separation.

Authenticated non-mock development accounts may test dictation and edit the draft
even when the development Coach is unavailable. Send still requires a ready
Coach. This exception does not apply to hosted builds or guest/mock sessions.

The permanent Coach frame starts below the fixed capability status
and includes the scrollable timeline and fixed bottom composer. It remains for
empty and populated history; opening or refreshing history scrolls to the newest
message. The empty state includes the no-saved notice and short static example.
The model icon before the microphone opens the existing provider/key controls
with Coach information in anchored popovers. Errors remain visible above the chat; the
main page itself does not scroll.
Sending follows the laid-out timeline end, but scrolling up suspends following:
incoming replies and their automatic history refresh do not reset that reading
position. The latest-message arrow resumes following, including size changes
during its animation; a new user scroll cancels it. Read-marker rules are unchanged.
At very small remaining heights the composer joins the same chat scroller.
This does not send a question or alter existing conversations.

The successfully loaded empty Coach chat shows a softly outlined
`Ask your coach anything` invitation below the no-conversation notice.
Existing messages, loading/error states, and request behavior are unchanged.

Flutter client for the AI Personal Coach / MyLifeGraph product.

Coach V4 is the current public surface. `coach-request-v4`,
`coach-capabilities-v5`, `coach-response-v4`, and `coach-history-v4` use
`free-coach-agent-prompt-v5`; stored V1-V3 responses remain readable. Hosted
users start with Project Coach (`Standard (provided)`) selected and may choose
one personal OpenAI/Gemini key instead; the selector remains visible on a
capability error, including with saved history;
there is no provider fallback. Android keeps BYOK keys in encrypted device
storage, while web keeps them only in tab memory. Android cloud backup and
device-to-device transfer are explicitly disabled so encrypted preferences or
provider keys are never restored without their device keystore. Capabilities
tests a replacement before it becomes active. Staging and pilot expose
Coach only with exact `COACH_SURFACE_ENABLED=true` and send keys only to a
configured HTTPS AI URL.

The public-signup VPS pilot, explicit shared operator provider, tagged-release
flow, and signed-device acceptance are owned by
`../../docs/vps-pilot-release-plan.md`. Their repository implementation exists,
but live infrastructure acceptance remains future work. Flutter accepts
current Supabase publishable keys, binds hosted
builds to distinct exact staging/pilot project refs, rejects a pilot build
using a legacy key or staging URL, displays persistent `Staging · Test data`
identity in staging, and implements the versioned adult-participation flow.
With `PILOT_PARTICIPATION_REQUIRED=true`, hosted auth shows the privacy notice
and explicit 18-or-older checkbox before account creation/Google OAuth. It
stores no pre-auth consent: only an immediately authenticated email signup can
commit in the same verified session; confirmation-link and OAuth returns use
the post-auth gate. The current small-pilot configuration makes confirmation
optional: Auth keeps the privacy link without a prerequisite checkbox, and
unconfirmed authenticated users can choose `Pilot confirmation (optional)` in
Settings. The existing page allows leaving without acceptance; `Save
confirmation` still requires a deliberate checkbox and authenticated write. Hosted
email sign-in/signup/reset/resend acquire a fresh, one-use Cloudflare Turnstile
token from the exact public origin and pass it only to the matching Supabase
operation. The web client also accepts the exact short pilot alias when the
configured origin is the production team URL. Its popup and Google return stay
on the initiating origin. Google sign-in navigates the current web tab directly
to the Supabase SDK's PKCE authorization URL. If the page has not left after
12 seconds, the form reports a launch failure and allows a retry.
Android keeps the configured WebView URL and native
callback. Guest mode is unavailable in hosted builds. No separate remote
real-data project, Turnstile widget, or remote acceptance state is implied by
this source.

Feature code keeps its data and presentation internals private. Riverpod
factories or widgets that deliberately wire multiple features live under
`lib/composition`; feature application/domain contracts remain directly
importable. A source test rejects new cross-feature `data`/`presentation`
imports except for one documented embedded Focus-reflection UI seam, so
boundaries cannot drift silently. Shell destinations share one immutable
descriptor for labels, icons, active paths, and Coach visibility while
GoRouter routes remain explicit. This is direct Riverpod composition, not a DI
framework or barrel API.

## Recommended Local Run

Use Flutter 3.44 or newer with Dart 3.12 or newer; these are the declared
minimums and match the pinned CI and hosted-build toolchain.

From the repository root:

```bash
scripts/start_frontend.sh
```

This starts Flutter Web on:

```text
http://127.0.0.1:7357
```

Default behavior:

- `USE_MOCK_DATA=true`
- `APP_ENV=development`
- `AI_SERVICE_BASE_URL=http://localhost:8000`
- No Supabase credentials required
- Sign in through **Continue as guest**

## Direct Flutter Run

From this directory:

```bash
flutter pub get
flutter run -d web-server \
  --web-hostname 127.0.0.1 \
  --web-port 7357 \
  --dart-define=APP_ENV=development \
  --dart-define=USE_MOCK_DATA=true \
  --dart-define=AI_SERVICE_BASE_URL=http://localhost:8000
```

If you prefer Chrome:

```bash
flutter run -d chrome --web-port=7357 --dart-define=USE_MOCK_DATA=true
```

## Static Web Build

From the repository root:

```bash
MODE=static scripts/start_frontend.sh
```

Or manually:

```bash
flutter build web --debug --no-wasm-dry-run --dart-define=USE_MOCK_DATA=true
python3 -m http.server 7357 --bind 127.0.0.1 --directory build/web
```

## Runtime Defines

The app reads configuration from Dart defines in
`lib/core/config/app_config.dart`.

| Define | Default | Purpose |
| --- | --- | --- |
| `APP_ENV` | `development` | `development` is local; hosted builds accept exact `staging` or `pilot`. |
| `APP_BUILD_SHA` | empty locally | Hosted builds require the exact lowercase 40-character source SHA; Settings diagnostics display its short form. |
| `APP_RELEASE_TAG` | empty locally | Hosted builds require either an exact `vX.Y.Z-pilot.N[-rc.N]` artifact tag or the Vercel SHA-bound identity `main-<40-char-SHA>` / `preview-<40-char-SHA>`; Settings displays it with the build identity. |
| `USE_MOCK_DATA` | `false` in code, `true` in scripts | Enables mock repository paths. |
| `SUPABASE_URL` | empty | Enables Supabase when paired with one compatible client key. |
| `SUPABASE_PUBLISHABLE_KEY` | empty | Current public `sb_publishable_` key for the Supabase client; required by pilot builds. |
| `SUPABASE_ANON_KEY` | empty | Legacy anon-JWT compatibility for local Supabase and bounded staging migration. |
| `STAGING_SUPABASE_PROJECT_REF` | empty | Exact non-secret staging ref; required by hosted staging and pilot builds. |
| `PILOT_SUPABASE_PROJECT_REF` | empty | Exact non-secret pilot ref; required by pilot builds and distinct from staging. |
| `PILOT_CONTACT_EMAIL` | empty | Required hosted project/incident contact rendered in the adult/privacy notice. |
| `PILOT_PARTICIPATION_REQUIRED` | `true` in generic Dart; hosted helper defaults `false` for pilot, `true` for staging | Explicit boolean override controls the confirmation prerequisite only. Match the backend policy and database switch; optional mode keeps voluntary confirmation and all other hosted guards. |
| `APP_PUBLIC_ORIGIN` | empty | Required hosted canonical HTTPS web origin; binds Turnstile popup messaging and release CSP. |
| `TURNSTILE_SITE_KEY` | empty | Required hosted public Cloudflare Turnstile widget key; the corresponding secret remains only in Supabase. |
| `AI_SERVICE_BASE_URL` | `http://localhost:8000` | FastAPI service base URL. |
| `COACH_SURFACE_ENABLED` | unset/fail-closed in release and production | Exact `true` explicitly exposes Coach; backend capability still controls sending. |
| `LEARNED_FOCUS_PLANNING_PILOT_ENABLED` | `false` | Exact `true` enables the development-only learned-timing Planner pilot; the backend must use the same flag. Production builds stay fail-closed. |

Supabase is initialized only when `SUPABASE_URL` and one compatible client key
are non-empty. A current key wins while a legacy key may remain configured
during rotation. Hosted URLs must be credential-free HTTPS roots matching the
exact environment ref; pilot requires the current key and both distinct refs.

`USE_MOCK_DATA=true` forces product data surfaces to local/demo sources even
when an authenticated Supabase session exists. Use `false` for real Setup,
Evening/Morning capture, Today, Planner, Insights, Inbox,
synced tasks/habits/focus sessions, Controlled Coach, and snapshot refresh
behavior. Mock/demo
auth boot skips remote profile access and overlays the locally applied Setup
name/completion state, so local Setup survives a browser reload.

For authenticated real accounts, Evening and Morning save through the strict
`daily-capture-write-v1` FastAPI boundary. Each branch carries a stable request
id and the last loaded branch identity, so Morning and Evening merge while a
same-branch stale write conflicts. A failed current-day read blocks Save and
keeps the draft; Morning also requires retry or explicit continuation when the
prior Evening plan is unavailable. Successful writes refresh the backend Daily
State best-effort. Morning keeps one local draft across a 50-percent Sleep page
and a 100-percent Check-in page; valid sleep details gate `Next`, `Back` retains
both pages, and only the final control calls the existing save boundary. A save
failure stays on the second page with the complete draft. Today reads the
strict read-only `today-overview-v2` projection: both-capture streak, dynamic
progress, the Setup/Preparation/Calendar/Focus plus Planner
Task/Habit/fixed-commitment agenda, Tasks, and Habits. The V1 route remains
available for older clients.
The independent latest check-in read only renders recorded values. Missing,
loading and unavailable states stay distinct. The chronological `Day plan`
runs from the morning check-in to the evening check-in. Entry points for a scheduled block or a
running session preserve the exact source identity. `Tasks` becomes
`Tasks & overdue` when needed. Both lists share an empty message only when
both sources are available and empty. The `Weekly review` link is capability
gated. `Full week` loads only while expanded. Recommendations and Decision
Feedback have no compatibility UI.
`Full week` uses the strict bearer-authenticated
`today-week-agenda-v1` FastAPI projection. Its exact seven days and wall-clock
labels come from the profile timezone on the server, and its Setup,
Preparation, Calendar, actual Focus, Planner Task, Habit-slot, and
fixed-commitment sources each retain independent `current|unavailable` truth.
Preparation includes canonical current-revision credited and remaining minutes;
only remaining work can start. Task and Habit actions remain lifecycle/date
bound, including a fresh profile-date check before Habit navigation.
Guest/mock builds a local empty week before authenticated transport and makes
zero product calls. Preparation editors read the workload summary for the
account-wide budget; there is no standalone workload card in Planner or Today.
The persisted
deterministic briefing still exists for backend consumers,
but it is no longer presented as a decision made for the user. Capture itself
does not create or change a plan. Morning Calibration
therefore describes only what that save does.

Tap a summary value group, streak, progress or section heading for independent
inline help. Keyboard activation and long press are supported. Reduced motion
disables the transitions. The two week links offer hover and long-press hints
without starting a read. `All tasks` exposes the full list and its date filters,
with Planner available for current accounts. Task and Habit titles open a
detail sheet on phones or a dialog in the wide layout. Check off, Focus,
Skip and Undo remain direct actions where available.

Daily Capture adapts that same core behavior for its five sleep explanations
with standard 44×44 controls. Calendar import, Reminder settings, Personal
learning, Weekly review, and Preparation plans use the standard form only for
optional methodology or limits. Consent, replacement/destructive consequences,
source and stale state, failures, retained drafts, and continuation actions
remain visible. All instances are independent, closed initially, keyboard
operable, and Reduced-Motion aware.

Under `daily-capture-v5`, Evening
requires one planned local sleep time and a `300..720` minute target on a
15-minute grid. Its intent and first-value explanations start closed behind
independent information controls. Morning first records editable aware
estimated sleep-start/wake instants labeled `Sleep start` and `Wake time`,
with a time picker and compact 30-minute earlier/later shortcuts for set clocks,
derives and labels the compact `Estimated sleep duration` value, and retains
the target used for that night. Its second page requires a separate `1..10`
`Sleep quality` rating plus current energy. The
duration, target-source, and quality explanations start closed independently;
their 20-pixel information icons use normal 44×44 action targets, dynamic
`Show/Hide information about <heading>` semantics, and Reduced-Motion-aware
inline disclosure. It does not ask for Day Shape, and V5 rejects a
`day_shape` field. Evening pressure-source descriptions are available from a separate
accessible info control; the control never changes the selected source.
`Possible priority tomorrow` is no longer an editable Capture input and new
saves omit it, while a value already present on a legacy branch survives an
otherwise valid edit. V2/V3 branches remain readable and may stay explicit
compatibility branches until edited; V4 remains readable and writable during
the rolling upgrade. Editing emits V5, older opposite branches remain explicit
compatibility data, and an existing V5 container is never downgraded. A
best-effort authenticated migration converts complete V4 guest branches to
strict V5 and clears local guest data only after every branch write succeeds;
incomplete older sleep data is never guessed.
Guest/mock Today and capture stay local and make no authenticated request.
Quick actions does not repeat the saved capture details. After a successful
current-day read, each saved Evening or Morning branch marks its existing
action with `Completed today`; that action remains available to edit the saved
answers. Loading or failed reads do not infer a completion state.
After durable writes, feature callers send a typed domain impact to the
app-level projection coordinator instead of importing foreign Riverpod
providers. That composition boundary owns Daily Snapshot refresh and dependent
read-cache invalidation. Today and Planner retain their explicit controlled
reload/stale states, and guest Capture performs local invalidation without a
backend refresh.
Today Task/Habit execution additionally goes through a feature-local command
controller with narrow ports supplied by app composition. The Dashboard page
owns only navigation, Undo presentation, and visible messages;
command dedupe, optimistic overlays, durable-versus-unconfirmed outcomes, and
the reload-only stale state are tested without a widget or Supabase client.
An accepted command that commits after the Today route is disposed still
finishes the captured app-level Snapshot/foreign-projection refresh. It skips
only disposed controller state and its Today-owned reload, so the date-bound
auto-disposed provider is not retained.
Its home layout composes separate typed presentation sections for
streak/progress/agenda, Tasks, Habits, a direct Weekly Review entry, and three
independent supporting accordions. Task
creation/editing remains in Planner; an unreachable duplicate Today editor and
its inert edit/cancel/postpone wiring are not retained.

Planner additionally loads the strictly read-only
`exam-week-outlook-v1` projection for authenticated real accounts. An active
exam may show a 14-day watch, seven-day Exam week, or overdue card before
ordinary attention; assignments consume capacity but do not activate it. The
card can open existing review/replan navigation but never creates a preview,
changes a plan, adds a Today item, or generates a Notification. Guest/demo makes
no outlook request.

Assignment Series failures stay visible even before the new series exists in
the feed. Definite rejection retains editable values; an unknown result offers
only the identical retry, survives the page's reload controls, and blocks new
Preparation changes until resolved. This retry state remains route-local.

The primary Planner read is `planner-overview-v2`; proposal, confirm, cancel,
and commitment responses stay `planner-v1`. Planner agenda, Preparation times,
Task deadlines, fixed-commitment editing, and weekly conflict previews use the
overview's profile timezone. Saved previews retain their revision timezone;
new wall-time selections reject DST gaps and folds without changing stored
instants. A Deadline-source conflict leaves Planner on its existing reload-only
error surface. Its separate collapsed `Habits` section reports
`N active · X unplanned` across manual and Setup-owned Habits,
while `Unscheduled Tasks` contains only persisted open non-Preparation Tasks
without positive active reservations. The read also carries strict
`task_targets` snapshots for every current open non-Preparation Task, including
scheduled Tasks, so a replacement editor never rebases stale editable values
onto a current version. Every pending create and update appears in its own
preview section; creates remain absent from persisted target projections.
Setup-owned definitions render as readable immutable title, description, and
cadence with only duration editable; the exact current definition is
resubmitted. These rows are disabled while a mutation or required reload is in
flight. Before submission, the app binds the retained draft and exact stale
replacement source to the generated proposal `request_id`. Header reload never
replays a pending exact retry; after an ambiguous result its successful fresh
read looks up only that request-bound attempt and binds it only when the new
pending plan/revision and complete target snapshot match exactly. It then
clears the exact-retry, conflict, or mutation-error state without replay. A
mismatch binds nothing and triggers no global draft-candidate search; a failed
read retains any required exact-retry or conflict lock. An
ordinary reload remains read-only.
An exact proposal retry carries its original request and an explicit
success/ambiguous/conflict/deterministic outcome back to the page. Repeated
ambiguity keeps that one request binding. A retry `409` drops only that attempt
and its identity-owned stale-source draft; another deterministic rejection
drops the attempt but keeps the exact source draft editable. Confirmation also
removes an identity-owned source draft only when it has not since been replaced,
so a newer edit survives while a same-source unsent draft still follows its
own confirmation lifecycle.
After a successful conflict reload, a pending revision with an exact current
target-/Calendar-/timezone-/Study-stale attention identity offers
`Create new preview`; long-lived persisted stale reasons never attach to the
newest pending revision.
Persisted Task and manual-Habit replacements open the editor with the complete
current target snapshot; Setup uses its current immutable definition and only
retains the target-bound duration. A stale pending create opens as a reviewed
new Task or Habit with no saved-target timestamp. Replacement uses a new
proposal request and applicable latest base revision; it does not replay
confirm or cancel the old preview. Non-stale pending previews and ambiguous
exact retries keep their existing paths. Editable Task/manual-Habit drafts are
target-bound until proposal, request-bound while its outcome is ambiguous, and
exact-preview-bound afterwards; only their own confirmation clears them. Stale
replacement edits additionally remain bound to
the exact stale plan/revision through Availability Back or an ordinary proposal
failure and are invalidated by `409`. Setup retains duration only and can recover it from
a persisted pending target after cold start while using the fresh immutable
definition. Confirming the exact source preview also clears an unsent
replacement for that source; a foreign preview cannot. A committed mutation
whose Overview refresh fails exposes no
preview/success path and disables every derived Planner action until reload.
Invalid recurring Habit, Setup, or weekly fixed-commitment
wall-time occurrences arrive as source- and date-specific attention while valid
occurrences remain visible. Guest/demo keeps the existing zero-call lock.
The Dart contract parser mirrors SQL's 500-revision ceiling, the 499 proposal
base ceiling, the bounded cancelled tombstone shape, and exact active revision
plus active Task-block/Habit-slot states.

Planner `Add new` preserves the selected Preparation kind. `Exam` opens the
single-plan editor; `Assignment` opens `assignment-series-v1` with 12 weekly
occurrences by default and a 2-through-20 bound. The series preview shares one
template but every occurrence remains an independent Preparation Plan. The
student confirms the series once, may later edit one occurrence or all future
ones, and may cancel only the future scope. Past/completed occurrences survive
future-wide changes. Exam and Assignment editors expose no prior-work control
or prior-credit summary; newly created plans submit zero while legacy values
remain transport-compatible. Once a plan exists, its root Exam or Assignment
kind is shown read-only and remains fixed through occurrence edit, replan, and
deep-link entry. Only a new generic Calendar-source proposal keeps the kind
selector. A truly new Exam starts with 120 daily preparation minutes; a truly
new one-off Assignment or Assignment Series starts with 360. Generic Calendar
kind selection updates that value only while it is untouched. Existing
revisions, retained failed drafts, and manually entered daily caps are never
silently replaced. Expanded plan methodology explains that Exams spread their
first sessions while Assignments fill the earliest suitable date first only
for a new or explicitly replanned preview. It does not characterize the saved
blocks of an older active revision, which stay unchanged until a preview is
confirmed.

## Auth Modes

Phone and desktop share an entry screen for Google, email registration,
existing-account sign-in and (where allowed) a local guest demo. Both email
modes use the same fields, keep edits and reserve the same space. A successful
registration that still needs confirmation opens the inbox instructions with
resend and sign-in actions. The account still needs a real session. Recovery,
CAPTCHA, pilot disclosures and acceptance controls retain their existing gates.

Restoring an expired real session waits for the SDK's shared token refresh
before account-deletion recovery or profile reads. A concurrent SDK startup
refresh is reused; mock restoration remains local. Auth stream errors enter
the recoverable error state. A new read clears that previous error while
pending, while ordinary successful refreshes retain their session and route.
Actual refresh, hosted recovery and missing-profile failures remain errors.

During initial restoration the branded placeholder stays visible until routing
can continue or the sign-in form is needed. Concurrent reads of the same SDK
session share the pending recovery and profile checks. A later read checks
again. No saved profile alone grants access.

Today and Planner still load on tab entry. While waiting, the tab pager can
show a read-only snapshot from this session and profile day if it was captured
less than 45 seconds ago. The snapshot is memory-only and invalidated by
related writes. Begin the selected tab's own reads in the routing frame.
Short loads avoid flashing spinners, including Coach. Slow supplementary
Insights reads need not delay the overview.

The installed Windows x64 client starts in **Account**. The native Flutter
entry point `lib/main_windows.dart` shares the phone's authenticated data
paths. Sign in once with Google or email. **Guest** opens a separate local
workspace. Previous browser profiles remain untouched. **App blocking**
opens device rules directly before or after sign-in. Pick Always, Timer or a
weekly window. Windows plans stay on this PC and apply while the app runs.
Phone lock, Android budgets, Discipline and permissions are device-specific.
Use the Start menu or desktop shortcut to receive signed Windows updates on
the next launch. See [local setup](../../docs/local-dev.md#windows-preview).

The saved theme loads alongside SDK initialization. A completed preference
read supplies the first frame directly. If it is still pending, startup
continues with the default, and an explicit theme choice takes precedence.

- Guest mode works without Supabase and stores session plus typed, revisioned
  Setup state locally. It never calls FastAPI or Supabase, and guest Setup is not
  copied automatically into an account later. Canonical guest captures are
  migrated best-effort only when real, non-demo authentication succeeds with
  `USE_MOCK_DATA=false`.
- Exact `staging` and `pilot` builds disable guest entry. With
  `PILOT_PARTICIPATION_REQUIRED=true`, they require `pilot-participation-v1` /
  `pilot-participation-notice-v1` before Setup or any synced product route.
  Acceptance comes only from the backend-owned profile version/time pair,
  never editable Auth metadata; no birth date is collected. Optional mode
  neither blocks those routes nor fabricates acceptance. The voluntary Settings
  page displays `Optional. You can use the app without this confirmation.` and
  preserves app access on a failed submission.
- Email/password auth requires Supabase configuration. Hosted sign-in,
  sign-up, reset, and confirmation resend each acquire a fresh Turnstile token;
  timeout, cancellation, popup/WebView failure, missing token, or token reuse
  fails that operation without a fallback request. Android enables only the
  WebView storage/cookie behavior Turnstile requires and still confines
  navigation and message origin to the canonical challenge page.
- Google auth requires Supabase configuration and redirect allowlist entries for
  `http://127.0.0.1:7357`, `http://localhost:7357`, and installed Android builds
  additionally require `com.mylifegraph.app://login-callback/`. Signup,
  recovery, and OAuth use that same Android callback. This repository contains
  no iOS runner, so native iOS callback support is not claimed.
- A real authenticated identity must already have the canonical profile created
  by the backend-owned Auth trigger. A missing profile fails closed with an
  explicit sign-out action; Flutter never attempts to insert or repair the
  protected profile.

First run walks through weekday, energy and optional details. Weekday and
energy keep the same sky while moving forward or back. Selecting an
energy window moves the sun or moon. Back and Done keep the same draft,
including changes in Routines, Focus setup, Semester planning and Fixed
commitments. Start with Today uses the existing save path. Editing in Settings
retains a single page with Required and Optional setup groups and the same
editors. One routine or commitment is expanded at a time. Select a summary
to edit it. Duplicating a commitment opens the copy with its weekday unset.
The weekly time stays visible while location, dates and status share one
disclosure. Semester planning opens one section at a time. The Planner shortcut
opens course selection directly. Setup choices open beside the trailing arrow.
An unfinished optional section shows `Needs review`. Start-ritual labels
wrap beside the include checkbox and direct remove, up and down controls.
Ordinary floating messages stay centered on wide screens. Sign-in and Setup
show persistent errors inline, with the original retry and recovery actions.

First-run Setup requires only Typical weekday and Best energy window, with an
optional display name, routines, fixed commitments, and Study Setup. Focus
areas, friction, coaching style, Reminder preference, and free-form context are
retired Setup inputs; Goals are absent from the current model and schema. Weekly commitments can carry
optional inclusive semester dates and can be duplicated for another weekday;
without dates they repeat until archived. Calendar import is not asked during
onboarding and remains an optional Settings integration. `/onboarding?edit=1`
loads the saved typed state with loading/error/retry behavior. Authenticated real-mode
reads use `GET /v1/intake/setup`; completion and edits use
`POST /v1/intake/complete` with a stable request id and base revision. Blank
optionals create nothing, and
named routines stay candidates until cadence is confirmed. If the newest read
is pending, editing is locked and the original payload/request id is retried.
For save failures, ordinary 4xx responses leave the draft editable, 409 also
offers a reload, and an ambiguous timeout/5xx/invalid response locks the exact
submitted payload for unchanged retry or reload. Settings exposes the durable
Setup re-entry and review path. Setup-owned habits can be edited only there;
active Setup habits remain completable/skippable/undoable through Today Habits
and are excluded from generic Habit Management.

## Phase 3 Executable Actions

Authenticated real accounts now have:

- typed task create/edit/complete/postpone/cancel/restore/undo with optional
  deadlines and `5..480` minute estimates;
- Habit V1 daily, selected-weekday, or weekly-target cadence, explicit
  completion/skip/undo, cadence-aware progress, and manual
  active/paused/archived lifecycle;
- one active focus session at a time, optionally linked to an owned open task or
  active habit, with measured finish/abandon outcomes; and
- exact response-loss reconciliation for every task update including undo,
  every manual habit edit/lifecycle update, habit outcome/undo, and focus
  finish/abandon;
- paginated Habit V1 outcome reads starting 370 calendar days before today and
  DST-safe local progress based on persisted `metadata.started_on`; and
- feature-owned command validation and a shared `executable-action-v1` constant
  for compatible Focus metadata. The unused general action-envelope parser and
  its isolated tests have been removed; current actions use their owning typed
  controllers and routes directly.

Every successful real action write refreshes the daily snapshot best-effort.
An exactly reconciled committed write does too. Habit outcome/undo captures one
target date before awaiting persistence, reconciles the exact row or absence,
and refreshes that same date. Focus refresh uses the persisted local start
`entry_date`; legacy/invalid metadata uses the UTC calendar date of `started_at`,
never the later finish/abandon clock. The database locks and revalidates habit
lifecycle/cadence and focus targets, rejects every update to terminal focus
rows, and restricts deletion of linked targets. Refresh failure does not roll
back the durable write. Normal Dashboard reads do not rank a briefing or call
an LLM. See
`../../docs/phase-3-executable-actions-contract.md`.

Scheduled Focus reloads use the newest backend context for target, recovery,
and remaining duration. Completed or sub-five-minute sources stay visible with
an inline explanation, no invalid duration selector, no `starts now` claim, and
a disabled Start action. Eligible past and future sources still start at the
actual backend time while retaining their original planned interval.

## Main Routes

Coach notices remain unread in partial root-tab previews and beneath pushed
Settings; settled visibility/Back rechecks the actual response-end marker.
Failed Insights/Planner refreshes retain existing content with visible retry;
Planner derived writes remain unavailable until its overview read succeeds.
Blocking detail Edit resolves the current plan ID before retaining its revision,
so foreground refresh cannot resurrect removed plans or overwrite newer fields.

Deliberate horizontal touch swipes switch the root Today, Insights, Planner and
capability-visible Coach pages without wrapping. Quick actions remains the Plus
action, not an intermediate swipe page. Nested horizontal scrollers keep their
gestures. Short/diagonal drags, vertical scrolling, mouse selection, active
text editing and auxiliary/form routes do not switch main pages.
Declarative root tabs share a lazily built pager: touch movement reveals the
actual neighbouring page before release. Release at 22% of the viewport (bounded
to 48–120 logical pixels), or a deliberate 650 px/s flick after 32 pixels,
settles one tab; shorter/cancelled gestures return. Slow deliberate drags work.
The route changes only after settling. Authentication redirects, imperative
push/back pages and nested scroll ownership remain unchanged. Reduced motion
uses the shell's discrete swipe shortcut, without interactive sliding.
Root-page transitions follow the same order in both directions, for navigation
buttons and swipes: later tabs enter from the right, earlier tabs from the left.
A direct button jump across multiple tabs slides the outgoing page next to
the requested destination. Intermediate tabs stay unmounted. A second tap
can supersede a pending slide without committing its temporary position.
Button slides use the theme's 180 ms state transition. The pager updates
visibility independently of page content and does not replay a settled drag.
Auxiliary routes retain normal push/back behavior; reduced motion removes slides.
While sliding and settling, pages retain the shared theme backdrop; the pager
does not insert a solid background between Liquid Glass pages. PageView separates
and clips neighbouring content. Back controls use their own route's history, so opening Settings does
not reflow the underlying main-page header.

With the development Coach surface enabled, the five shell destinations are
Today, Insights, Quick actions, Planner, and Coach. Those pages plus Settings
share a top action group with optional page action, unread Coach result, Inbox,
and Settings in that order. Settings omits its own navigation action while keeping
the unread result and Back; it is pushed so Back returns to the originating
page. Inbox is opened from the header, not a Settings card. Its compact counters
cover only the loaded list; read/unread, dismiss and Open share an icon row with
tooltips beside the title (stacked for large text). Tapping a card opens its
allowlisted target without marking it read; lifecycle actions remain separate.
A disabled Coach gate omits the fifth
destination rather than restoring Settings; auxiliary routes such as
`/alerts` leave the shell destinations unselected.
Today, Insights, Quick actions, Planner, and Coach align compact icon actions at the same
top-right inset; large text moves the menu circle above the title. Other page headers
retain their existing layout. Pushed native Settings integrations also show Back,
returning to the actual caller; direct root pages do not acquire a fake history.
The Speech settings sheet has an explicit Back control and an inline model list.
Quick actions orders Morning, Evening, Focus, then Habit completion. Insights
remembers Overview/Advanced and its subtab; Planner remembers Days/List across
route recreation in the app session. Only display choices are retained, not
account data. Desktop Planner places summaries alongside the calendar; mobile
and tablet retain their existing stacked section order.

- `/auth`
- `/auth/recovery` (Supabase password-recovery event only)
- `/pilot/privacy` (public and Settings-reachable hosted privacy notice)
- `/pilot/participation` (authenticated hosted confirmation; a pre-product gate
  only when `PILOT_PARTICIPATION_REQUIRED=true`, otherwise voluntary from Settings)
- `/onboarding` (`?edit=1` re-enters the durable Setup flow)
- `/dashboard`
- `/insights`
- `/quick-action`
- `/quick-mood-check-in` (typed Evening Shutdown)
- `/morning-calibration` (short typed Morning Calibration)
- `/habit-completion` (Today Habits for authenticated real accounts)
- `/planner` (central authenticated Task/Habit/Preparation/commitment planning;
  guest/demo remains a zero-call locked surface)
- `/habits` (compatible manual Habit V1 route with Planner selected)
- `/preparation-plans` (compatible Preparation route with Planner selected;
  `?kind=exam` opens a kind-locked single Exam flow and `?kind=assignment`
  opens a kind-locked finite weekly Assignment Series flow; the page's general
  `Plan preparation` action always offers both kinds and dispatches to those
  same flows, even after a route-level kind was consumed;
  `?balance_id=<uuid>` opens one owner-scoped Exam-balance review independently
  of the bounded history feed)
- `/planner/replan?plan_id=<uuid>` (focused saved-value review, staged preview,
  and explicit confirmation for exactly one Preparation plan)
- `/weekly-review` (authenticated, completed-week review)
- `/alerts` (header-accessible stored Inbox with authenticated
  read/unread/dismiss lifecycle; notification generation/delivery contracts are
  unchanged; empty status is exposed as a live semantic container after reload)
- `/notifications` (compatibility redirect to `/alerts`)
- `/daily-check-in` (redirects to Evening Shutdown)
- `/deep-work` (real focus lifecycle for authenticated real accounts; local
  guest/demo redirects to Quick Action)
- `/coach` (typed free read-only Coach; hidden/redirected in production and
  release unless explicitly enabled; guest/mock makes zero Coach HTTP calls)
- `/more` (compatibility alias to `/coach`)
- `/settings`
- `/settings/notifications` (foreground in-app consent, categories, quiet hours,
  and daily cap)
- `/settings/integrations/calendar` (optional authenticated `.ics` import)

Preparation owns the complete `exam-plan-health-v1` display: all active Exams,
all four icon/text status pills, remaining/session/reserved/uncovered/capacity/
reserve values, and recommended/latest-safe starts. The Exam editor's
`Check Exam Plan Health` action posts the exact current values without saving;
new editors and saved unconfirmed drafts omit persistence identity, while only
an active-plan editor sends its plan and base revision for backend
ownership/current-revision validation. Any editor change invalidates an
in-flight result by generation. Preparation renders this projection
independently of the legacy plan feed's loading/error state and uses the
owner-scoped detail read when a Health action or Planner/Today deep link targets
a plan outside that feed. Planner and Today reuse the guarded provider only for
non-green attention. Today additionally requires an account-origin projection
before watching it. Guest/mock returns before an authenticated repository call,
and transport errors are rendered separately from `Availability unknown`.
Refresh loading/error remains visible even when Riverpod retains older green
or empty Health data. Planner uses the shared wrapping status pill and does not
show its combined calm state while Health is refreshing. Confirming or
cancelling an Assignment Series, including an exact retry, invalidates Health
and the other Deadline-owned projections only after proven success.

Preparation also owns the separate strict `multi-exam-plan-v1` Flutter layer:
domain union, repository/data source, controller/provider, and review widgets.
`Balance exam plans` appears only on the normal Preparation page and requires an
explicit active Exam selection; Health supplies the visible recommended/latest
safe context, but the server revalidates the target and expected plan revision.
The copy states that previewing moves nothing and sends no notification or
calendar update. A no-change result stays explanatory, one changed plan adopts
the already persisted Deadline V1 revision exactly once, and two or more
changed plans open a batch review with only `Confirm all` or `Discard`.

Batch detail is the authority for child links. Until it loads successfully, a
possible child card fails closed against normal single-plan confirmation; a
known child offers `Review exam balance`. Mutation state and its immutable
request body survive navigation, same-principal Auth/profile/token refresh,
transient Auth loading/error states, and provider rebuilds, and drive one exact
retry after an ambiguous 5xx or transport failure. While that retry is pending,
feed/detail loads and navigation to
another batch are blocked. A `409` stale response keeps the readable review:
confirmation remains disabled until a fresh authoritative list-plus-detail read
succeeds, while `Discard` remains available for the stale proposed batch. A
targeted detail read remains independent of bounded or failed history, remains
visible when the legacy feed returns its item-limit error, and a late list or
list-detail response cannot evict or retarget it. List-detail failures and
targeted-detail failures remain separately source-bound: a list completion
cannot clear another balance's targeted error, and only the exact failed target
offers `Retry preview`. Deadline, Assignment Series, and Exam-balance
commands share one mutation gate. Preview reconciliation refreshes only local
Deadline/batch state; confirmed/cancelled lifecycle writes emit the broader
projection impact. A durable result whose refresh fails is reported as saved
with stale projections, never as an unknown write outcome. Display and editor
conversion use only a valid current profile IANA timezone; missing/invalid
timezone data disables `Confirm all` while preserving `Discard`, and DST gaps
and folds fail closed instead of falling back to revision or device time.
Status/action
semantics, compact trailing `Confirm all`/`Discard` controls, and complete labels
remain usable at 320 px and 200% text. Guest/mock returns before constructing
authenticated transport and performs zero balance calls.

Student-facing category treatment is shared between Today and Planner: Task
and Setup use brand, Habit and Preparation use information, Calendar uses
attention, Focus uses violet, and fixed commitments use neutral accents. Preparation
plans are grouped as `Open plans` and compact `History`; only the selected or
newly previewed accordion is expanded. In-page navigation pushes route history,
while shell destinations replace it. The shared top back control pops real
history and uses route-specific fallbacks for direct deep links.

Planner Days uses a content-height outlined appointment frame with page scrolling
and an explicit empty state. Date navigation stays outside. List remains continuous.
Planner supports Days/List at every width, retains the selected day across
mode switches and places the agenda first at every width. Desktop keeps its
main/right-summary columns in Planning. The calendar Plus and Planning Add
open the existing five actions; calendar preferences
and all warnings/previews remain reachable. Weekday chips include the date and scroll
when space is limited. The list shares the agenda's time and category cues. The mobile Add new sheet scrolls at constrained
heights or enlarged text, keeping all five actions reachable without shrinking them.
The Fixed commitment dialog also scrolls its title at constrained heights and
fits its recurrence/weekday dropdowns to the available width without changing
validation or review behavior.

Planner's rolling `Next seven days` and Today's calendar-week `Full week` use
the same feature-neutral day-card and appointment-row primitive but never share
read authority. Full week is lazy and renders all seven
`today-week-agenda-v1` categories with per-source partial failure. Preparation
and Task rows open the current scheduled-start context; active Focus resumes,
terminal Focus opens reflection, completed Preparation opens its plan, and only
the exact current profile-date Habit is actionable. Setup, Calendar, fixed
commitments, and non-current Habit dates are static facts. The client displays
wire-local dates/times without `.toLocal()` conversion.

Full week and Weekly review share Today's 1080-pixel maximum width. The
week pager opens on today and offers weekday selection and one-day navigation
within the seven-day range. The reusable agenda can show seven columns when
all cards have at least 208 logical pixels each. Dense agendas grow vertically.
At 1200px and above with text scale below 150%, Today places a progress ring,
the exact count and streak above Day plan. A separate readings panel sits
above Tasks and Habits. Smaller layouts group readings below the count and
place activities after the day plan. On an empty, current synced day,
`Add event` opens Planner's fixed commitment dialog without saving.

Deadline confirm/complete/cancel success, including exact retry, emits one
controller-owned projection impact; proposal previews emit none, and only a
returned managed Task adds the profile date for Daily Snapshot refresh. Focus
lifecycle changes invalidate Full week; reflection-only changes do not because
the replacement agenda carries no rating projection. A refresh failure stays
best effort and does not rewrite the mutation outcome.

The global offline banner reports only that no network transport is available;
it does not prove Supabase or FastAPI reachability. Synced writes are not queued.
Guest/demo local persistence continues on the current device while offline.

The synced-account JSON export is bounded and is not a backup, restore format,
or transaction-wide snapshot. Its strict `account-export-v6` client allowlist
matches the complete 41-table backend contract after Recommendation and
Decision Feedback retirement, including scheduled Focus and finite Assignment
Series provenance. Web downloads
and desktop saves use a chosen destination. Android uses the platform share
sheet; the app removes its own
dedicated temporary source best-effort, while the plugin or operating system
may retain a protected cache copy until its cleanup. The source has an iOS
branch, but this repository has no iOS runner or installed-iOS acceptance claim.
Permanent deletion requires typed confirmation and session-bound Supabase
sign-in evidence no more than 15 minutes old. A stale or refresh-only session
stays signed in and receives an explicit sign-out/sign-in instruction.
The request/response use `account-deletion-v2`; a stable device-local UUIDv4
survives retry/restart, and `account-deletion-status-v2` restores a pending
surface even before profile loading. Once journal append begins the client
cancels active Coach work, clears device BYOK material, blocks normal product
navigation, and waits for durable `deletion_pending` or `completed` truth.
Only completion/durable acceptance permits final auth teardown; transport or
contract ambiguity never becomes a success claim.
The pending recovery message says the deletion request is durably recorded and
the server keeps retrying until removal. It does not claim off-site storage or
restore support, so the same UI remains accurate for both supported journal
backends without exposing infrastructure configuration.

Insights shows the Skill profile only in explicitly local/demo mode and labels
it as example data. Real accounts neither load nor render `skillset_profiles`
because no trusted producer currently exists.
The Skillset provider uses the shared local-demo capability and the local
example source directly; it has no remote loader or repository/service wrapper.
The demo observation and example-profile headings use distinct descriptive
icons; observation content still follows the current correlation report.
Advanced trend signals use an expandable checkbox list with the same ordering
and selection rules. The mobile matrix uses narrower cells and labels at normal
text sizes, retaining fixed row labels and the large-text layout.
The `Overview`/`Advanced` selector opens on Overview. Personal Study Pattern and
Sleep Recommendation (or demo summaries) stay there; Advanced opens correlation
tools directly. Switching tabs preserves filters and expanded details without
changing provider calls or calculations. Sparse data has the same selector.
Advanced now uses the same ordered tabs on every width: Compare, Top patterns,
Trend overlay, Skillset, Past, Matrix, Discovered. Skillset offers a compact dimensions
multi-select and a radar of recorded ratings and explicit activity summaries, with raw values,
sources and observation counts under collapsed Details. Short names accompany
the numbered radar axes; the selected window stays visible. Unmeasured dimensions are
labelled No data and omitted from the polygon; fewer than three measured axes
show empty guidance. This does not load persisted Skillset profiles. Filters
and the compact Radar/Bar view choice survive app restarts on this device,
separately per account and guest. They are not cloud-synced and affect only the
Insights display, not the inputs available in check-ins. Bars share the radar's
data/window/scale, can show one measured dimension, and label missing values
`No data`. The original radar still requires three measured dimensions.
The shared 7/14/30/90-day choice is available in Compare, Top patterns, Trend
overlay, Skillset and Matrix, including sparse data. Discovered is independent
of that window and omits the control. Changing tabs preserves the selection.
Trend overlay draws a single observation as a point. A line requires at
least two observations for the same signal. The paired-day requirements
for Compare and Top patterns are unchanged.
Sport/Social contact questions appear directly at the end of Evening's
context step, without a disclosure or extra section heading;
`Study motivation (optional)` appears directly in Morning Check-in. All are
nullable 0–2 choices, enabled only when the backend advertises support (or local
demo). Energy replaces Recovery. Learning and Discipline are labelled window
summaries with a formula disclosure; see the Personal Learning owner.

Today schedule actions use side-by-side Open plan/Start focus icons. Three
non-completed entries show initially, with Show all/Show less for longer lists;
Completed is separately collapsed without hiding its existing actions.
The replan review keeps all saved values and warnings in shorter copy and value
groups. Advanced tabs offer overflow-only edge chevrons alongside touch scrolling.
The end chevron releases its width once that makes the final tab fully visible.
Planner's
Exam Outlook expands from its risk/summary into the existing details and
icon-labelled Review/Replan actions. Coach puts its daily quota beside the
title and the full-width input above its model/microphone/Send toolbar.
The composer is one shared surface: its unframed input grows upward from one
to five lines, then scrolls internally without moving the toolbar out of reach.
Its model control opens a bottom sheet with Standard/OpenAI/Gemini immediately
selectable and independent per-option Info popovers. Personal-key options retain
key testing, replacement and deletion; Settings keeps its existing dropdown.
These layout changes retain existing callbacks, eligibility and data sources.
Real-account Insights loads `personal-patterns-v1` and
`sleep-recommendation-v1` independently. The Sleep Recommendation card is
directly below Personal Study Pattern and owns loading, disabled, collecting,
unstable, ready, and route-error states without replacing the existing card.
Sleep start, Wake time, and Duration use compact label/value rows on mobile,
with stacked text at narrow widths or large text sizes and columns on desktop.
Mobile values align to a common left edge and wrap long durations without
truncating minutes. Planner retains Days/List and the selected day when its
calendar scrolls offscreen; calendar-import actions use downward-arrow icons.
The status, below-target warning, and expandable evidence
remain available. Today due-task rows likewise use compact Habit-style spacing
and a leading completion circle; Focus/restore and command guards are unchanged.
Both the due-task heading and expanded all-tasks heading use a compact
`Open Planner` icon, inline when space allows. The expanded list uses the same
compact completion-circle rows while preserving managed-plan navigation.
Planner's `Next seven days` also links to the existing `.ics` import screen;
Settings retains its entry and no Google sync is enabled. Coach submits on Enter
or the mobile keyboard Send action; Shift+Enter preserves multiline editing.
The calendar-import page prioritizes file selection above calendar metadata,
keeps read-only/no-sync and replacement notices visible, and collapses detailed
import counts/window information without changing consent or retry semantics.
Individual imported events expand from compact title/date rows. Their optional
`Plan study time` action opens the existing exam/assignment preparation flow;
unavailable actions explain the unchanged future-event/connection requirement.
Source actions sit in the imported-events header menu and retain confirmation
and exact-retry behavior. A never-imported source offers `Remove source`: one
confirmation runs the existing disconnect and delete commands in order, stops
on an uncertain result, and permits fresh source setup after confirmed deletion.
Sources with an import retain the separate disconnect/delete workflow.
New Calendar preparation uses two compact input screens
before the existing preview: event/type and study time. Event editing/linking and
optional plan settings are expandable; required missing details and source warnings
remain visible. Other editors, defaults, validation, and confirmation are unchanged.
Preparation also offers 20/30-hour estimate shortcuts and custom 25–180-minute
Focus blocks, including weekly Assignment editors. Choices wrap on mobile and
retain exact custom values. Planner descriptions grow from one to three lines;
all fields, limits and preview/confirmation actions remain available.
Preparation block rows separate date/time and share a visible timezone heading.
Focus/recovery, tracked credit, status and start controls remain unchanged.
Plan actions use one mobile-friendly row: `Edit plan`, `Complete`, `Cancel`,
with icons and full-action tooltips; preview confirmation stays separate.
Detailed Focus-credit explanations share the existing planning-info disclosure.
Short start/preview/conflict notices remain visible beside unchanged plan values
and actions; no scheduling, credit or confirmation behavior changes.
The Calendar-linked preparation page itself prioritizes the selected event and
its plans. `All plans` retains other plans and series; selected details/errors
reveal that group. The compact `Enough study time?` and `Redistribute study time`
tools are directly visible, with short empty guidance and always-visible controls
(disabled when unavailable). Their cards use the same available width. The
non-Calendar page is unchanged.
`Plan preparation` is directly available beside `All plans`, including when no
saved plans exist. Calendar-event retry/reload uses a header refresh icon with a
tooltip; read-only retry callbacks and other editor actions are unchanged.
Dictation Stop keeps recognized text in the draft; Send requests immediate
submission after successful transcription, using existing availability guards.
Ready renders Sleep start, Wake time, and Duration plus a below-confirmed-target
warning only when the parsed raw median is below the parsed confirmed target.
The V1 parser rejects inconsistent status/reason, 90-day window, sample,
evidence, or warning relationships and accepts a zero lower duration boundary
created by outward rounding. Wake time omits the standalone day-offset caption;
clock-window values and parsing are unchanged. It has no apply action. Guest/local demo
returns before
resolving the sleep API data source, so it makes zero endpoint calls and receives
no synthetic sleep history.
Correlation exploration offers only bounded 7/14/30/90-day windows and pages
every contributing Supabase source with a hard explicit row ceiling; it neither
labels a silently truncated result as all-time nor allocates unbounded history.

Phase 10 is a typed authenticated free-question FastAPI Coach. Flutter never
requires a detour through Settings to choose a provider: non-demo Coach offers
`Choose Coach` inline, reusing the Settings controls and refreshing availability
after provider/key changes. Explanations start collapsed; state, cost/data-sharing,
and errors remain visible. Flutter never
handles a Codex OAuth login, snapshot, SQL, Python container, or operator
credential. It loads capability and mixed legacy/current history without
generating. The first capability read waits for profile credential initialization,
which restores the provider name saved on this device for this profile, or
preselects `Standard (provided)` (Project Coach) if none exists. Only the choice
persists across sign-out/reload; web API keys still require re-entry after reload.
The selector still offers
personal OpenAI/Gemini keys; later reads preserve the active choice. Project Coach never reads or stores
a key, and an error never changes the selection. Coach presents an oldest-first
chat with separate user/Coach messages, preserving uncertainty and details.
The bottom composer stays visible while the conversation scrolls and uses a
`Send` icon, with exact retry and Cancel retaining their existing semantics.
Opening or refreshing history scrolls to the newest message. Scrolling up reveals
a compact circular `Latest message` down-arrow above the composer.
While sending, a Coach reply placeholder in the timeline shows the spinner and
safe activity text directly after the pending user message.
`Delete conversation` retains its confirmation. This is presentation only:
request payloads, persistence, and provider context are unchanged. It has no
Today/Patterns/Focus/Review, horizon, Focus-session, prompt-starter,
memory-selection, or structured suggestion controls.

A deliberate hosted send streams strict `coach-request-v4` through SSE. The controller
accepts only `started`, safe `activity`, `completed`, or `failed`; cancellation
closes the stream. Timeout/busy-aware retry preserves the exact request id,
message, and provider, while editing rotates identity. `provider_busy` shows a
bounded countdown from `Retry-After` and never retries automatically. Double
submit is disabled. The
profile-bound controller is app-scoped: draft, request identity, and a running
stream survive main-page navigation, while logout, profile switch, Coach-gate
loss, and app teardown clear/cancel them.

Completed turns and non-Cancel failures create only an in-memory unread result.
The shared header opens its English success/failure message without navigating
or marking it read. Success is acknowledged only when the end of the newest
reply and uncertainty is visible in the Coach viewport; failures are
acknowledged at the error/retry end marker or when a subsequent retry starts.

Each current `coach-response-v4` shows answer text and uncertainty. Current and
historical answers use a compact Low/Medium/High uncertainty status pill with
semantic color and an icon; the original reason stays visible. High means less
certain, not more certain. The label remains understandable without color and
never promises correctness. Read acknowledgement remains after the reason. Flutter
validates
the safety field and its consistency with provenance without rendering the raw
classification. An expandable `Data and analysis details` section renders
backend-owned `Snapshot source coverage`, conservative source periods/counts,
actual inspect/SQL/Python step summaries, limitations, and provider/model/tier
provenance. It does not present coverage as exact query-result or answer-support
rows, and it never renders plots, scripts, hidden reasoning, or an executable
action. Persisted V1-V3 turns remain readable. Guest/mock
remains zero-call. See `../../docs/phase-10-controlled-coach-plan.md`.

## Verify

```bash
flutter analyze
flutter test
flutter build web --debug --no-wasm-dry-run
```

From the repository root, prefer the shared verification bundle:

```bash
FLUTTER_BIN=/path/to/flutter scripts/verify.sh
```

The widget test suite covers the auth gate; required-only guest Setup; typed
prefill, edit, retry, and review behavior; exact same-day Evening/Morning
merge, persistence, retry, and readback; source-aware Dashboard and Full Week
states; route capability gates; durable Settings Setup entry; and strict
notification action routing. Focused domain tests cover task validation/undo,
all Habit V1 cadence/outcome calculations, and
focus lifecycle invariants. Coach tests cover strict V4/V3/V2 capability/history/
SSE parsing, authenticated requests, guest/mock zero HTTP, retry/cancellation,
capability/error/rate-limit states, mixed legacy history, visible evidence/
trace/Fast detail, absence of fixed-mode/memory/suggestion/plot UI, and history
deletion. Lifecycle tests cover route-persistent draft/request identity and
streaming, profile/app teardown, unread success/failure notices, exact
viewport acknowledgement, Settings Push/Back, and 320 px/200-percent header
layout. Browser E2E additionally covers authenticated
Setup revisions,
identity/ownership-safe reconciliation, exact Phase 1 capture metadata and
deduplicated linked signals, authenticated target-date refreshes, exact Phase 2
Daily State response/persistence, and same-period recomputation. The Phase 3
task/habit/focus journeys now include exact rows, committed-response-loss cases
for habit/task create, habit outcome/undo, task completion/undo, and focus
start/finish, plus negative lifecycle/range/cadence and terminal-focus
`updated_at` assertions in `e2e/web/smoke.mjs`. They must not be claimed as
passed in a later checkout until that checkout's full run succeeds. Exact
current results and the separate per-machine live-provider boundary live in
[Current Verified Baseline](../../docs/verification.md#current-verified-baseline).
Another Linux user's independent clone/login acceptance remains open.

Browser E2E lives at the repository root:

```bash
npm install
npx playwright install chromium
FLUTTER_BIN=/path/to/flutter bash scripts/e2e_web.sh
```

For local Supabase reset E2E, service-role handling, artifacts, and known
headless browser warnings, use `docs/verification.md` as the source of truth.

Android builds require Android Studio or Android SDK command-line tools. Debug
builds use debug signing. The Gradle 8.14 launchers and wrapper JAR are tracked
for fresh-clone CI; the Android release source gate checks Gradle's published
wrapper-JAR SHA-256 and the pinned official distribution SHA-256 before the
wrapper runs. The guard rejects duplicate, commented-only, unexpected, or
mismatched active wrapper properties; Git preserves the Unix launcher as LF,
the Windows launcher as CRLF, and the JAR as binary. Local SDK paths remain
ignored. A distributable release intentionally fails until an
ignored `android/key.properties` supplies `storePassword`, `keyPassword`,
`keyAlias`, and `storeFile` for a private release keystore; release never falls
back to the debug key. CI may instead supply the complete `ANDROID_KEY*`
environment set. `.github/workflows/pilot-release-apk.yml` accepts only an
annotated pilot RC tag contained in `main`, derives deterministic Android
version values, checks the expected signing-certificate fingerprint, emits APK
checksums/metadata, and uploads a held candidate without deploying it. Exact
setup and recovery boundaries live in `android/RELEASE_SIGNING.md`; repository
source is not positive signing or installed-device evidence.

## Visual presentation

Every theme uses the same compact mobile dock and raised centre button.
Narrow screens keep labels aligned to icons and support enlarged text.
A tap opens Quick actions. An upward touch swipe on the Planner dock opens
Add new. Desktop keeps Quick actions and Settings in the sidebar.
Today groups recent check-in values, agenda items and progress. Insights
pairs compatible observations while retaining details and Watch Patterns.
Settings adapts its groups to the available width. The Coach composer keeps
the provider, remaining allowance, language controls and dictation where
available. Conversation deletion still requires confirmation. Coach keeps
uncertainty and Details together in all themes. Planner remembers Days/List
on the device per profile. Its initial view is Days. Optional watch observations
are shown separately only when supplied in the personal pattern response.

Inbox places the saved date before its original message, marking older items
`Earlier` without changing lifecycle or implying expiry. Planner groups matching
Exam capacity/unplaced-work notices while retaining Details and both review
destinations; stale/source warnings stay visible. Skillset names missing selected
dimensions and Compare offers a longer existing window when samples are sparse.

Student-facing presentation follows
[`docs/frontend-visual-system-v2.md`](../../docs/frontend-visual-system-v2.md).
This changes typography, icons, surfaces, motion, and platform branding only;
the mobile product flows and data authority described here remain unchanged.

Settings groups existing rows into shared surfaces with inset dividers and semantic
group labels. Profile opens separately on phones and beside the menu on desktop.
All conditional platform/account entries remain. Setup editing shares the first-run
landscape and keeps Required setup and Optional setup together. Exam Study
settings groups the same controls into Study rhythm, Limits and Availability.
Insights Overview keeps full evidence under Method & coverage; Compare uses
Relationship and puts its complete summary under Details without changing data.
Overview metric rows retain their complete text beside decorative theme-aware
icons for Energy, Mood, Sleep duration/quality, Stress and Focus activity.
Student-facing auth uses
`Sign in` and `Create account`; routine failures are provider-neutral,
outcome-first, and never render raw transport or contract exceptions. Shared
status pills and surfaces own semantic state, while category accents remain
non-semantic.

## Blocking and check-in refinements

Header actions stay open in a four-icon horizontal viewport; extra actions scroll,
with unchanged palettes and 44px targets. Blocking uses the shared root tab pager and
four-tab selected indicator. After an Unblock choice, required NFC scanning opens directly;
native wait/condition checks remain authoritative. Daily budgets show seconds, and Android
can show a silent foreground-app budget countdown independently of Cloud push.

Before profile-local noon, initial manual Evening entry selects missing yesterday and
labels it Yesterday. Explicit date selection and voice draft dates are retained. Real
Today streaks use the backend's automatic 48-hour receipt grace, not client timestamps.
