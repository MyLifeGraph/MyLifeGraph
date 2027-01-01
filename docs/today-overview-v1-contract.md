# Today Overview V1 Contract

Root Today participates in the shared deliberate horizontal touch navigation
between Today, Insights, Planner and visible Coach. The shortcut uses the same
routes as the navigation buttons; it does not mutate data or apply to subpages.
Root-page motion follows destination order, including reverse navigation by
either button or swipe. Auxiliary push/back routes keep platform transitions.
Root touch navigation follows the finger through a lazy adjacent-page preview;
short/cancelled/diagonal gestures return without changing the route. A settled
page uses the same authenticated route and providers, not a duplicate data model.

On tab re-entry an in-memory preview from the same session and profile day
may cover the pending read if less than 45 seconds old. It cannot authorize
actions or replace a failed read. The page still requests fresh data.
Latest check-in and exam health subscribe in their own sections so independent
responses leave the task and habit lists intact.

`All tasks` starts closed. Its `Dated` and `Undated` filters both start
selected and use the Task deadline field. They also filter the completed
and cancelled groups. Changing a filter leaves the selected Today list,
reservations, available actions and durable Task states intact.
External Planner invalidations also refresh a retained Today command snapshot;
changes arriving during a Today write/reload are coalesced after that operation.
A failed reload remains an honest stale/error state, never demo data.

Status: implemented through the additive Today Overview V2 Planner projection,
the simplified supporting dashboard, and Daily Capture V5/V4 compatibility as
of 2026-08-05. The V1 endpoint remains available and unchanged.

Today Overview V1 replaces the briefing-first presentation on the `Today`
surface. Persisted `daily-briefing-v2` rows remain a backend-owned deterministic
input, but no generic Recommendation feed, Decision Feedback history, or
Briefing-derived notification source remains. The primary Today UI does not
present that ranking as a decision made for the user.

## Endpoint And Authority

Flutter projects every timed timeline source and Task deadline into the returned
profile timezone before rendering. All-day calendar dates remain date-only.
No device-time reprojection is applied to these product clocks; underlying UTC
instants, durations and source identities remain unchanged.

Authenticated real accounts read:

`GET /v1/today/overview`

The response contract is `today-overview-v1`. The bearer principal is the only
source of owner identity. The route accepts no user id, date, query, or body and
performs no write, recommendation refresh, briefing generation, LLM call, or
notification generation. An invalid or unavailable profile timezone makes the
whole request unavailable; all other source families are isolated as described
below.

FastAPI captures one timezone-aware UTC instant, loads the profile's IANA
timezone, and derives one profile-local date. `generated_at`, `timezone`, and
`local_date` must agree. Flutter uses that returned date for the Today header
and outcome commands instead of independently choosing a device date.
Standalone authenticated Habit actions resolve their target through the same
profile-timezone source, capture it before the write, and reuse it for the
snapshot refresh. Guest actions remain explicitly device-local. An invalid
authenticated profile timezone is an error, not permission to fall back to the
device date.

## Source Projection And Partial Failure

The response reads only owner-scoped persisted facts:

| Projection | Canonical source |
| --- | --- |
| check-ins and streak | `daily_logs` strict Daily Capture V2/V3/V4 metadata |
| tasks | `tasks` |
| habits and outcomes | `habits`, `habit_logs` |
| recurring commitments | `schedule_items` |
| confirmed preparation | active `deadline_plans` and their active confirmed revision/blocks |
| imported events | the one connected, non-deleted current `calendar_imports` projection in `calendar_events` |
| actual focus | `focus_sessions` |

Each family has a `current` or `unavailable` source state. One failed family
does not erase usable independent sections. The UI shows an explicit error in
the affected section, and the timeline lists any source errors beside the
remaining entries. Empty current data and unavailable data are distinct.

## Check-In Streak

The summary pairs the completion count with a flame and the streak in days
(`1 day`, `6 days`). Long runs keep their full day count. The streak wraps
below progress when the two controls need more room. Its accessible name
includes `Check-in streak` and the count. The control opens the completion
rules, including the 48-hour catch-up window. An unavailable source shows
`Unavailable` and its explanation. The two check-in actions stay available
in `Day plan`.

A completed streak day requires both one valid Morning and one valid Evening
Daily Capture V2/V3/V4 branch for the same `entry_date`. Both may be entered at
any time and in either order, including both during the evening. Saving only one
capture never completes that date.

The validator reuses the strict Daily State capture parser, including contract
and branch identity, enums, numeric bounds, timestamps, V4 sleep-interval
integrity, and projected numeric-column agreement. Legacy numeric rows,
malformed structured metadata, and proxy columns do not count. Canonical
Morning/Evening persistence merges both kinds into the one current daily entry
instead of treating separate legacy rows as completion. The additive Morning
`sleep_quality` rating is validated when present. V2 Morning captures saved
before that field existed remain valid for streak compatibility; every new or
edited Morning capture requires it in Flutter.

Rows are read newest-first in bounded pages, without a cosmetic lookback cap.
Each branch also requires an immutable server receipt in
`daily_capture_request_identities` by profile-local day end plus 48 elapsed hours.
Use IANA timezone rules (including skipped/repeated midnight), never fixed offsets.
Later edits retain timely receipt credit; late new entries remain valid product
data but cannot repair a streak. Receipt reads are service-only and fail closed.
Recent incomplete dates preserve the existing run until their deadlines even
when newer dates are complete. Across still-pending gaps, display the longest
contiguous completed segment, not a sum of disconnected segments. Missing dates
add no days. Timely backfill joins the segments normally; the first expired
incomplete date ends the search, so only runs on its newer side remain eligible.
For example, a five-day run, one pending day and one new completed day displays
five until backfill makes seven, or expiry leaves one. Completion counts only
dates with both timely branches; Today's Progress and save-state flags remain
independent of this grace.

Optional default-off Streak Push reminders reuse this exact deadline via the
shared `checkin_streak.streak_deadline` helper; Today retains its existing alias
and calculation. Ten/five-hour reminders are additional delivery, not completion
or streak authority. They require a missing date preceded by a valid timely
completed date, and disappear from eligibility once both captures are saved.
See [Notification Delivery](notification-delivery-v1-contract.md) for consent,
quiet hours, dedupe, strict evidence checks and local-versus-live limitations.

## Today's Progress

The summary measures completed actions. Its numerator and denominator
are independent of any wellness or readiness assessment.

`total = 2 check-ins + Today tasks + Today habits + today's active confirmed preparation blocks`

Completed means:

- a persisted Morning or Evening capture, counted separately;
- a selected Today task whose status is `done`;
- a selected Today habit with explicit `completed` outcome;
- a confirmed preparation block whose derived state is `completed`.

A skipped habit, partial or missed preparation block, recurring Setup
commitment, imported event, actual Focus session, future task, and
planner-managed task do not count as completed progress. Calendar and Focus are
context, not obligations. If check-ins, tasks, habits, or preparation cannot be
loaded, `progress` is `null` and the exact unavailable counted-source list is
returned. The client revalidates the arithmetic before rendering it.

Always show the exact dynamic `x/y completed` count when available.
The single-column summary pairs it with a segment per item. A continuous
bar shows the same fraction when individual segments would be too small.
Wide layouts show a ring beside the count. A zero denominator has zero fill.
If the projection cannot verify the total, `Progress unavailable` and its
explanation replace the count and graphic. Never display a partial total.

## Today At A Glance Timeline

`Day plan` is one vertical timeline. `Morning check-in` and `Evening check-in`
are the first and last rows, even when the schedule is empty or unavailable.
Their sun and moon icons and dots remain visible at rest. Hover or keyboard
focus reveals just the current row's actions. Touch once to reveal, then
tap the main action or row to open it. Moving to a different row or
tapping outside dismisses the previous controls. The desktop action sits
beside the check-in name. A saved branch reveals `Saved` and announces
the edit action. A missing branch reveals `Add`. An unavailable check-in
source reveals `Open` with a neutral accent and makes no saved-state claim.
Both check-ins stay outside the agenda's item counts and filters.

The Day plan Evening action explicitly opens the current profile-local date
for both adding and editing. Before noon it bypasses the ordinary manual
Evening default that selects yesterday if yesterday's Evening branch is
missing. Other manual entry points keep that default, including their error
handling for an unreadable prior day. The existing date picker, date-scoped
drafts, reviewed voice dates, branch revision checks and explicit Save remain
under [Daily Capture](daily-briefing-implementation-plan.md). Opening a row
performs no save.

Between these actions the V1 agenda groups four source categories. The
[additive V2 projection](#additive-today-overview-v2) supplies three more.

- `Setup commitment`: recurring `schedule_items` that apply within their
  optional inclusive Setup validity dates, including intervals that cross
  midnight into the local day;
- `Preparation`: blocks from active plans' active confirmed revisions, with
  existing `upcoming`, `partial`, `completed`, or `missed` state and credited
  tracked minutes;
- `Calendar`: current imported all-day or timed events, kept read-only with
  their source label;
- `Focus`: actual active, completed, or abandoned Focus intervals.

All-day imported events precede timed entries. Timed entries follow by start
instant with a stable category/title/id tie-break. Overlaps remain separate.
The time column stacks start and end times. Theme category dots on a single
vertical line accompany the title and visible source label. Rows grow for
wrapped text, location, state, tracked or reserved minutes and actions.

Within each group the display preserves source order. Initially it shows
up to three entries outside the `completed` and `done` states, with
`Show all (N)` and `Show less` for longer lists. `Completed (N)` reveals the
separate, initially collapsed group and changes to `Hide completed (N)`.
Elapsed Calendar entries and abandoned Focus sessions keep their own states.
Expanding a group changes no source state or progress count.

Actionable schedule rows use the same reveal behavior as the check-ins.
Mouse clicks, keyboard activation and accessibility actions can open the
target directly. Hidden shortcuts have no independent pointer or keyboard
target. The separate plan action stays available to assistive technology.
Outside Day plan, task and habit controls stay visible at rest.

- Executable `upcoming`, `partial` and `missed` Preparation blocks offer
  `Focus` for their exact block. The adjacent `Open plan` button retains
  access to the owning plan. Fully credited blocks open that plan via `Plan`.
- Planner Task blocks use `Focus` for their exact scheduled block. Habit
  slots offer `Log habit` through the existing Habit completion flow.
- `Resume` opens the active Focus timer. `Review` opens the exact completed
  or abandoned session's new or existing reflection, even outside recent
  history and independently of the automatic prompt preference. Neither
  action starts a replacement session.
- Imported Calendar events, recurring Setup commitments and fixed
  commitments remain read-only.

A current account view offers `Planner` beside the heading. If every agenda
source is available and the timeline has no events, show `No events today`.
Only a current account view offers `Add event` there, opening the existing
Planner commitment dialog. Source failures stay visible beside any usable
entries and prevent the empty-day claim.

## Task And Habit Selection

The V1 Task selection includes ordinary Tasks that are open and due or
overdue on the profile-local date, `in_progress` regardless of deadline, or
`done` with `completed_at` on that date. V2 additionally includes eligible
scheduled Tasks and Habits as described below.

The `Tasks` heading changes to `Tasks & overdue` when the selection
includes an open overdue Task. Open rows show priority, optional estimated
minutes and any due date. The leading circle completes an eligible Task.
Closed rows have a muted, struck-through title and a status icon. The
leading control restores an eligible closed Task. Open Tasks keep their
separate `Focus` action. Inline actions reuse the existing
[Task, Habit and Focus commands](phase-3-executable-actions-contract.md).

`All tasks` expands below the selection, with deadline filters, open rows
and independent `Completed` and `Cancelled` groups. A current account view
offers `Open Planner` beside the filters. Future and undated Tasks remain
accessible here. Deadline Planner-managed Tasks stay out of Today selection
and progress. Their history rows identify the preparation plan and expose
`Plan` for the owning plan. Only plan commands can change their lifecycle.

`Habits` includes active daily Habits, selected-weekday Habits scheduled
for the local weekday and weekly-target Habits below target. An available,
nonempty list shows `x/y done` using completed outcomes only. The leading
circle completes an open Habit. `Skip` records a separate skipped outcome,
shown as `Skipped` with an undo action. The leading control can undo either
outcome. Open rows show weekly counts and Setup ownership when applicable.

Tapping a Task or Habit title opens scrollable details in a bottom sheet
or, on wide screens, a dialog. Details keep the full title, status, optional
description, Task metadata or Habit cadence and applicable actions. Closing
the view performs no command. A selected action reuses the row callback
only while the original row is still current. During a pending write the
affected row shows a `Saving` indicator and suppresses its actions. Haptic
feedback never changes completion or undo authority.

When both sources are available and both selections are empty, a single
`Tasks & habits` section shows `No tasks or habits due today.` and retains
`All tasks`. Otherwise each list shows its own rows, empty state or source
error. An unavailable source cannot produce a combined empty state.

## Flutter Surface Order

Pull-to-refresh at the primary page's top reloads Today through its existing
command read authority, plus the latest check-in and eligible Plan Health.
Full week reloads only when expanded. Guest refresh stays local. Concurrent
refreshes coalesce; Task/Habit writes and projection reconciliation prevent a
competing read. It neither regenerates a Snapshot nor replays a mutation, and
existing stale/error states remain visible on failure.

Light, Dark, Space, Liquid Glass and legacy Liquid Glass use the same
layout, labels and actions. Each appearance supplies its own surface,
status, category and focus colors. Today content and the weekly controls
share a maximum width of 1080 logical pixels.

The single-column layout follows this reading order.

1. `Today`, the profile-local date and the shared header actions.
2. One summary with progress and streak above a divider, then the
   latest check-in values or their read state.
3. `Day plan` from Morning through Evening, including the schedule.
4. Tasks and Habits as compact lists with dividers between rows.
5. Exam Plan Health when applicable, followed by the weekly controls.

At 1200 logical pixels and above, when scaled 16px text stays below 24px,
the summary and the content below it share two aligned columns. The
progress ring, count and streak sit above `Day plan` on the left. The
check-in values sit in a separate surface above Tasks and Habits on the
right. Exam Plan Health and the weekly controls span the full content width.
Larger text returns to the single-column layout. Text and actions can wrap
at 320 logical pixels and 200-percent text size.

The always-open header group includes any unread Coach notice, Inbox, the
App blocking shield on supported synced Android accounts, and Settings.
Up to four 44px actions fit in the group. Extra actions scroll horizontally
within the same bounds. The header remains available during initial loading
and load errors. Opening the unread notice presents its current in-memory
content without generating, reloading or acknowledging a Coach turn.
App blocking opens its separate four-tab device tool. Guests, mock accounts and
unsupported platforms have no shield.

The independent latest-check-in read shows only recorded Mood, Energy,
Stress, Sleep duration (labelled `Sleep` in hours) and Sleep quality. An
icon and label accompany each value. The grid sizes columns to their
contents, balances rows and uses an inline label and value for a single
reading. At three-column capacity four values split two and two, and
five split three and two. No missing rating, delta or score is inferred.
For same-day readings the date is available via the grid's accessible
name, tooltip and tap. An earlier entry always shows `Last check-in` and
the saved date above the readings. Loading, no entry, an entry without
core values and a read failure have distinct messages and leave the
independent controls usable.

Progress, streak, the current day's readings and the `Day plan`, Task and
Habit headings act as their own help controls. Tap or keyboard activation
toggles the explanation inline. Long press opens the shared anchored
explanation. The controls expose expanded state and a dynamic tooltip and
hint, `Show information about <heading>` or `Hide information about <heading>`.
Each has at least a 44×44 logical target. Explanations are independent,
start closed on a new route and never hide a result, action, error or
loading state. Closed descriptions stay out of the accessibility tree.
Reduced Motion makes the shared size and opacity transition immediate.

Below a divider, `Full week` and the capability-gated `Weekly review` are
separate icon-and-text buttons. They share the available row on phones,
align to the end on wide screens and wrap when necessary. Hover or long
press shows `Your Monday–Sunday schedule in your account timezone.` for
`Full week` or `Look back at last week.` for `Weekly review`. Neither
button has a separate information icon. Showing a tooltip starts no read.
`Full week` toggles the inline week and exposes its expanded state.
`Weekly review` navigates directly to the
[existing review](phase-8-weekly-review-contract.md) without generating or
refreshing one.

Today has no `More` grouping, saved-signal summary or `7-day preparation load`.
Preparation editors retain the workload read for the account budget. Planner
has no standalone workload card. The generic Recommendation and Decision
Feedback accordions remain retired.

Guest/demo builds the same conceptual overview from local capture storage. It
performs no authenticated Today, Supabase, briefing, or preparation request and
does not fabricate tasks, blocks, streak days, or a personalized decision.

## Latest Check-In And Full-Week Projections

The authenticated latest-check-in read resolves the bearer owner's profile id,
filters `daily_logs.user_id` to that owner, applies
`entry_date <= displayed_local_date`, orders newest first, and requests at most
one row. The compact mapper accepts only the existing Dashboard projections;
malformed or unavailable data is not replaced with demo content. Guest/demo
selects from local capture storage and makes zero Supabase calls. Opening
`Full week` in guest/demo builds a local seven-day empty projection without
building authenticated transport or issuing a FastAPI request.

`Full week` is the strict read-only `today-week-agenda-v1` projection from
`GET /v1/today/week-agenda`. The bearer principal and authoritative profile
timezone determine the current Monday-through-Sunday week; the response always
contains those seven ordered profile-local dates, including empty days. The
wire carries server-derived `local_date`, `local_starts_at`, and
`local_ends_at`; Flutter never re-derives them from browser or device time.
Profile or timezone failure is route-wide `503`. All other reads are seven
independent `current|unavailable` sources: Setup, Preparation, current Calendar
import, actual Focus sessions, Planner Tasks, materialized Habit slots, and
fixed commitments. A source failure keeps the other six authoritative facts
visible and names only the unavailable source; it never becomes fabricated
empty data.

Each source is evaluated through one dedicated owner-filtered seam per request,
with fixed bounded batched subreads where related identities or lifecycle facts
must be joined; no read scales row-by-row. The projection never uses Planner's
rolling overview or the sentinel-limited Deadline list as an input. Calendar
facts are current only when the connected owner's
`last_import_id` resolves to a `calendar_imports` row whose `planning_status` is
`current`; disconnected Calendar is a current empty source, while a stale or
invalid planning import is unavailable. Setup, Calendar, and fixed timed facts
are clipped into every overlapped profile-local day with stable occurrence ids.
Preparation and Planner Task blocks retain their stored `local_date`; Habits
use their materialized occurrence date; Focus prefers `metadata.entry_date`
and uses the UTC calendar date of its aware `started_at` only as the established
legacy/invalid-metadata fallback. Ambiguous or nonexistent recurring wall time
fails only its owning source. Cross-midnight and DST-fold intervals remain
ordered by aware instants.

Static Setup, Calendar, and fixed-commitment rows expose no action. Preparation
reuses the canonical Deadline credit allocation across the complete current
revision, including proposal-time credit, source-bound Focus, and generic
chronological overflow. Its block state is therefore exact
`upcoming|partial|completed|missed`; only a block with at least five remaining
minutes may revalidate the current start context. A completed Preparation plan
opens its plan. Open Planner Task blocks revalidate the current start context;
done or cancelled Task facts are static. Active
Focus resumes and terminal Focus opens reflection. A Habit action exists only
for the exact current profile-local date because the existing Habit mutation is
date-less; it re-reads that profile date immediately before navigation, and a
midnight change instead asks for a Full-week reload. All other week Habit rows
are static. These actions reuse their
owning Focus, Deadline, Task, and Habit contracts and add no mutation route.

`Full week` starts closed. Only opening it with a known local date
subscribes to the week projection. Loading and retry belong to this
section alone. The day pager starts on Today and offers previous/next
arrows, weekday selection and horizontal swipes within Monday through
Sunday. Each selected day grows with its contents. The empty day message
is `Nothing scheduled.` when all sources are available. With any unavailable
source it is `No items from available sources.` and the section names each
failure.
The reusable agenda can show all seven days together only when each card
has at least 208 logical pixels plus room for the gaps. Within Today's
1080-pixel maximum the pager is used on both mobile and desktop.

The application-level projection coordinator invalidates `Latest check-in`
after a durable Daily Capture change. Habit outcome/definition, Today Task or
Habit, generic Planner, Setup, Deadline Planner, Focus lifecycle,
profile-timezone, Calendar, and preparation-budget impacts invalidate Full
week as applicable. These invalidations refresh reads only and never replay the
originating mutation.
Evening Capture captures the coordinator before opening a Focus-reflection
sheet and invokes it from each successful save/delete callback. The invalidation
therefore still occurs exactly once if the sheet or page is dismissed while the
write is in flight; dismissal controls only whether success Snackbar copy is
shown. A failed best-effort invalidation does not turn the durable reflection
write into an error.

## Additive Today Overview V2

For an authenticated account with Deadline Planner capability, Today may read
`exam-plan-health-v1` independently of `today-overview-v2`. It renders a
separate Exam Plan Health section only when yellow, red, or unknown items
exist; green results remain in Preparation. Loading and transport/contract
failure are not rendered as authoritative `unknown`, and the copy distinguishes
this capacity projection from the sleep-focused Exam Week Outlook. Guest/mock
or local-demo Today never watches the authenticated Health repository.

Planner V1 adds the parallel read-only endpoint
`GET /v1/today/overview-v2` with contract `today-overview-v2`. The V1 endpoint
and response remain available unchanged for existing clients. The current
Flutter app consumes V2.

V2 adds three timed agenda categories from the current Planner read:

- confirmed `task_block` rows with their Task identity and minutes;
- confirmed recurring `habit_slot` occurrences with their Habit identity and
  minutes; and
- active one-off or weekly `manual_commitment` occurrences.

It also adds `scheduled_today` to Task and Habit projections and a separate
Planner source state. A future or undated open Task with one or more blocks
today is selected exactly once with reason `scheduled_today`. Multiple blocks
do not increase the denominator. A scheduled active Habit is included once,
and its saved outcome remains the only completion authority. Manual commitments
and all Planner blocks are agenda context and never add a block-level done
state.

FastAPI and Flutter both require scheduled target flags to match agenda target
identities and require each Planner block's stated minutes to match its exact
interval. If the Planner projection fails or changes incompatibly while Today
loads, its independent source state is unavailable and no Planner block is
fabricated. Other usable Today sources remain visible; progress is unavailable
when scheduled target selection cannot be proven.

## Mutation-Date And Reload Boundary

Authenticated Task and Habit mutations derive their target date only from the
displayed `DashboardSnapshot.localDate`; device time is not a fallback. While
the write and subsequent Snapshot/Today refresh are in flight, all Task/Habit
actions are locked. If the write committed but the refresh fails, Flutter keeps
the optimistic saved state, disables old projection controls, and shows
`Saved; Today could not reload.` Its retry performs only a read. The app-level
projection coordinator refreshes the Daily Snapshot and invalidates foreign
Briefing/Planner/Workload/Outlook dependencies, but deliberately does not
invalidate Today for these inline writes. Today owns exactly one repository
reload so an automatic provider rebuild cannot consume or obscure the explicit
stale-after-mutation result.

Task complete/restore and Habit complete/skip/undo update their local display
immediately, including the progress count, before awaiting the command port.
Pending semantics and the global action lock protect the transition. A long
press or the task detail action allows confirmed permanent deletion of an
eligible ordinary task. Do not remove it optimistically. An unconfirmed write
failure restores only the provisional overlay and reports the failure. A proven
write is never rolled back because a later projection refresh fails. Manual
reload is blocked during a write; external invalidations wait for it to finish.

Route disposal does not cancel an already accepted durable write. When its
command port later proves the write committed, the captured app-lifespan
projection coordinator still refreshes the Snapshot and invalidates foreign
dependencies. A disposed Today controller performs no controller-owned state
write, repository reload, or supporting-Today invalidation, and reports the
projection as not current to its awaiting caller. This avoids both a stale
shared projection after navigation and retention of a date-bound Today
controller.

The feature-local `TodayCommandController` owns Task/Habit in-flight locks,
optimistic overlays, committed-versus-unconfirmed outcomes, and the
`current | refreshingAfterMutation | staleAfterMutation` lifecycle. It receives
narrow command ports from app composition; Dashboard presentation contains no
concrete Supabase Task/Habit source access. Navigation to managed Preparation,
Undo presentation, and student-facing copy remain UI responsibilities. Task
creation and editing stay in Planner; the former unreachable duplicate Today
editor and its inert edit/cancel/postpone callback path are not retained.

The page composes independently testable sections with typed state and
action inputs. The summary, Day plan, Task and Habit lists, Exam Plan
Health and weekly controls share the existing read models and command
ports. Latest check-in, Health and the lazy Full week read can fail
independently. The page keeps leaf callbacks and optimistic collections
within their owning sections.

## Bounds And Non-Claims

Backend parsers reject unknown/coerced contract shapes and cap task, habit,
timeline, focus, calendar, and paginated fact reads. Flutter repeats exact key,
enum, timestamp, identity, source-state, and progress checks. A malformed
response is an error, not partial invented content.

The Flutter Today mapper reuses framework-neutral strict primitives for those
exact keys, objects/lists, scalars, UUIDs, dates, timestamps, and bounds.
Selection, progress, source isolation, and cross-field consistency remain
feature-owned with the same V2 wire shape and typed contract errors.

The bounded Today repository sources use the shared repository page collector
with their existing offset queries. Owner predicates, stable ordering,
1,000-row pages, source-specific sentinel maximums, and the exact Today
overfull-response error remain unchanged; the separate streak reader keeps its
own gap-driven paging semantics.

Each Today request owns one short-lived read context. V1 uses it for its direct
read; V2 passes the same context through the V1 and Planner projections so the
profile timezone, active Habit definitions and logs, and current Deadline
projection are loaded once. Independent source families run with a fixed
concurrency bound, while response assembly order, per-source failure isolation,
and both wire contracts remain unchanged. The context is settled at request end
and is never reused as a cross-request cache.
The internal Planner branch now validates `planner-overview-v2`; Today keeps
its own public wire version and continues to consume only Planner day/action
facts. The new Habit and unscheduled-Task overview arrays do not alter Today
selection, create duplicate progress targets, or add another authenticated
guest/mock read.
Today orders its local view of the shared active Habit rows by the established
`updated_at DESC, id ASC` key; it does not mutate the shared value or Planner's
separate `created_at ASC, id ASC` view.

The Today route now obtains the shared application-lifespan Supabase client
instead of opening a transport per request. The read remains owner-scoped,
GET-only, bounded, source-isolated, and free of generation or mutation.

Both Today overview routes now delegate their existing service-unavailable
failure to one typed feature-owned HTTP problem translator. The `503` detail,
source-isolation rules, and unexpected-error behavior remain unchanged.

Today Overview does not infer free time, reschedule overlaps, complete a plan
from tracked minutes, write to imported calendars, turn Focus into an
obligation, learn from check-in free text, generate an AI plan, or claim that
the app made a daily decision. It is a deterministic read projection over the
user's saved facts plus existing derived preparation state.

The separate `exam-week-outlook-v1` projection is Planner-only. Today does not
request it, render its risk/sleep status, add it to progress, or create an
agenda/Notification fact from it.
