# Notification Delivery V1 Contract

## Device-local open-end Focus chronometer

`focus-open-end-v1` additionally mirrors canonical No limit Focus through the
existing optional device-local Focus notification. Explicit openEnded=true omits
endsAtEpochMs. It counts upward, has no deadline alarm, timeout or completion
reminder; manual Finish/Abandon clears by exact session identity. Existing timed
payloads and completion reminders remain unchanged. Elapsed display uses a saved
monotone anchor within one boot, rebased from canonical start after reboot. No
per-second database writes, wake lock, foreground-service permission, push consent
or new notification data source is added. OS notification permission/privacy still
apply; private lock-screen content remains generic. This is local-source/JVM
verification only, not a claim of physical background delivery.


## Optional Android push V1

This additive transport is independent of the existing foreground V1 contract.
`android-push-v1` uses `GET/POST /v1/push`, verified bearer owner/session identity,
and explicit `android-push-consent-v1` consent. Settings exposes **Push reminders**:
master opt-in/out, sleep/deadline/pattern, Streak and Morning/Evening switches, check-in
times and quiet hours. Nothing enables
push by default. Android permission is required separately. Web can disable the
account setting but does not register a browser or native device.

`important_reminder_rules.py` proposes a grouped 09:00 reminder for open Tasks
(including confirmed preparation-plan managed tasks), a reminder 30 minutes before
a fresh reliable learned bedtime, and a rare stable Focus-timing observation with
stronger existing evidence. Draft plans do not count. Analysis failures skip that
category, never invent data. No LLM runs, source facts change, or private free text
leaves the API. Fifteen-minute windows expire without catch-up.

Morning and Evening are independently opt-in (initially off), with editable
profile-local `HH:mm` times defaulting to 08:00 and 20:00. A saved branch in that
day's `daily_logs.metadata.captures` suppresses its reminder. The owner-locked
reservation and final pre-send check both query this fact; cached missing data
never authorizes delivery. Date-and-branch dedupe prevents repeats. Missing DST
times are skipped; a repeated clock cannot duplicate the day's reminder.
New receipt routes are `/morning-calibration` and `/quick-mood-check-in`.
This adds no Inbox rows and does not change foreground notification generation.

`PUSH_DELIVERY_ENABLED=false` is the server default. Explicit activation starts a
bounded, keyset-paged, five-minute worker inside the existing API lifespan. The
existing VPS sends through FCM HTTP v1; no Firebase compute or public port is added.
Keep Firebase on **Spark**, without billing linkage. `FCM_PROJECT_ID` and the
backend-only `FCM_CREDENTIALS_JSON` identify the dedicated FCM-only sender account.
The latter is a redacted `SecretStr` read from the API's existing protected
environment file, not a new shared file or an executor environment variable.
This identity must never reach Flutter, logs, Coach processes or source control.

`profiles.push_settings` contains versioned consent/preferences. Private-schema
device, request-fingerprint and attempt tables are backend-only, cascade with
account deletion, and are excluded from product export/Coach snapshots. One active
Android device is registered per account; registering another replaces it. Tokens
are unique, never returned by GET and bound to the verified Supabase Auth session.
A narrow service-only definer checks session existence/expiry without giving the
API role general access to `auth.sessions`. Client profile updates cannot bypass
the consent command. Revision conflicts require reload; ambiguous commands are not
blindly retried. Old sessions cannot register, update or receive new sends.

Owner-locked SQL reservations recheck consent/category, session, pending deletion,
timezone/revision, quiet hours, owner-unique dedupe and separate rolling caps:
**2 streak reminders, 2 check-in reminders and 2 other reminders per 24 hours**. Check-ins cannot
consume the existing recommendation/deadline budget or vice versa. Pattern
attempts additionally have a **30-day** cooldown. Attempts count even
after send failure, opt-out or timezone changes. A final read rechecks the reserved
attempt immediately before dispatch. Ambiguous/network-failed sends are never
retried. FCM acceptance is not device-delivery evidence. Invalid tokens are removed
only when they still match the owner's registered token.

Android receives data-only messages with zero queue lifetime, short expiry and
owner/session/registration identities. Native receipt rechecks all identities,
local enablement, OS permission and duplicate attempt ID; only fixed generic text
and allowlisted Planner/Insights/check-in/Today routes are displayed. Logout first disables local
receipt and removes this feature's notifications, then deletes the Firebase token.
Foreground/resume refreshes registration. An already dispatched message cannot be
recalled after a remote settings change; local opt-out/account switch rejects it.
OS force-stop, offline state, token rotation while closed and platform delivery
limits can prevent delivery. No browser/iOS push or unconditional delivery promise.

Rollout order: migration `20260925104758_checkin_push_reminders.sql`, API, then
Android APK. New fields are additive under `android-push-v1`; old clients omitting
all four fields preserve stored check-in preferences. New clients hide these
controls when the old API omits them. New API defaults alone are not proof that
the migration has been applied. Older APKs reject the new receipt kinds and must
be updated before check-in push delivery can be used. No automatic opt-in occurs.

Both automatic Main and tagged signed APK workflows require and inject public
client configuration through the protected
`pilot-release` environment secret `FIREBASE_ANDROID_CONFIG_BASE64`. This is not a
sender credential. Installed-device, migration and deployed-worker evidence must
be recorded separately in `verification.md` before claiming live completion.

### Optional streak catch-up reminders

Migration `20261114163504_streak_push_reminders.sql` adds an independent,
default-off `streak` preference under the existing `android-push-v1` contract.
The supporting DB GET explicitly returns false; older DB/API responses omit it
(or return null), so new clients hide the switch. POST with an explicit streak
field requires the migration-backed capability first. Old settings commands omit
the field entirely, preserving both historical request fingerprints and any saved
Streak preference. No master consent or category is enabled automatically.

The existing five-minute worker checks two 15-minute windows: ten and five hours
before the SAME profile-local day-end +48 elapsed-hour deadline used by Today.
IANA skipped/repeated midnight rules apply. A missing date must have a preceding
valid, timely completed streak date. Accounts without that evidence get no reminder.
Both valid Morning and Evening projections plus immutable timely server receipts
are required for completion. This neither credits missing days nor changes the
streak formula, expiry or historical captures. Generic copy describes the catch-up
deadline; it does not claim every displayed run necessarily becomes zero then.

Service-only `get_streak_push_candidates_v1` reads coarse receipt/window evidence;
the worker also reuses the existing strict Capture parser before reservation and
immediately before send. The owner-locked reservation and final SQL check recheck
window/date/offset, live completion, consent, revision, timezone, device/session,
deleting-account and quiet-hour guards. Private deadline/window/receipt and
reservation-check helpers remain invoker/service-only. There is no client ledger
access or new definer. Two independent Streak attempts per rolling 24h do not
consume the existing two check-in or two other slots. Date+offset dedupe survives
worker restarts; failed/skipped reserved sends still consume their slot.

Quiet hours suppress a due window rather than rescheduling or sending after it.
An already completed date suppresses the second reminder. Unavailable/malformed
source evidence skips the category; no fallback invents a deadline. FCM remains
TTL 0 with a short expiry and generic fixed copy. Native `streak_10h`/`streak_5h`
receipts permit only Today (`/dashboard`), retaining all existing receipt identity,
permission, expiry and dedupe checks. Tap routing also preserves the earlier
Morning/Evening destinations through the same central native allowlist.

Rollout: reviewed additive migration, API, updated Android APK, then explicit user
opt-in. Old APKs reject these new kinds. Hosted migration, runtime and artifact
evidence belongs in [Verification](verification.md#current-verified-baseline);
none of it alone proves physical-device delivery.

## Existing foreground V1 contract

The separate [blocking channel](android-focus-protection-v1-contract.md#local-timer-notifications)
may request a silent Do Not Disturb exception. This never applies to Focus,
check-ins, streak or other push reminders. Reminder limits are available on
demand in Settings.

### Local Android Focus timer

A successful canonical Focus start/reconciliation updates a separate device-local
timer, including with app-blocking switched off. A silent ongoing Android countdown
uses the OS chronometer, original app artwork and its own Focus countdown channel.
Expiry replaces it once with Focus timer finished in a separate end-reminder channel.
Finish/Abandon clears only the matching session; stale terminal responses cannot
clear a newer timer. Repeated reads cannot extend the deadline or repeat a dismissed
end reminder. Tap carries only the retained session ID to the existing owner-checked
Focus route. Lockscreen public copy is generic, without task labels or account data.

Android notification permission is requested once after an explicit start. It
does not enable FCM, Inbox generation or cloud reminder consent. Denial leaves Focus
and Phone lock unchanged. The display persists while leaving the app; closing the
notification shade is not a cancellation. Android/OEM policy can still hide or
dismiss notifications. Native persisted elapsed/wall deadlines, boot reconciliation
and an inexact idle-capable alarm provide the background path. A single cancellable
application-context deadline also delivers expiry while the process is running;
the alarm remains the process-death fallback. Permission requests are deferred to
the focused Activity, including when Phone Lock replaces the Flutter Activity.
Doze, force-stop,
revoked permission or OEM restrictions can delay/prevent the end alert; no exact-alarm,
foreground-service, battery exemption or unconditional delivery claim is added.

Timer expiry and notification actions never finish/abandon a Focus session, create
learning data, change a plan, or release an NFC Phone lock. The local timer cannot
substitute for a canonical Focus read or authorize a server write. It is independent
of the existing Inbox/Cloud push lifecycle and adds no schema or backend route.

Android blocking-plan countdowns are separate device-local status UI, not FCM
reminders or Inbox rows. They use their own silent channel and notification tags;
OS permission never enables account push consent. See
[Focus Protection](android-focus-protection-v1-contract.md).
Both kinds use the monochrome canonical app-logo silhouette as their status icon.

Notification Delivery V1 adds explicit consent, deterministic stored-item
generation, and foreground in-app delivery to the existing Inbox lifecycle. It
does not add browser, Android, email, push, or operating-system notifications.
Reminder configuration belongs exclusively to Settings; Setup neither reads
nor writes it. Configuration is never interpreted as delivery permission.
Settings > Reminders separates Push reminders from In-app reminders. Search
may target a category, quiet hours or the in-app daily limit. The wide pane
uses the same editors and save/consent flows. A search match has no authority
to enable delivery, change a draft or make an unsupported category available.

Read `docs/notification-lifecycle-v1-contract.md` for read/unread/dismiss
behavior. Delivery acknowledgement never changes those lifecycle fields.

## Boundaries

- Authenticated real accounts only. Guest/demo is zero-call for settings,
  generation, polling, and acknowledgement.
- Explicit consent version: `in-app-notification-consent-v1`.
- Settings contract: `notification-settings-v1`.
- Generation provenance: `notification-generation-v1`.
- Foreground receipt: `in-app-notification-delivery-v1`.
- Deterministic fixed copy only. `llm_used=false` is persisted and validated.
- No capture, intake, Coach, memory, calendar-event, or other private free text
  is copied into notification title or body.
- Delivery is local foreground UI: Flutter shows an acknowledged banner only
  while the app is open. A stored Inbox row alone is not a delivery claim.

## Explicit Consent And Settings

Existing `notification_preferences.focus_prompts_enabled`,
`recovery_prompts_enabled`, `weekly_summary_enabled`, and quiet-hour values do
not enable delivery. The migration adds `in_app_delivery_enabled` with a
fail-closed `false` default plus exact consent version/timestamps, a daily limit,
and latest settings request identity. The follow-up guard stores a SHA-256 of
the full request, including `expected_updated_at`; a matching UUID with a
different base revision or payload is a conflict, not a replay.

`focus_prompts_enabled` remains in the settings wire contract and database for
stored-data and older-client compatibility. Current Flutter no longer exposes
that switch, treats `focus_prompt` as ineligible for foreground delivery, and
FastAPI no longer generates the redundant generic Today reminder.

Flutter uses bearer-derived FastAPI routes:

- `GET /v1/notifications/settings`
- `PATCH /v1/notifications/settings`

The patch accepts exactly one UUID request id, the loaded `updated_at`, the
explicit consent version, the three category flags, an optional complete
`HH:mm` quiet-hours pair, and a daily limit from 1 through 5. The service-role
RPC takes the owner advisory lock, rejects stale writes with `PT409`, and replays
the latest exact request. An ambiguous client result retains that exact request
for unchanged retry; a definitive conflict disables all edits and saves until a
successful reload. The settings RPC keeps `updated_at` strictly monotone and no
earlier than retained consent timestamps. A historical shared-writer trigger
still protects any legacy projection change, but the 2026-07-25 Setup
compatibility wrapper performs no preference write: Setup leaves the row and
its replay identity untouched.

Disabling delivery does not delete stored Inbox rows. Re-enabling records a new
consent time. Changing categories while already disabled does not rewrite the
time at which consent was disabled.

The foreground-only limitation and consent consequence remain visible beside
the switch. Optional channel limits and copy methodology start closed under the
independent standard information control `Delivery details`; that description
states that fixed templates exclude private check-in details. Hiding the
description never hides consent state, categories, quiet hours, daily cap,
save/retry state, or the fact that banners require the app to be open.

## Deterministic Generation

The protected daily-refresh endpoint accepts `include_notifications=true` only
for the current profile-local day. Notification backfills with an explicit
`target_date` are rejected. The local runner enables the flag and invokes the
same bounded endpoint every 15 minutes; deployed cron remains out of scope.
Missing/stale Phase 7 preparation remains eligible independently of delivery
consent. A fully current profile enters a notification-only runner batch only
when its separate in-app consent projection is active; consent-off current
profiles cannot consume the bounded current-delivery slots.

For each eligible onboarded non-guest profile, FastAPI loads owner-scoped
settings and exact current sources, then proposes at most two candidates:

1. `recovery_prompt` for a valid current `recover` Daily State.
2. On Monday only, `weekly_summary` for the exact immediately completed ISO
   week. Generation reuses the Phase 8 read service, including its current
   source-fingerprint and snapshot check; an older or stale same-period review
   is not presented as current.

Daily State validation accepts historical V1/V2 and current
`explainable-daily-state-v3`. Notification generation uses only the validated
date and mode; it does not read or restore retired Day Shape context or
`constrained_capacity`.

A current daily briefing alone creates no notification. The Recommendation /
Decision Feedback retirement removes exactly typed historical
`daily_briefing` generated notifications and rejects that source kind at the
current generator; retained `daily_state` and `weekly_review` rows/actions are
unchanged. The generator also rejects a missing or unknown category, type,
priority, action destination, or source kind with `22023` before it reads owner
state. On an ordinary steady day without a current Monday review, generation
returns `no_candidate`.

The database RPC revalidates the profile timezone, local date, active explicit
consent, current category flag, quiet hours, daily limit, and owner-scoped
generation key while holding the owner lock. Dedupe keys are stable per
category/local date or weekly period, with an owner-unique partial index. Quiet
hours can cross midnight; equal legacy endpoints conservatively mean an all-day
quiet window. Incomplete legacy pairs are normalized to no quiet window before
the pair constraint is installed.

Generated rows persist bounded provenance: origin, category, reason code,
profile timezone, source kind/id/time, local delivery date, sensitive-copy
exclusion, and no-LLM truth. Source content is not persisted in provenance.
Generated rows count toward the local-date cap even if later dismissed, so
dismissal cannot create delivery churn.

## Foreground In-App Delivery

Flutter polls only for an authenticated real account. It first reads current
delivery settings; consent-off performs no pending-row query or acknowledgement.
The bounded pending query filters by the currently deliverable recovery and
weekly category codes before ordering and limiting. Legacy `focus_prompt` rows
remain readable in Inbox/export history but cannot starve or become a current
foreground banner. The controller validates the category again before ack.
For a pending generated row Flutter calls:

`POST /v1/notifications/{notification_id}/delivery`

The owner-locked RPC checks that the row is generated, due, active, not already
dismissed, and still allowed by current consent, category, profile timezone,
and quiet hours. It then stamps `in_app_delivered_at`. Flutter displays the
banner only after a non-replayed receipt. Concurrent clients get one original
receipt and replayed receipts; replayed receipts are never displayed. If the
first HTTP result is lost, the retry returns a replay and the client conserves
at-most-once presentation rather than inventing delivery.

The banner and Inbox expose the positive provenance `Rule-based reminder`.
Persisted and validated `llm_used=false` remains the underlying generation
truth, but the student UI does not repeat a prototype-style AI disclaimer on
each item. `action_url` still goes through the internal allowlist; newly
generated rows use Today for recovery or Weekly Review for the exact completed
week.
An actionable foreground banner uses a compact destination-specific label such
as `Open Today`; both that action and the banner body open the same allowlisted
route. The matching Inbox card uses the same destination label. Opening either
surface performs navigation only and does not imply a read, dismiss, generation,
or delivery mutation.
Those in-page internal actions push route history; the destination's shared
Back action therefore returns to the originating banner or Inbox surface. Shell
navigation still replaces history. This changes no lifecycle or delivery
receipt. Recovery copy describes a gentler overview and never exposes private
capture details. It does not claim that the app created, optimized, or chose a
plan. The former `Today's overview is ready` generic copy is retired.

## Authority And Data Lifecycle

- `notification_preferences` remains authenticated owner-readable but direct
  application-role mutation is revoked; Flutter settings write through
  FastAPI/service role only.
- `notifications` remains authenticated owner-readable and backend-owned for
  writes. Existing lifecycle actions remain the only read/unread/dismiss path.
- All three new RPCs are `service_role` only with a safe search path.
- Account export already includes the preference and notification tables, so
  the new columns require no omitted ledger or export-table-count change.
- Account deletion continues to cascade these rows with the existing owner
  data.

Notification settings, lifecycle, and foreground-delivery routes now delegate
their operation-specific service failures to typed feature-owned HTTP problem
translators. Existing not-found, conflict, outcome-unknown, unavailable status/
detail pairs and all consent, owner-lock, and acknowledgement authority remain
unchanged.

## Explicit Non-Claims

This contract does not claim remote Supabase verification, deployed scheduling,
background mobile execution, service workers, browser permission, FCM/APNs,
email/SMS, Android notification channels, snooze, provider delivery receipts,
or a production scheduler. It does not change the Controlled Coach provider or
model.

## Visual presentation

Inbox and notification controls use the shared
[Frontend Visual System V2](frontend-visual-system-v2.md). The migration changes
only presentation; consent, deterministic generation, quiet hours, caps,
foreground delivery, retry identity, and mutation authority remain unchanged.
Inbox grouping uses a shared subtle surface and Settings help uses the standard
44×44 information disclosure.
