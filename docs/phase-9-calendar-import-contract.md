# Phase 9 Calendar Import Contract

Status: implementation contract for the first bounded Phase 9 optional
integration. This slice imports a user-selected iCalendar file. It is not a
provider OAuth, background sync, or calendar-write contract.

## Scope

Phase 9 begins with one optional, explicit, read-only calendar source:

- an authenticated real-data user creates one `ical_file` import source after
  explicit consent;
- the user deliberately selects and imports a UTF-8 `.ics` file;
- FastAPI parses a bounded event window and persists only whitelisted event
  basics in dedicated backend-owned tables;
- imported events remain visibly `Imported · read-only` and the import itself
  never creates `schedule_items`, tasks, goals, habits,
  briefings, or preparation plans;
- disconnect stops further imports into that source but retains the imported
  copy;
- delete imported data removes the local event content and import history but
  never contacts or mutates the source calendar.

The standalone Setup, capture, Today, Weekly Review, Insights, task, habit,
focus, and preparation-planning loops remain fully useful without this
integration. Current onboarding does not ask for calendar interest. The legacy
optional `calendar_connection_intent` field remains accepted and returned for
stored-payload compatibility only; it is never consent and must not create a
connection or import data.

This slice adds no Google/Microsoft/Apple OAuth, provider access or refresh
token, arbitrary calendar URL fetch, webhook, incremental cursor, background
sync, provider write, LLM processing, notification, or deployed job. Supabase
Google sign-in authenticates the app only and is not calendar authorization.
The existing import screen is reachable from Settings and the `Import calendar
(.ics)` icon in Planner's page-header actions beside Refresh. Opening either entry performs
no import; file selection and consent remain explicit inside the same screen.

## Contracts And Provenance

The public contract version is `calendar-import-v2`. Consent remains the exact
`calendar-import-consent-v1` shape:

```json
{
  "consent_version": "calendar-import-consent-v1",
  "read_calendar_events": true,
  "store_event_basics": true,
  "provider_writes": false,
  "llm_processing": false
}
```

The backend records the server consent time. No omitted, false read/store, true
provider-write, true LLM-processing, unknown, null, or coerced field is accepted.
The Flutter consent checkbox starts unchecked regardless of any legacy Setup
calendar-interest value.

Every returned connection and event identifies:

- `origin=authenticated_backend`;
- `source_kind=ical_file`;
- `contract_version=calendar-import-v2`;
- the user-chosen bounded source label;
- `provider_writes=false` and `llm_processed=false`.

Guest and mock sessions use an explicit local-demo state, make zero calendar API
calls, and never fabricate a connected source or imported event.

## HTTP Boundary

```text
GET    /v1/calendar-integrations
POST   /v1/calendar-integrations/connections
POST   /v1/calendar-integrations/connections/{connection_id}/imports
GET    /v1/calendar-integrations/connections/{connection_id}/events
POST   /v1/calendar-integrations/connections/{connection_id}/disconnect
DELETE /v1/calendar-integrations/connections/{connection_id}/imported-data?request_id=<uuid>
Authorization: Bearer <supabase_access_token>
```

Every route derives the owner from the verified bearer principal and rejects a
request-provided `user_id`. An unknown or other-owner connection is reported as
not found without revealing its existence.

Both GET routes are read-only. They never parse a file, contact an external
provider, generate a proposal, or change persistence. Normal Dashboard and
Settings loads never import.

### Public Response Envelopes

The connection read plus create, disconnect, and imported-data deletion return
exactly:

```json
{
  "contract_version": "calendar-import-v2",
  "origin": "authenticated_backend",
  "connection": null
}
```

`connection` is null only when no source exists. Otherwise it contains exactly
`id`, `contract_version`, `origin`, `source_kind`, `source_label`, `status`,
`consent`, `consented_at`, `connected_at`, `provider_writes`, and
`llm_processed`. `disconnected_at`, `imported_data_deleted_at`, and
`last_import` are present only when applicable; optional keys are omitted and
are never returned as explicit nulls. Internal replay or deletion counts do not
leak through this public envelope.

An import returns the same non-null connection envelope plus required key
`import`. That summary contains `id`, `imported_at`, `window`, `counts`,
`source_fingerprint`, `profile_timezone_revision`, and `planning_status`. The
status is one of `not_imported`, `current`, `profile_timezone_changed`,
`disconnected`, or `deleted`. The window contains `starts_on`, exclusive
`ends_before`, and `timezone`. Event reads return exactly
`contract_version`, `origin`, `connection_id`, `events`, and, only when
applicable, `import_id` and `next_cursor`.

Each event contains `id`, `title`, optional `location`, `event_kind`,
`busy_status`, `event_status`, `event_timezone`, `timezone_source`,
`imported_at`, `last_seen_at`, `source_fingerprint`, and exact integration
`provenance`. A timed event additionally contains aware `starts_at` and
`ends_at` plus naive backend-owned `local_starts_at` and `local_ends_at`. An
all-day event contains `starts_on` and exclusive `ends_on` instead. External
UIDs, recurrence ids, raw import text, and inapplicable explicit-null fields are
never returned.

### Create Connection

The create body contains exactly:

```json
{
  "request_id": "11111111-1111-4111-8111-111111111111",
  "source_kind": "ical_file",
  "source_label": "Work calendar",
  "consent": {
    "consent_version": "calendar-import-consent-v1",
    "read_calendar_events": true,
    "store_event_basics": true,
    "provider_writes": false,
    "llm_processing": false
  }
}
```

The label is trimmed and contains 1 to 80 characters. V1 permits at most one
current source per user. That current row may be connected or disconnected with
retained imported data. The retained data must be deleted before another source
is created, so it never becomes hidden behind a newer connection. After that
deletion, a new current row may be created while the old minimal tombstone
remains for retry/audit. The singular GET returns the current row when one
exists, otherwise the newest tombstone.

`request_id` and a server-computed request fingerprint make create retry-safe.
The same request and payload returns the same connection while that connection
remains the current connected source. Once its lifecycle advances through
disconnect/delete or a newer current source exists, replay returns conflict and
requires a current-state reload. The same request id with different content
always returns conflict.

Creating a source does not import a file. `connected` means consent is active
and the source can accept deliberate file imports; it does not imply live
provider access or automatic sync.

### Import File

The import body contains exactly:

```json
{
  "request_id": "22222222-2222-4222-8222-222222222222",
  "calendar_text": "BEGIN:VCALENDAR\r\n...\r\nEND:VCALENDAR\r\n"
}
```

The source must be connected. The payload must be valid UTF-8 iCalendar text,
at most 512 KiB. One import may inspect at most 2,000 `VEVENT` components and
persist at most 500 accepted occurrences. Exceeding a bound rejects the complete
import rather than truncating it.

FastAPI resolves one profile-local import window from one aware server instant:

- starts on the profile-local date 14 days before import;
- ends at the exclusive profile-local date 91 days after import;
- uses the profile's valid stored IANA timezone;
- reports that exact date window and timezone in the result.

No client timezone or device-local conversion owns the window.

Only an import whose persisted `planning_status` is `current` contributes
read-only busy time to Planner or Deadline Planner. A profile timezone change
marks retained imported data `profile_timezone_changed`; disconnect and local
deletion use their matching terminal planning states. Rows remain readable but
stay excluded until a deliberate new import. `planner-overview-v2` applies the
same authority to both its seven-day Calendar rows and conflict projection: a
retained non-current event is neither displayed as current nor labeled as a
Calendar conflict. The Calendar preference still separately controls whether
current busy events constrain allocation.

The same `planning_status=current` authority applies to Today Overview and the
lazy `today-week-agenda-v1` Calendar source. Both resolve the connected owner's
exact `last_import_id` before projecting events. Disconnected Calendar is a
successful current-empty read; a missing, stale, or owner/connection-mismatched
import makes only Calendar unavailable and never fabricates an empty current
calendar. The week read uses one bounded overlap query for its exact
profile-local Monday-through-Sunday range and returns server-derived local
date/time fields without a Flutter device-time conversion.

The same `(user_id, request_id)` plus exact connection and input fingerprint
replays the still-current persisted import without applying events again; its
original window and timezone stay pinned even across profile-local midnight or
a later profile-timezone edit. Before request claim FastAPI reads the current
profile timezone and revision; after claim the owner-locked RPC rechecks both.
An exact completed replay remains valid, but a new import racing a profile
timezone change conflicts. Reusing a request id with different content or
connection returns conflict. Retrying an older request after a newer import has
superseded it also returns conflict and requires a current-state reload, so an
old import summary is never paired with a newer connection projection. An
ambiguous client response retains the exact request id and selected file for
unchanged retry or explicit reload.

The import response reports bounded counts for accepted, cancelled,
out-of-window, unsupported-recurring, and invalid components. Invalid individual
components may be skipped only for documented component-level format or
timezone failures. A duplicate identity with different whitelisted content,
an invalid calendar envelope, or an exceeded safety bound rejects the entire
import and leaves the previous event set unchanged.

### Event Reads And Pagination

Event reads are connection-scoped and return at most 50 items. The backend uses
one stable canonical order and an opaque cursor tied to the current successful
import id. A cursor from an older import is stale and must be reloaded from the
first page; it must not silently skip or duplicate rows after replacement.

Flutter renders the backend-provided event-local date/time projection and IANA
timezone. It must not call `toLocal()` and silently substitute the browser or
device timezone.

## iCalendar V1 Boundary

The parser supports unfolded `VCALENDAR`/`VEVENT` content and persists only:

- `UID`;
- optional `RECURRENCE-ID` for an already expanded or overridden occurrence;
- `DTSTART` and `DTEND`;
- bounded `SUMMARY` and `LOCATION`;
- `STATUS`, `TRANSP`, and optional `LAST-MODIFIED` needed for read semantics.

Descriptions, attendees, organizer addresses, conferencing links, alarms,
attachments, and unknown provider payload are not persisted or copied into
snapshots, prompts, logs, or provenance.

### Timed Events

- UTC values ending in `Z` are accepted as `UTC`.
- A date-time with a valid IANA `TZID` is resolved in that timezone.
- A floating date-time is resolved explicitly in the profile timezone and
  records that fallback.
- Start and end must form a positive interval and use a coherent timezone
  interpretation.
- Persisted UTC instants and event-local projections must round-trip to the same
  interval, including DST boundaries. Nonexistent or ambiguous local wall times
  are rejected rather than guessed.

### All-Day Events

- `VALUE=DATE` is stored as exact local `starts_on` and exclusive `ends_on`.
- A missing all-day end means one day.
- All-day values are never represented as fabricated midnight UTC instants.

### Recurrence And Cancellation

V1 does not implement an RRULE engine. A master containing `RRULE`, `RDATE`, or
`EXDATE` without an explicit `RECURRENCE-ID` is counted as
`unsupported_recurring` and is not imported. An explicitly materialized
occurrence with `RECURRENCE-ID`, `DTSTART`, and `DTEND` is accepted and uses the
recurrence identity rather than its possibly moved start time.

`STATUS:CANCELLED` is a tombstone, not a visible event. Reconciliation removes
the corresponding prior local occurrence. Only a completely parsed bounded
snapshot may remove prior events; a failed import performs no deletion.

## Deterministic Identity And Reconciliation

An event identity is derived from:

```text
calendar-import-v2 namespace
  + connection_id
  + exact UID
  + `single` or normalized RECURRENCE-ID
```

Moving or editing one occurrence keeps its app event id. The canonical event
fingerprint covers only persisted whitelisted fields. Identical duplicates in a
file are deduplicated; conflicting duplicates reject the import.

One service-role-only atomic database operation serializes import per connection
and performs all of the following or none:

1. validates the connected owner/source and exact request identity;
2. replays an existing matching import unchanged;
3. upserts the canonical bounded event set;
4. removes prior current-copy events that are absent or cancelled in the new
   complete bounded snapshot;
5. inserts one completed import identity and counts;
6. updates the connection's last successful import projection.

The operation cannot touch another user's connection or event. Composite owner
foreign keys keep duplicated `user_id` fields consistent even for privileged
backend writes.

## Persistence And RLS

Dedicated tables keep integration data separate from user-authored commitments:

- `calendar_connections`: consent, source identity, connected/disconnected
  state, and last successful import projection;
- `calendar_imports`: immutable retry identity, canonical source/request
  fingerprints, exact window, timezone, and bounded counts;
- `calendar_events`: the current whitelisted local imported copy;
- `calendar_request_identities`: a backend-only global UUID, owner,
  connection, operation, and timestamp registry. It stores no file bytes,
  calendar content, source fingerprint, or input fingerprint and prevents one
  request identity from being reinterpreted across owners or operations.

All four tables use forced RLS. Authenticated owners/admins may select connection
and event rows. Import history and the opaque request registry are backend-only
and do not expose internal identities or fingerprints through the Data API.
Authenticated clients cannot insert, update, or delete any integration table.
Service role owns bounded lifecycle writes; request identities are insert-only.
No anon access is granted.

Deadline Planner V1 does not change this authority boundary. One deliberate
planner proposal may reference the id and exact current source fingerprint of
an event the user explicitly selected, and may optionally read current imported
busy intervals. Availability is current only when the owner source is connected,
its imported data has not been deleted, and `last_import_id` is non-null; only
`busy` rows from that exact import are eligible. Otherwise the planner proposal
conflicts instead of treating unavailable data as an empty calendar. It stores
only its own bounded source provenance in the separate planner schema. The
proposal cannot update an event, import, connection, or source calendar, and
calendar import never calls a planner RPC.

Database checks enforce contract/source/status enums, consent flags, bounded
labels and text, exact timed versus all-day shapes, positive intervals, IANA
timezone text bounds, event/import counts, lowercase SHA-256 fingerprints, and
connection/import/event ownership consistency.

## Disconnect And Delete

Sources with an import keep separate explicit disconnect and deletion confirmations.
For a never-imported source (`last_import == null`), the Flutter source-actions
menu offers `Remove source` with one explicit empty-source confirmation. It
sequentially reuses disconnect (if still connected) and imported-data deletion;
the backend still requires disconnected status and retains its audit tombstone.
Deletion proceeds only after confirmed disconnect of the same still-empty source.
An ambiguous step retains its exact request identity; retry resumes that step,
not a fresh command. Imported sources cannot use this shortcut.

Disconnect sends the exact JSON body `{"request_id":"<uuid>"}`. Imported-data
deletion sends no body and requires the exact UUID query
`?request_id=<uuid>`; this keeps the existing client DELETE boundary explicit
and retry-safe. Unknown query/body fields are rejected.

Disconnect:

- changes the source to `disconnected` exactly once;
- records the stable request identity and server time;
- rejects future imports before parsing their payload;
- retains imported events and labels them disconnected/stale;
- never changes a source calendar.

Delete imported data:

- is allowed only after disconnect in V1;
- hard-deletes local `calendar_events` and `calendar_imports` for that source;
- clears last-import content/fingerprints and records deletion time/request;
- preserves the minimal connection/consent tombstone for retry and audit;
- never deletes manual or Setup-owned `schedule_items`;
- never deletes or completes an already proposed or confirmed preparation plan;
- never calls a provider.

Both operations are owner-scoped and idempotent. A response loss is reconciled
from the exact stored request/state; Flutter must not claim success before the
durable state is returned or reloaded.

Both mutation requests contain exactly one stable identity:

```json
{
  "request_id": "33333333-3333-4333-8333-333333333333"
}
```

Reusing that request id for a different owner, connection, or operation is a
conflict rather than permission to reinterpret the earlier request.

## UI And Product Isolation

Settings > Connections exposes optional `Calendar import` (.ics) for every session. Guest/demo
opens an honest local page with no network access. A real account sees:

- not connected;
- connected but never imported;
- connected with a current successful import, including an honest empty state;
- disconnected with retained stale events;
- imported data deleted;
- transport or strict-contract error, which never becomes disconnected/demo.

The page requires explicit consent, shows selected-file and import progress,
keeps the selected bytes/request id after an ambiguous result, and confirms
disconnect/delete consequences. Events share an `Imported · read-only`
label and retain source label, local date/time, timezone, and import freshness. No event
edit, provider delete, or provider-write control exists.

Optional method and file-limit copy starts closed behind the standard
information control headed `Original calendar unchanged`. Explicit
consent, the selected source, replacement/disconnect/delete consequences,
current or stale state, and retry actions remain visible. Imported timestamps
are formatted in the device locale and labelled local time; selected file size
uses human-readable bytes or KiB. Student-facing errors identify the failed
operation without rendering raw access, transport, or contract exceptions.

Calendar import is a Settings-owned subpage. Its shared top back control pops
the actual in-app history and falls back to Settings for a direct deep link;
this navigation behavior performs no import, disconnect, or delete operation.

An eligible current event may also expose `Plan study time`. Navigation may
prefill only its id, current source fingerprint, visible title, and deadline.
The separate planner flow still requires the user to classify it as an exam
or assignment and explicitly enter total active preparation and prior credit;
opening the CTA creates nothing.
The destination page foregrounds the selected event and its plans. Other plans
and extra planning tools remain accessible in collapsed groups without changing
Calendar data, source ownership, or any preparation command.
Its new-plan UI groups input into event/type and total study time, then submits
the existing explicit preview command. Event edits/linking and optional settings
are expandable; missing required details and stale-source warnings stay visible.

Calendar state uses an independent provider. A calendar failure cannot fail or
replace Dashboard, Setup, capture, Today briefing, Weekly Review, Insights,
manual commitments, tasks, habits, or focus state.

## Explicit Deadline Preparation Plans

`exam-plan-health-v1` models replan capacity with the current account-owned
Planner `use_calendar_busy_time` preference. A revision's saved
`use_calendar_availability` value remains historical authority for its existing
confirmed blocks; it does not override the current replan preference. When the
current preference is on, Health requires the owner's current planning import
and full coverage from the effective start through the saved-buffer finish day.
Coverage uses inclusive
`window_starts_on` and exclusive `window_ends_before`; missing, stale,
timezone-revision-mismatched, disconnected, deleted, or short-horizon data
produces successful Health `unknown`. Only confirmed import, disconnect, and
delete commands invalidate Health; choosing/clearing a local file or a Health
preview does not. The import command remains the sole Calendar writer.

`multi-exam-plan-v1` uses the same current account-owned Planner Calendar
preference/import/window/event authority across the full affected horizon. Its
context digest makes a confirmed import, re-import, disconnect, delete, or
applicable event change stale before batch confirmation. A balance preview or
confirmation never writes imported rows or a provider calendar.

Imported events remain context unless the user deliberately starts the separate
`deadline-plan-v1` flow for one selected event. That flow pins the event id and
source fingerprint, stages deterministic app-owned blocks, and requires explicit
review and confirmation before replacing an active plan revision. Blocks are
not `calendar_events` or `schedule_items`, and they are never written to the
provider.

A re-import, disconnect, or local imported-data deletion cannot mutate an
existing plan. A stale fingerprint, disconnected source, or deleted event makes
a new event-derived proposal stale/unavailable until the user reloads or chooses
a manual source; it does not silently reinterpret the retained plan. No event
title is classified and no preparation duration is inferred.

## Verification Contract

Focused backend, Flutter, migration, and browser coverage must prove:

- bearer-derived ownership and strict consent/request parsing;
- onboarding has no calendar-interest prompt, and any legacy Setup interest
  value does not connect or consent;
- create/import retry identity and conflict behavior;
- bounded parsing, timezone/DST and exclusive all-day semantics;
- stable single/recurrence occurrence ids, duplicate handling, cancellation,
  and explicit unsupported recurrence counts;
- atomic replacement only after a complete valid parse;
- stable paginated reads and stale-cursor rejection;
- read-only GET and zero hidden imports/provider writes;
- disconnect-retains versus delete-local-data behavior;
- preservation of manual and Setup-owned schedule rows;
- zero preparation-plan creation during connect/import/read/disconnect/delete,
  plus explicit selected-event CTA prefill that still requires kind and effort;
- stale/deleted/disconnected event-source handling for new planner proposals,
  retention of existing plans, and no event/import/provider mutation from the
  planner;
- forced-RLS owner reads and rejection of direct/cross-owner writes;
- guest/mock zero-call isolation and honest empty/error states;
- visible imported/read-only provenance and absence of event mutation controls.

Unit fixtures may provide `.ics` text directly. Browser E2E may upload a local
fixture file; it must not require or claim a real provider account. Source or
documentation assertions alone do not establish a current-checkout E2E pass.
The complete combined Phase 3 through Phase 9 browser journey passed this
contract non-destructively in the 2026-07-13 Phase 9 implementation checkout.

The Flutter Calendar parser reuses framework-neutral strict primitives for
exact required/optional keys, scalar and rune bounds, UUIDs, dates, times, and
timestamps. Calendar-specific request/replay relationships and event interval
rules remain beside the aggregate with the same typed errors and V2 wire shape.

The FastAPI route now obtains the application-lifespan-owned Supabase client
instead of constructing a transport per request. Connection reuse does not
change Calendar consent, request identity, owner derivation, `.ics` parsing,
disconnect/delete separation, RLS, or provider-write authority.

Calendar service failures now pass through a typed feature-owned HTTP problem
translator with operation-specific catch sets. Not-found, conflict, stale-
cursor, invalid-cursor, and parse statuses/details remain exact; request-body
and query-shape validation remains route-local.

## Visual presentation

Imported connected sources combine status as `Read-only · No sync`; empty and
disconnected states retain their explicit labels. Event rows use a compact date
badge (omitted for enlarged text) and locale-formatted calendar dates. The display
formats backend event-local components without converting to device time. All-day
end remains exclusive and visible; its inclusive last day is calendar arithmetic,
not a local-time 24-hour subtraction. Expansion retains exact dates/timezone/source,
location and the same separate planning action. No import/read authority changes.

Calendar surfaces use the shared
[Frontend Visual System V2](frontend-visual-system-v2.md). This presentation
migration does not change consent, import identity, disconnect, deletion, or
provider-write authority in this contract. Optional explanations use the
standard 44×44 disclosure; connection/import state uses shared labelled status
pills rather than route-local chips.
The first card combines source name/status, file selection/import and a source
actions overflow. Never-imported sources say `No file imported` rather than
implying a live connection and do not render a redundant empty events card.
Source actions remain available before any file is chosen, with separate
disconnect/delete confirmations for imported
sources or the empty-source removal confirmation described above, and a
visible exact-retry action when needed. Read-only/no-sync
copy remains visible, while file limits and detailed explanations share one
disclosure. The replacement notice appears beside the selected-file import
action. `Last import` retains expandable window/counts; timezone invalidation remains
visible. New-source setup keeps the existing explicit consent and commands.
Imported events use compact expandable title/date rows and one shared read-only
badge. Expanded details retain timezone, source, and location. `Plan study time`
is an optional, separate exam/assignment preparation action; past events and
disconnected imports explain why it is unavailable. Eligibility is unchanged.
On wide screens source/import details sit beside events; mobile and enlarged
text use a single column. Existing Liquid Glass surfaces and tokens are unchanged.
