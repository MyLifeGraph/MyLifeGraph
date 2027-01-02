# Account Controls Contract

Windows **Account** uses native Flutter with the same account, sign-out and
data controls as the phone. The SDK restores a secure Windows session after
the first sign-in. **Guest** is a separate offline profile.
Switching tabs keeps the account session open. Use Settings to sign out
before sharing the PC. Guest data and device blocking rules are never
imported into an account by switching tabs or signing in.

Settings starts with a compact profile summary. Account details and timezone
controls open in a separate view on phones and beside the menu on wide layouts.
Back returns to Settings on phones. Privacy & data contains notices,
export and deletion. Search can reveal a control but never submits a request
or replaces confirmation, recent authentication or account identity checks.

Coach provider keys are device-local account material, not exportable product
data. Logout, account deletion, or a profile change clears in-memory state
immediately and deletes both provider keys for the previous profile.

This document defines the first complete account-management boundary for a
real authenticated MyLifeGraph account. It covers profile timezone changes, an
optional account-wide daily preparation budget, portable JSON export, password
recovery, and permanent account deletion. Guest and mock sessions remain local
and never call these endpoints.

The privacy, provider disclosure, public-registration, and release-operations
gates for the proposed hosted pilot live in
`docs/vps-pilot-release-plan.md`. They are not a current legal-compliance or
deployment claim of this account-control contract.

The pilot is restricted to adults. The implemented shared contracts are
`pilot-participation-v1` and `pilot-participation-notice-v1`. When confirmation
is required, Flutter shows the notice and an explicit `I confirm that I am 18
or older` checkbox before account creation or Google OAuth. That pre-auth choice
is never persisted: a failed signup, abandoned OAuth flow, later login, or
different account cannot inherit it. An immediately authenticated email signup
records acceptance in that same verified session; confirmation-link and Google
returns use the dedicated post-auth confirmation gate before Setup or product
access.

In the current optional mode, Auth keeps the privacy link but omits the
prerequisite checkbox and post-auth redirect. An authenticated hosted user
without current acceptance can open `Pilot confirmation (optional)` in Settings.
The existing confirmation page allows back navigation and says `Optional. You
can use the app without this confirmation.` Submitting `Save confirmation`
still requires the explicit checkbox and writes through the same authenticated
command. Failure permits continued app use and a later retry. The notice stays
reachable from Settings regardless of acceptance.

`POST /v1/account/pilot-participation` accepts exactly:

```json
{
  "contract_version": "pilot-participation-v1",
  "notice_version": "pilot-participation-notice-v1",
  "confirmed_18_or_older": true
}
```

The owner comes only from the verified bearer. The service-role-only
`accept_pilot_participation_v1` RPC locks the canonical profile, records the
notice version plus backend UTC time, and returns the original time with
`replayed=true` for an exact retry. `profiles` enforces the nullable pair and
application roles cannot update either field. No date of birth or numeric age
is stored. Auth `user_metadata` is deliberately ignored. Normal FastAPI
product dependencies require the current persisted pair in hosted environments
only when `PILOT_PARTICIPATION_REQUIRED=true`; development is unchanged. Export
and permanent deletion use the raw verified principal so a blocked account retains those controls. Repository
source does not prove the migration is applied remotely.

The separate database switch is `pilot-participation-gate-v1`. It is disabled
by default for local development and, when bound to the exact hosted project,
adds restrictive authenticated RLS to every product table. Missing/corrupt gate
state fails closed. This prevents a public publishable-key client from
bypassing a required Flutter or FastAPI gate; only profile discovery,
acceptance, export, and deletion retain their deliberately narrower
pre-acceptance paths.

The current small pilot explicitly sets `PILOT_PARTICIPATION_REQUIRED=false`.
Confirmation is voluntary: the absence of a stored notice pair does not block
signup, authentication, Setup or product access. This does not create an
acceptance record or change the pilot's stated adult audience. Existing
acceptance remains valid and an explicit voluntary confirmation still uses the
same bearer-derived RPC. No profile writes or database migrations accompany
the configuration change.

Backend and generic Dart defaults remain `true`. The hosted Flutter define
writer defaults to `false` for pilot and `true` for staging and accepts an
explicit boolean override; client and backend must use the same policy. Hosted
readiness checks the existing database singleton against that policy: required
means enabled with the exact project and current notice, while optional means
disabled with null project/notice bindings. Missing, malformed or mismatched
state fails readiness. Optional confirmation never disables bearer verification,
hosted project/key/release validation, CAPTCHA, HTTPS, hosted guest denial,
owner RLS, pending-deletion guards or migration attestation.

## Trust Boundary

- Every FastAPI account endpoint requires the normal verified Supabase bearer
  token. The owner id is derived only from that principal and is never accepted
  from a Flutter request body or query parameter.
- Flutter exposes the controls only when a real authenticated Supabase session
  and synced-product capability are present.
- FastAPI uses the service-role client only after bearer verification. The
  Flutter client never receives a service-role credential or direct authority
  to mutate protected account state.
- Network, configuration, persistence, invalid-response, and cancellation
  outcomes stay distinct from success. Guest/mock never receives fabricated
  synced-account results.
- `notifications`, `ai_insights`, and `skillset_profiles`
  are authenticated read-only Data API projections. Notification Lifecycle V1
  later added explicit FastAPI/service-role read/unread/dismiss commands without
  restoring direct authenticated DML.

## Profile Timezone

`PATCH /v1/account/profile` accepts only `account-profile-update-v2`:

```json
{
  "contract_version": "account-profile-update-v2",
  "request_id": "11111111-1111-4111-8111-111111111111",
  "expected_revision": 1,
  "timezone": "Europe/Berlin"
}
```

The strict `account-profile-v2` response contains the persisted timezone, its
new revision, `updated_at`, and `replayed`. The backend requires an exact
IANA name without whitespace before computing the fingerprint or writing.
It derives the owner from the bearer. The owner-locked
`apply_account_timezone_v2` RPC first recognizes an exact full-payload replay,
then compares `profiles.timezone_revision`. Two different changes from the
same revision cannot both commit. Reusing a request id with another operation
or payload conflicts.

Changing timezone never rewrites captures, calendar events, active plan blocks,
or confirmed reservations. Open Planner and Deadline previews become
unconfirmable; active plans receive `timezone_changed` attention. This
timezone remains the authority for backend product-local dates. Authenticated
Data API callers have no direct timezone write privilege.
After a successful response Flutter updates the session profile and therefore
the single profile-local date source used by Capture, Habit, Focus, Weekly
Review, Today-adjacent refreshes, and Preparation. Invalid or missing
authenticated IANA timezone data fails closed; only guest/no-account behavior
uses the device-local calendar. A typed timezone-change impact invalidates all
date-bound Flutter reads without importing their feature providers into
Settings. A preparation-budget change invalidates only Preparation Workload;
neither cache operation resends the committed account-setting mutation.

## Daily Preparation Budget

Settings and Exam Study settings use the same composition-owned budget control.
An authenticated synced profile is required for editing; workload-only fallback
values are read-only. With no saved limit, the dialog initially proposes 480
minutes (8h); nothing is persisted until Save budget. Existing values, Cancel,
Remove budget, custom 5-minute increments and per-plan caps retain their semantics.
This initial choice is a maximum, not prescribed effort or inferred availability.

The current budget is an authoritative daily cap for
`exam-plan-health-v1`. A successful budget mutation invalidates the local
Health projection; a timezone mutation also invalidates it because deadlines,
Calendar coverage, latest-safe dates, and recommended planning dates are
profile-local.
Neither account command persists Health output or triggers automatic
rescheduling.

`PATCH /v1/account/preparation-budget` accepts only
`account-preparation-budget-update-v2`:

```json
{
  "contract_version": "account-preparation-budget-update-v2",
  "request_id": "22222222-2222-4222-8222-222222222222",
  "expected_revision": 1,
  "daily_preparation_budget_minutes": 120
}
```

The value is either `null` or an integer from 25 through 480 in five-minute
increments. `null` removes the account-wide rule and preserves Deadline
Planner's per-plan daily caps. Any number is explicit user input: it is neither
an effort estimate nor inferred availability, and no LLM chooses or changes it.
The strict response repeats the persisted nullable field, its new
`preparation_budget_revision`, `updated_at`, and `replayed`.

FastAPI derives the profile id only from the verified bearer and calls the
service-role-only owner-locked `apply_account_preparation_budget_v2` RPC.
Anonymous and
authenticated Data API callers cannot update the profile column directly. The
old `set_daily_preparation_budget_v1` function is no longer executable. The V2
RPC takes the shared owner advisory lock used by Deadline Planner confirmation,
checks exact replay before expected revision, and makes a concurrent budget
update and confirmation serializable. The planner's database trigger then
rechecks aggregate active preparation on the candidate revision's local dates
before activation.

After an ambiguous result FastAPI retries the identical request id, expected
revision, and payload. An exact replay may converge to success; an unresolved
result returns explicit outcome-unknown `502`. Changing the setting never
mutates existing plan revisions. A lower value can therefore produce numeric
overages in the workload response until the student explicitly replans;
Settings does not promise a visible overage marker.

The profile field is included in Account Export as part of the existing
owner-scoped `profiles` row. It grants no new direct profile mutation authority.

## Account Export

Optional phone summaries (`coach-phone-data-v1`, consent
`coach-phone-consent-v1`) are included as `profiles.coach_phone_data`.
The private `coach_phone_last_request` is excluded. Disabling phone sharing or
deleting shared data clears only this context, not chat replies or Blocking plans.
Full profile deletion removes both fields. Heart-rate imports remain source-tagged
Health Connect observations with separate vitals consent and deletion controls.

The additive Health Connect account preference is exported as
`profiles.health_connect_settings`; its private latest-request replay payload
is excluded. Source-tagged health observations are already in `behavioral_events`.
The V6 table/envelope shape remains unchanged. Delete watch imports removes only
that source; full account deletion still cascades the profile and observations.

`GET /v1/account/export` is side-effect free and returns the strict
`account-export-v6` JSON envelope. It removes Goals, generic Recommendations,
and Decision Feedback from the former bounded
owner product set and includes: `profiles`, `notification_preferences`,
`learning_preferences`, `daily_logs`,
`behavioral_events`, `lifestyle_entries`, `tasks`, `schedule_items`,
`notifications`, `coach_messages`, `memory_entries`, `ai_insights`,
`skillset_profiles`, `habits`, `habit_logs`,
`focus_sessions`, `focus_session_schedule_sources`,
`focus_session_reflections`, `intake_responses`,
`study_setup_profiles`,
`user_state_snapshots`, `daily_briefings`, `weekly_reviews`,
`calendar_connections`,
`calendar_imports`, `calendar_events`, `coach_requests`, `coach_usage_events`,
`coach_memory_selections`, `deadline_plans`, `deadline_plan_revisions`, and
`deadline_plan_blocks`, `assignment_series`,
`assignment_series_revisions`, `assignment_series_revision_items`,
`planner_preferences`, `planner_action_plans`,
`planner_action_plan_revisions`, `planner_task_blocks`, `planner_habit_slots`,
and `planner_commitments`. It returns exact per-table record counts, an export
timestamp, bounds, and an explicit ledger policy. Calendar
connection/import and Coach request/usage rows use field allowlists so
backend-only details are not leaked. `notification_preferences` includes the
owner's current prompt flags, quiet hours, in-app delivery enabled/consent
state and timestamps, and daily notification limit; its backend request
identity and fingerprint remain excluded. The global `calendar_request_identities`,
`notification_action_requests`, `deadline_plan_request_identities`, and
`planner_request_identities`, `learning_request_identities`,
`daily_capture_request_identities`, and
`account_setting_request_identities`, and
`assignment_series_request_identities` anti-replay ledgers are deliberately
omitted and named in that policy. The operator-only
`coach_operator_daily_budgets` aggregate and `coach_operator_dispatches`
reservation ledger are omitted for the same backend-only reason; owner-visible provider outcome/accounting remains
in the already exported sanitized `coach_requests` and `coach_usage_events`, so
V6 is not widened. Deadline
plan, revision, block, and Assignment Series content rows remain bounded owner
product data; their opaque request fingerprints are not part of the export.
Private `multi-exam-plan-v1` batch/revision/item/link/request rows are derived
orchestration metadata rather than public owner-content tables and are omitted
from `account-export-v6`. The actual affected Exam content is already present
as Deadline plan/revision/block rows. Adding balance history would require a new
export contract version; V6 is not widened with a second shape.

`profiles.push_settings` is included with the existing profile export and its
sanitized Coach profile projection. Private `push_devices`, `push_requests` and
`push_attempts` contain delivery credentials/retry/dispatch metadata, not new
product content; they are excluded from export and Coach access. All three
cascade on owner deletion. Push dispatch rejects a pending deletion and inactive
Auth session; native logout/deletion completion disables device receipt first.
Study Setup exports the
current owner projection only; transient preparation-checklist decisions and
local recovery countdown state do not exist in the export. Personal Learning
exports the current complete preference projection and raw owner reflection
rows; clearing reflection history removes only those reflection rows.

The table list, owner key, bounded cursor/watermark read shape, sanitized-export
decision, omission decision, and separate Coach Snapshot participation are
derived from the typed FastAPI owner-data catalog. Every repo-owned public
table, including an operational ledger that participates in neither output,
must have exactly one catalog entry. The export response contract uses the
exact 41-table V6 shape above; Recommendation and Feedback are absent while the
Assignment Series disclosure remains limited to the three
owner-content Assignment Series projections and does not include its request
ledger. Flutter's strict export allowlist uses the same catalog
order, including `focus_session_schedule_sources`, before it accepts the record
counts or saves the original response bytes.

`20260714110000_account_export_lifestyle_entries_grant.sql` gives only the
verified-bearer FastAPI path's `service_role` client the missing `SELECT` grant
on `lifestyle_entries`; Flutter and anonymous callers gain no new table
authority.

The V6 bounds remain 10,000 rows per table, 50,000 rows overall, and 8 MiB of
JSON.
Exceeding a bound is an explicit `413`, never a silently truncated export.
Supabase pages are stream-bounded before JSON materialization, and cumulative
JSON growth is checked before retaining each row. Reads use immutable keyset
cursors plus a server-derived upper watermark per table, avoiding offset skips
and excluding normal later inserts. These separate reads are intentionally not
a cross-table point-in-time transaction snapshot. The neutral owner-data reader
captures every table-local watermark before starting row collection, then loads
independent tables through a bounded task pool. Page order remains keyset order,
the final envelope remains catalog ordered regardless of completion order, and
failure or cancellation cancels and settles sibling reads before returning.
The backend requests at most 1,000 bounded rows per page, so the 50,000-row
contract edge does not devolve into thousands of serial REST round trips.
Responses use `Cache-Control: no-store` and a download filename. Flutter
uses a dedicated two-minute response wait for this materialized endpoint, then
validates the complete envelope and record counts before presenting it. The
bounded Supabase reader parses decimal values without binary floating-point
rounding, the backend serializes those values losslessly, and Flutter saves the
validated original UTF-8 response bytes so large integers and precise decimals
are not changed by a decode/re-encode cycle. Web
uses a browser download and desktop uses a cancellable save-location dialog; a
cancelled destination writes no application-selected file. Android hands a
dedicated temporary source file to the platform share sheet, deletes that
source best-effort after the handoff, and clears stale files from its dedicated
cache root before the next export. The share plugin or operating system may
retain a protected cache copy until its own cleanup, so dismissing the share
sheet is reported separately from a desktop/web cancellation. The code has an
iOS share path, but this repository has no iOS runner and makes no installed-iOS
acceptance claim.

## Password Recovery

Email login exposes a non-enumerating reset request. Registration exposes a
confirmation-email resend. Supabase owns the reset token and link. Flutter
enters the dedicated recovery route only after Supabase emits a password
recovery auth event, requires a matching password of at least eight characters,
updates it through Supabase Auth, and then leaves recovery state. Cancelling
clears the local auth session and returns to login.

Web recovery returns to the allowlisted local origin. Installed Android signup,
recovery, and OAuth return through
`com.mylifegraph.app://login-callback/`; the remote Supabase project must
allowlist that exact callback. Native iOS callback handling is outside the
current repository boundary.

The student-facing account entry names its modes `Sign in` and `Create account`.
Password recovery uses the same responsive frame as sign-in, keeps validation and completion
feedback visible, and maps missing configuration or OAuth failures to
provider-neutral guidance. It never renders Supabase, transport, status-code,
or raw contract detail even though Supabase remains the technical token owner.

## Permanent Deletion

`DELETE /v1/account` accepts only the exact body:

```json
{
  "contract_version": "account-deletion-v2",
  "deletion_id": "11111111-1111-4111-8111-111111111111",
  "confirmation": "DELETE"
}
```

Flutter requires the same typed confirmation and persists one stable UUIDv4
retry identity before sending. The response uses `account-deletion-v2`, returns
that identity, `deletion_pending|completed`, UTC acceptance/completion times,
and `journal_durable`; pending recovery is queried through
`GET /v1/account/deletion` with `account-deletion-status-v2`. Before work starts,
the
same verified Supabase bearer JWT must contain a valid `session_id` and a
recognized, non-refresh Authentication Methods Reference (`amr`) timestamp no
more than 15 minutes old. The JWT is accepted by Supabase Auth before these
bounded claims are read; its `sub` must match that verified user. Missing,
stale, invalid, refresh-only, or materially future evidence returns `403`
without starting deletion. A different session's recent account sign-in cannot
satisfy the guard, and a token refresh does not replace the original session
authentication timestamp. Flutter keeps the session open and asks the user to
sign out, sign in again, and return to the deletion control.

During account restoration, an expired persisted bearer is refreshed through
the SDK before the deletion-status read. The SDK coalesces an already-running
startup refresh. This changes neither deletion authorization nor recent-sign-in
requirements; failed refresh and hosted recovery reads remain failures.

Migration `20260820170000_account_deletion_recovery_v2.sql` first writes a
minimal forced-RLS intent, then the hosted API durably appends one canonical
`account-deletion-journal-v2` envelope using the configured journal backend.
The envelope contains only deletion UUID, owner UUID, UTC acceptance time, and
contract version. Email and product content never enter the journal. Only after
the durable content/hash receipt is accepted does the owner-locked V1
implementation delete the account and canonical/legacy data. Direct `service_role` execution of V1 is
revoked, so a rolled-back old API fails closed instead of bypassing the journal.

Once append begins, restrictive database policies and FastAPI dependencies
block product access. Ambiguous append/database outcomes remain
`deletion_pending`; the bounded reconciler retries them and readiness becomes
unhealthy when pending work is stale. A reload or second device can resolve
status from the verified bearer before profile loading, so it never falls into
guest/demo data. Flutter cancels active Coach response processing, clears BYOK
credentials before the irreversible request, retains the stable deletion ID
across restart, and signs out only after durable acceptance/completion.
The recovery view distinguishes an accepted request with sign-out remaining
from an unresolved request that can only be retried with the same identity.
Leaving to retry later is a separate choice in the latter state.

Normal task/habit deletion semantics remain unchanged. Only this full-account
RPC may remove focus history before deleting its targets. After a confirmed
backend deletion, Flutter clears local auth state even if a remote sign-out can
no longer find the deleted user.

The small VPS pilot explicitly selects `ACCOUNT_DELETION_JOURNAL_BACKEND=vps_file`
and `ACCOUNT_DELETION_JOURNAL_DIRECTORY=/var/lib/mylifegraph-api/deletion-journal`.
An administrator provisions this API-owned mode-0700 directory once. The writer
publishes one private JSON file per deletion UUID without overwriting an
existing entry, synchronizes file and directory before acknowledging success,
and accepts retries only when the canonical content matches. Missing or unsafe
directories and write failures fail closed; neither API startup nor tmpfiles
silently recreates a lost journal. The existing prepare/append/accept/complete
sequence and pending reconciler remain unchanged, as do HTTP and SQL contracts.

This file profile has no off-host copy, Object Lock, or separate encryption
key. The API can read its own receipts and its OS identity can alter its own
files; it does not protect against a compromised API or loss of the VPS. The
operator accepts that loss risk for the initial pilot. No automatic pruning or
backup job is enabled. Restoring a database and reopening access is unsupported
for this profile until a separately designed and verified recovery procedure
covers Supabase Auth and direct Data API access as well as FastAPI. An empty
replacement directory is not recovery evidence.

The default hosted backend remains `s3`, using a write-only credential with
SSE-KMS, versioning, and 45-day Compliance Object Lock. This is the separate
restore-capable profile; its 45-day journal retention and maximum 35-day backup
window do not authorize local-file pruning. Non-hosted development retains its
default in-memory journal unless `vps_file` is explicitly selected.

S3 backup recovery lists every retained journal object version through a separate
read/decrypt identity, rejects delete markers, version ambiguity, wrong KMS or
retention, and binds an exact recovery cutoff. The isolated replay tool alone
uses the non-login `mylifegraph_deletion_replayer` role; the API `service_role`
cannot execute replay. It re-applies each receipt, verifies absence from Auth,
profiles, every owner relation and Storage, then emits a content-bound,
identifier-free watermark before a restored target may open. Repository tests
exercise these contracts on PostgreSQL 15 and 17. PostgreSQL 16+ retains only
the unavoidable creator-to-role ADMIN membership with `SET` and `INHERIT`
disabled; every other incident membership is drift. No real pilot bucket,
remote deletion, or
encrypted snapshot restore/replay has yet produced release evidence.

The account-deletion migration also revokes application-role mutation of all
known CamelCase tables. Those tables have no canonical profile FK, so this
prevents an already-issued JWT from recreating legacy owner rows after Auth
deletion.

## Explicit Non-Claims

- The app does not claim that a repository migration is already applied to a
  remote Supabase project.
- Export is a bounded user-data portability feature, not a legal-compliance
  certification, a database backup/restore format, or a cross-table
  point-in-time snapshot. Concurrent updates or deletions can still be reflected
  between its table reads.
- A mobile share handoff cannot promise immediate erasure of plugin- or
  operating-system-managed protected cache copies. The app removes only its own
  dedicated temporary source best-effort.
- Account deletion is permanent and has no undo, retention recovery, or remote
  provider-calendar deletion behavior.
- The preparation budget is a transparent limit over confirmed Deadline
  Planner reservations, not a prediction of capacity, a complete calendar/free-
  time calculation, or authority to rewrite existing plans.
- Guest data has no synced account to export or delete. Guest Setup is not
  silently migrated into a later account.

## Verification Boundary

Standard tests cover strict models, owner derivation, ambiguous-operation
replay, exact nullable budget persistence/readback, five-minute bounds, direct
profile-write denial, shared owner locking, streamed export bounds/ownership/
keyset behavior, migration grants, Calendar/Deadline Planner/focus/legacy lock
ordering, planner product-row inclusion and ledger omission, full planner
cascade, legacy mutation freeze, Flutter contract parsing, recovery state,
theme persistence, and account-control widgets including 320-pixel/200-percent
text scaling. A live
deletion requires an intentionally disposable local account and must never be
performed as part of a non-destructive audit or against an unconfirmed remote
project.

The Flutter account parsers reuse framework-neutral strict primitives for
exact keys, string-keyed objects, aware timestamps, and integer bounds. Account
export table/count equality, ledger policy, byte/row ceilings, and typed account
errors remain feature-owned; this changes no V2 wire value or rejection.

The FastAPI route now obtains the application-lifespan-owned Supabase client
instead of constructing a transport per request. This changes only connection
reuse: bearer-derived ownership, streamed bounds, retry behavior, service-role
authority, and every account RPC contract above are unchanged.

The HTTP layer also depends only on account-service failures. Supabase/REST and
RPC-specific repository exceptions are translated inside `AccountService` to
not-found, conflict, outcome-unknown, unavailable, or export-too-large service
outcomes before the route maps them to status codes. This is a layering change
only; it does not broaden retries, expose provider detail, or alter any owner,
watermark, page, JSON, CAS, or deletion boundary.

The route delegates those service outcomes to typed, operation-specific
account problem translators. The established status codes, public details,
export headers, recent-authentication guard, and unexpected-error behavior are
unchanged.
