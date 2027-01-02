# Architecture

## Windows account and device boundaries

The Windows x64 client runs the shared Flutter UI, routers, repositories and
network clients as local AOT code. Account initializes the regular Supabase
and authenticated FastAPI paths. Guest has its own provider scope, no
Supabase client, no recovery state or automatic check-in import. Account
startup failure leaves Guest and App blocking available through explicit tabs.
Old WebView profiles stay untouched. Sign in once in the new client.

The SDK owns PKCE and stores the project-scoped session with Windows secure
storage. Google opens in the default browser. Confirmation and recovery links
also use a one-use path under `http://127.0.0.1:7357/windows/` on this PC.
Bind the exclusive listener before requesting a link and close after one
callback, cancellation or three minutes. The verifier stays in memory. An
isolated WebView2 helper handles the hosted Turnstile page for email only.
Passwords, account data and blocking commands never cross that boundary.

A native .NET helper under the Flutter process reads the existing device
rules through the Windows user profile. The private command pipe accepts
status, catalog and revision-checked save. Selected apps are minimized and
matching browser content is covered while the address bar and tabs remain
usable. The helper exits with Flutter. Rules stay local across updates.

The per-user launcher verifies a signed installation manifest before opening
the newest valid version. A separate worker checks the public GitHub
Windows release channel after startup. It verifies the version-bound setup
signature before staging another version for next launch. Web deployments,
Android APK updates and Windows updates have independent lifecycles.

## Optional Streak Push extension

The existing API lifespan/FCM path additionally reads Streak catch-up evidence.
The shared deadline helper is the same Today authority; reminders do not write
Capture, receipts, streak credit or Inbox entries. Service-only SQL due windows
plus the existing strict Capture parser feed owner-locked attempts and a fresh
pre-send check. The optional default-off setting is additive under android-push-v1;
no new HTTP route, external scheduler, client privilege or provider is introduced.
An updated migration/API/APK and explicit opt-in are required. Local tests do not
establish hosted state or physical delivery. See the Notification Delivery owner.

## Focus stopwatch extension

`focus-open-end-v1` is an explicit manual-only extension. Canonical Focus has
nullable planned_minutes only for that metadata contract; server-owned start,
terminal writes, actual time, owner isolation and retry authority remain in the
existing Focus seam. Timed and scheduled V2 rows retain their wire values. The
client requires authenticated capability before creating open-end rows and never
direct-writes a fallback. Updated client/backend/migration rollout is coordinated;
old clients reject null-duration rows. Today uses observed intervals, not invented
end reservations. Coach and learning retain actual time and optional ratings while
planned-duration evidence stays absent. Device protection uses an explicit
unbounded lease; Phone Lock remains independent and emergency access remains.
Android's optional chronometer counts up locally and cannot finish canonical Focus.
Actual migration/client/runtime delivery belongs in the current Verification
baseline; source alone remains insufficient evidence of live state.


Phone lock and Focus timer notifications are additive Android-local mechanisms.
Phone lock has independent private persisted authority, separate from synced Focus,
named plan OR rules and Discipline. Focus setup passes only a reviewed draft; its
canonical start precedes native activation. Local notification reconciliation uses
the recorded session ID/start/duration without creating any cloud fact. Native
expiry/recovery and notification taps cannot complete Focus or write analysis data.
No Supabase migration, FastAPI route, provider, push registration or credential
boundary changes. See [Focus Protection](android-focus-protection-v1-contract.md)
and [Notification Delivery](notification-delivery-v1-contract.md).

Check-in-only Insights correlations are an additive Flutter display projection
of existing consent-gated Skillset points, selected only with no rated-Focus
correlation points. Any rated-Focus evidence retains the prior calculation path.
There is no backend/schema, fingerprint, Planner or sleep-window mutation.

Insights early Overview observations are a pure Flutter projection of existing
consent-gated Skillset points. General guidance and seven-day descriptive summaries
do not modify backend correlations, fingerprints, learned planning, sleep-window
algorithms, stored captures or Cloud collection. Existing source/read-error and
analysis-disabled authority remains intact.

Planner's optional-duration Habit path composes the existing Habit application
writer at the composition layer; the Planner feature does not import another
feature's private data implementation. Owner changes invalidate its controller,
and pending exact retries bind one immutable draft to one UUID.
Operator Sol/Standard uses the same isolated Unix executor and durable budgets
as legacy operator Fast. Only the explicit model/tier allowlist expands; provider
ownership, tool permissions, secret isolation and local/BYOK paths do not change.

Optional context additions preserve authority boundaries: Morning reflection
stays in the Capture branch JSON rather than Evening/numeric projections;
consented Health Connect heart averages remain imported observations, excluded
from existing generic Snapshot event counts; phone summaries live only in a
backend-owned profile field consumed by owner-scoped Coach snapshots/export.
All mutations retain owner locks, revision/replay guards and bearer ownership.
New SQL must precede API/client rollout; local source does not prove deployment.

Strict unlock-wait visibility is enforced in the Android bridge and reset on
Activity pause/disposal/recreation as well as Flutter route/tab exits. Customize
uses the same native renderer as the blocking overlay; editor drafts do not
mutate saved plans until a revision-checked Save succeeds.

## Android release discovery

The isolated client-side [app updater](android-app-updates.md) reads public GitHub
release metadata without any account credentials. A small native bridge supplies
installed versionCode/name and signing-certificate digest. Notification history
is device-local; no Supabase/API/FCM state is involved. Explicit downloads open
the official APK externally; Android retains package-install authority.

## Isolated product website

`apps/website` is a standalone static EN/DE product site, deployed to a separate
Vercel project. Its four-tab tour uses only invented in-memory data; it has no
product API, authentication, database or Coach-provider connection. Only its
language and appearance preferences use local storage. Links open the existing app or GitHub
releases. Its CSP explicitly denies network connections and form submissions.
See [website ownership and workflow](../apps/website/README.md). Flutter hosting,
Cloud data authority and existing app routes are unchanged.

## Reversible editing additions

Client time projection uses the profile IANA zone for Morning Watch/manual
clocks, Today timed sources, Focus clock labels and Assignment Series inputs.
UTC instants remain the wire/persistence identity; formatting must not call
`toLocal()` after `profileDateTimeAt`. Capture serializes both Dart DateTime and
TZDateTime canonically to UTC. Manual wall-time ambiguity fails closed; imported
instants need no guessed offset. This changes no API, schema or write authority.

Capture leave protection is client-only; accepted device sleep values go through
the existing reviewed Morning Save, not an independent health-to-Capture writer.
Inbox history is an owner-filtered read. Restore shares the notification command
ledger. Completed Focus correction goes Flutter → authenticated FastAPI →
service-only correction RPC, updating the canonical elapsed interval under CAS
and owner-first locking. A private audit ledger retains the original interval
and exact retry result. Saved plan proposals remain immutable snapshots; current
credit reads use the corrected Focus row. Database/API rollout must precede use
of restore/correction; source alone is not deployment evidence.

Morning/Evening reminder extensions reuse the existing Android FCM worker and
push consent/revision/RPC boundary. Saved Capture presence is checked in Postgres
both at locked reservation and pre-dispatch; no new process, public port, LLM or
data source is introduced. The additive migration must precede the API and new
native receipt support. Manual seven-day Capture backfill uses existing
date-specific writes and projection invalidation, not another ingestion path.

For the complete service inventory and the local-versus-released change list,
start with the [development handoff](development-handoff.md). This architecture
describes supported repository boundaries. Last observed deployment identities
belong in [Verification](verification.md#current-verified-baseline), not in
undated claims that the packaged pilot is still uninstalled.

Insights Past comparisons are read-only client projections of existing Personal
Patterns evidence: adjacent date windows or weekday-aligned weeks. A validated
Morning `sleep_hours` observation is additive to the existing value map; no
schema, scheduling, correlation fingerprint, or write authority changes. Provider
selection refreshes cannot restore an earlier Coach capability budget; the client
also rejects capability/completion responses from a different explicit provider.

Gemini Coach model selection uses an optional, exact-allowlisted request header;
the selected 3.6/3.7/3.8 Flash identity flows through existing claim, replay and
response provenance. Its preference is device-local and contains no key. The
additive 3.7 SQL allowlist preserves existing authority and data. Standard Coach,
OpenAI, and Ultra Quick's default-model extraction remain unchanged.

Coach's additive `coach-language-v1` extension binds explicit German answer
selection to the request fingerprint; omitted selection preserves English and
historical replay hashes. Language changes trusted prompt/output-safety copy
only, not tools, quotas, owner authority, stored messages or table schemas.
The additive Coach language-completion migration aligns the existing locked
completion fingerprint check with German V4 claims, preserving English and
all owner/provenance/replay checks.
Ultra Quick's separate saved language preference changes its speaking guide;
both transcript languages use unchanged canonical Capture fields and final Save.

Presentation additions retain existing authorities: Planner Task completion
and cancellation reuse the owner-scoped Task command port; projection
invalidation refreshes retained Today command snapshots after in-flight writes.
Android per-app blocking rules and downloaded speech models remain device-local.
Local speech runs in a worker isolate without API credentials or network upload;
the explicit Server source keeps the existing authenticated speech sidecar.
No Supabase schema, FastAPI route or scheduling authority changes are involved.

Optional [Android push V1](notification-delivery-v1-contract.md) leaves Supabase
as Auth/data authority. The existing API process evaluates deterministic bounded
rules and reserves sends through private service-only SQL. FCM delivers generic
data-only notifications; native Android gates receipt on session/device identity,
permission and expiry. Explicit push consent is separate from foreground banners
and Health Connect. Sender credentials stay backend-only; neither Coach executor
nor Flutter receives them. No new public port, Firebase database or paid compute.

Optional [Health Connect V1](health-connect-v1-contract.md) adds Android-only
foreground reads of steps and sleep-session totals. Explicit account Cloud consent
and an active device binding precede the owner-locked backend command. Imported
`behavioral_events` stay source-tagged, never replace manual Capture, and are
already available to owner export and the read-only Coach snapshot. No other
analysis or delivery authority changes. See that owner for rollout limitations.

Skillset is an additive Capture-to-Insights path: optional versioned branch JSON
is validated by authenticated FastAPI and stored by the existing service-only
Capture RPC. The owner lock and old-client preservation protect existing data.
Personal Patterns adds bounded daily observations under its existing analysis
permission; previous correlations, fingerprints and Planner inputs do not change.
Flutter derives only the labelled Learning/Discipline window summaries. No new
database table, model service, scheduler or external provider is involved.

Coach V4 keeps BYOK secrets at the client/device and in one FastAPI request
only. FastAPI exports the authenticated owner's bounded SQLite snapshot,
executes `inspect_data`/`query_data` locally, and sends only bounded tool
results to OpenAI or Gemini. Cloud providers never receive the SQLite file or
`run_python`; private development Codex and the separately sandboxed pilot
executor retain the isolated Python tool. Supabase stores request provenance,
usage, and append-only operator dispatch accounting, never API keys or Codex
OAuth. The V4 response/history/capabilities contracts retain read compatibility
for persisted V1-V3 responses. The named current versions are
`coach-request-v4`, `coach-capabilities-v5`, `coach-history-v4`,
`coach-response-v4`, and `free-coach-agent-prompt-v5`.

Android Focus Protection V1 and named Blocking Plans V2 add device-local adapters below the existing
Flutter Focus presentation. Supabase remains the session authority; Flutter
reconciles confirmed session identity and timing through an injectable channel,
while native preferences, Accessibility, Alarm, Boot, and AutomaticZenRule
components own only device protection. The default app-blocking mode and all DND
follow the temporary Focus lease; optional named app/domain plans combine
weekly windows, timers, Always and usage budgets in separate native preferences.
Strict unlock checks, usage charts and customization remain device-local.
Customize embeds a read-only Android PlatformView sharing `BlockingScreenView`
with the app Accessibility overlay; the preview consumes passed appearance and
counters, never instantiating protection stores or recording attempts. The
service alone owns the finite monotonic app-return gate and immediate overlay
removal. Home retains a pending attempt, but essential system exits remain;
Strict must be disabled for native emergency release, including during an edit
window. These private view parameters add no backend/schema/wire-version change.
Website observation requires separate consent and exact known address-bar IDs;
the offline block page does not rewrite browser tabs or inspect page contents.
These features never generate Focus or Cloud records. See
`docs/android-focus-protection-v1-contract.md`.

This document describes the current repository shape. It intentionally
distinguishes implemented behavior from planned backend integration. For the
target backend flow, product agents, LLM cost controls, and next implementation
sequence, see `docs/backend-roadmap.md`.
The end-to-end delivery sequence for the first VPS-hosted pilot is separately
owned by `docs/vps-pilot-release-plan.md`. Its repository code and deployment
templates are implementation evidence only; they must not be read as evidence
that VPS identities, HTTPS, live OAuth/provider access, or public deployment
exist.

The current Setup-personalization boundary is defined in
`docs/setup-personalization-retirement-contract.md`. It supersedes older
descriptions of Setup Goals, focus areas, friction answers, coaching style, or
Setup-owned Reminder preferences.

## High-Level Shape

The optional [speech sidecar](../services/speech_service/README.md) is independent
of the API/Coach runtime: HTTPS forwards only its transcription path to loopback
8002. It delegates account admission to the existing generation-free API history
read, then runs a bounded disposable local Parakeet process. No database, new
credentials, Coach provider changes, or audio persistence are introduced.

```text
Flutter app <-> Supabase Auth/Postgres
Flutter app <-> FastAPI AI service
Flutter app <-> local mock data and guest storage
Android app <-> optional on-device speech / Health Connect / Focus Protection
Hosted Flutter -> same-origin Turnstile challenge -> Supabase Auth CAPTCHA
Supabase Auth <-> configured Google OAuth identity provider
Vercel -> hosted Flutter build (separate from the signed Android binary)
Flutter app -> Caddy HTTPS -> independent loopback speech sidecar
FastAPI push worker -> Firebase FCM -> consented Android device
FastAPI -> OpenAI/Gemini with one request-scoped user BYOK key
FastAPI -> local Codex CLI/OAuth (explicit Phase 10 development adapter only)
FastAPI -> peer-authenticated Unix socket -> dedicated pilot Coach executor
Pilot Coach executor -> pinned Codex CLI/OAuth + executor-only rootless Docker
FastAPI -> private VPS file deletion journal (explicit small-pilot profile)
FastAPI -> write-only KMS/Object-Lock deletion journal (default hosted profile)
S3 backup owner -> read/decrypt journal -> isolated restore/replay role
```

The Flutter app is the main product surface. Supabase is the intended auth and
persistence backend. The FastAPI service is an independent backend boundary
that currently serves authenticated Intake V1 and deterministic daily-briefing
workflows when backend Supabase settings are configured. It
also owns deterministic user-state snapshot aggregation plus the protected
scheduled preparation boundary for backend-generated daily state and briefings,
the bounded deterministic weekly-review boundary, and the optional bounded
read-only `.ics` import boundary.
It also owns the bounded authenticated Coach boundary. Only a deliberate
`POST /v1/coach/respond` or `/respond/stream` may invoke a configured provider;
capability, history, memory, Dashboard, capture, action, scheduler, and weekly-review
paths remain generation-free. OpenAI/Gemini BYOK adapters are implemented and
request-scoped but not yet hosted-release-verified. The same-user Codex
CLI/OAuth adapter remains development-only; the default-off hosted operator
path uses the separate executor. None of these provider paths creates a new
Flutter-to-Supabase authority.

### VPS Pilot Shape

The runtime below is packaged and has recorded pilot deployments. See the
current Verification baseline for the last observed release; repository source
alone does not prove its present status or that pending changes are installed.

Project access is prepared separately through `deploy/vps/ACCESS.md`. Personal
`mylifegraph-gregor` and `mylifegraph-matthias` logins and dedicated
`mylifegraph-agent` automation share only a non-authoritative workspace. Separate
`mylifegraph-deploy`, `mylifegraph-api`, `mylifegraph-coach`, and
`mylifegraph-build` identities own the technical roles. Existing host accounts
are not repurposed. This account-only stage grants no sudo or deployment
authority and does not promise VM-like host isolation.

A separately authorized [project-maintainer role](../deploy/vps/PROJECT_ADMIN.md)
lets Matthias edit/test a private VPS checkout, operate his own rootless Docker,
and use fixed privileged commands plus exact-file project configuration editing.
Runtime roles, root-owned helpers and immutable releases remain separate. This
entrusts him with application deployment and project secrets/data through code;
artifact hashes alone are not server-side proof of protected-main provenance.
Host administration and root-helper upgrades remain with `ops`. The role's
installation and device acceptance require live evidence in Verification.

The separate runtime foundation package (`deploy/vps/RUNTIME.md`) preserves
existing system Docker workloads and starts only the Coach's rootless user
daemon. Its root-owned user-manager cgroup bounds the daemon and all descendant
container scopes together. Caddy and application units are prepared but remain
stopped until their configuration and release gates pass. This packaging does
not change HTTP contracts, provider selection, or data authority.

The accepted pilot direction keeps Flutter Web on Vercel and Auth/Postgres in
hosted Supabase while placing FastAPI behind Caddy and HTTPS on a VPS. Public
self-registration remains available without an invitation or user allowlist,
with a versioned 18-or-older self-attestation and no date-of-birth storage.
Confirmation is optional in the current small-pilot configuration; this does
not change the stated adult audience. Participants may use their own real data;
a separate synthetic-only staging project and fail-closed scenario generator must never write fixtures to
the real-data pilot project. Vercel Web builds bind the application identity to
the exact provider-supplied Git commit: Production must be protected `main`
with `main-<SHA>`, while Preview must remain staging with `preview-<SHA>`.
Preview selects the staging Supabase host from `STAGING_SUPABASE_PROJECT_REF`
rather than inheriting Production `SUPABASE_URL`, and binds `APP_PUBLIC_ORIGIN`
to the Vercel preview hostname.
Annotated tags separately bind immutable Android, VPS, and release-manifest
artifacts; they are not prerequisites for an ordinary protected-`main` Web
deployment. The build passes only an explicit public-value allowlist to
Flutter, never backend or provider secrets.
The additional automatic protected-main APK is a signed testing artifact,
not the fully attested tagged candidate. It preserves the Pilot data endpoints
and shares the protected app-signing identity and first-parent-count versionCode
sequence with tagged Android builds. It neither publishes nor installs itself.
OpenAI/Gemini BYOK remains request-scoped. The implemented shared operator
Codex mode is an explicit provider choice with its own quota, concurrency,
disclosure, and kill switch, never a failure fallback. Hosted Codex uses a
narrow Unix-socket executor under a separate UID: FastAPI keeps Supabase/app
secrets and cannot read Codex OAuth or the rootless container socket, while the
executor receives neither application secrets nor arbitrary commands. The
Codex adapter uses hash-bound model metadata and explicit tool configuration,
not feature flags alone, to remove built-in mutation/search capabilities. Its
three MCP data tools remain the only supported data operations; Codex's visible
resource helpers gain no file authority because the sole server rejects those
methods. Reported unauthorized tool events still fail closed.
The
repository also contains Caddy, `systemd`, release/rollback, permission,
monitoring, signed-APK, and encrypted-backup automation; none is target-host or
public acceptance evidence.

The team does not yet own the required public domain. The target uses an
independently controlled root domain for `app.<domain>`, `api.<domain>`, and a
transactional-mail sender subdomain, while Supabase keeps its default
project-ref `*.supabase.co` endpoints. The paid Supabase Custom Domain is not
part of the pilot. The stable public API hostname is intended to hide whether
FastAPI currently runs on the VPS or later moves to Render. Exact
implementation work, privileged host boundaries, release policy, operating
budget, capacity assumptions, and go/no-go gates live only in
`docs/vps-pilot-release-plan.md` until their owning contracts are changed.

The authorized 2026-08-26 assignment makes the previously inspected
`oscrunlndfrecjilojja` project the real-data pilot candidate and the pristine
`kvdunemnuqcvbhrlfnsh` project staging. The assignment is not deployment
evidence: the staging migration/bootstrap and both environments' final Auth,
key, redirect, isolation, and release checks remain open.
The repository configuration now accepts current Supabase publishable and
backend secret keys, with current values winning during a bounded legacy-key
rotation. Hosted Flutter and FastAPI bind exact `staging`/`pilot` environments
to their separately configured project refs; pilot requires current keys and
rejects the staging URL or equal refs. PostgreSQL policies and grants continue
to name database role `service_role`. No remote key rotation or public
deployment follows from the project assignment.

The repository implements the participation seam with a separately configured
confirmation requirement. When required, hosted Flutter shows
`pilot-participation-notice-v1` before account creation/OAuth and persists no
pre-auth choice. Only an immediately authenticated email signup may record that
same-session choice; confirmation-link and OAuth returns route an unaccepted
account to a dedicated gate before Setup or product routes. Optional mode keeps
the privacy link, omits this prerequisite, and offers unconfirmed authenticated
users a voluntary Settings action on the existing confirmation page. Submission
still requires an explicit checkbox; leaving the page or a failed write does
not block app use.
`POST /v1/account/pilot-participation` derives the owner from
the verified bearer and calls the service-role-only
`accept_pilot_participation_v1` RPC. The canonical `profiles` row owns the exact
notice version and backend timestamp; Auth metadata is not authority and no
birth date exists. Hosted FastAPI dependencies require that pair before product
service composition only when `PILOT_PARTICIPATION_REQUIRED=true`, while account
export and deletion retain a raw-verified-principal escape path. Staging Flutter also wraps every route with
the persistent `Staging · Test data` identity. These are source boundaries, not
evidence that the migration or clients are deployed remotely.

The database-side `pilot-participation-gate-v1` independently composes
restrictive authenticated RLS with existing owner policies. It is default-off
locally, exact-project-bound when enabled, and missing/corrupt state fails
closed. With participation required, this prevents a public Supabase publishable
key from bypassing the Flutter/FastAPI gate. The current small pilot explicitly
sets `PILOT_PARTICIPATION_REQUIRED=false` in client and API configuration;
missing acceptance does not block authenticated product use and no record is
automatically created. Backend and generic Dart defaults stay `true`; hosted
Flutter defines default to optional for pilot and required for staging, with an
explicit boolean override. Readiness attests the existing singleton as enabled
with exact project/notice when required, or disabled with null bindings when
optional; a mismatch is unhealthy. This changes no schema, RPC, bearer/owner
authority, CAPTCHA, HTTPS, project/key identity, hosted guest restriction,
pending-deletion guard or migration attestation.
A release crossing the database migration boundary is fix-forward unless
every public client and API have first been withdrawn; an older service-role
runtime cannot be treated as a safe automatic rollback target.

That planned topology separates cheap process liveness, sanitized FastAPI/
Supabase core readiness, and authenticated Coach-provider capability. Codex
login, executor, or analysis-image failure must not make the rest of FastAPI
appear dead.

## Mobile App

The Flutter app uses feature-first clean architecture:

- `core` contains config, bootstrap, routing, network clients, Supabase access,
  the IANA timezone resolver, theme, and reusable widgets.
- `features/*/domain` contains entities and repository contracts.
- `features/*/data` contains mock data sources, Supabase data sources, and
  repository implementations.
- `features/*/application` contains orchestration that should not live in
  widgets.
- `features/*/presentation` contains pages, widgets, and providers that are
  private to that feature.
- `composition` contains app-level wiring whose dependency knowledge cannot
  belong to one feature without coupling that feature to its consumers.

Large feature pages keep orchestration in the page state and move cohesive
presentation units into feature-owned widget modules. Planner follows this
boundary explicitly: `planner_page.dart` owns Riverpod/navigation/mutation
coordination, `planner_sections.dart` owns read-only overview sections, and
`planner_dialogs.dart` owns draft collection and preview dialogs. Those widget
modules depend only on Planner/domain and shared presentation contracts; they
do not read providers or perform writes.

Cross-feature Riverpod factories, shared shell actions, and UI adapters that
combine two feature-owned contracts live in `composition`. This includes Auth,
profile-date, Capture, Dashboard, Deadline, Weekly Review, Notification,
Habit-action, projection-refresh, and Today-command wiring. The guest Dashboard
snapshot adapter combines the Quick Action store with the Dashboard projection
there, while `DashboardRepositoryImpl` depends only on a snapshot-loader
function. Auth likewise receives a guest-capture migration callback instead of
importing Quick Action data sources.

Reusable optional-help behavior lives in `core/widgets/AppInfoDisclosure`.
Today and Daily Capture keep thin feature adapters only where existing header
composition or stable keys require them; other features consume the core
primitive directly. This shares motion, semantics, and target sizing without
creating cross-feature presentation imports.

An executable source guard rejects every new import from one feature into
another feature's `data` or `presentation` directory. Its one current exact
exception is the explicitly embedded Focus-reflection sheet in Evening
Capture. The entry carries a rationale and the guard fails if it becomes stale.
Cross-feature domain values and narrow application ports remain allowed; app
composition may know concrete implementations. No barrel layer or
dependency-injection framework is used.

`ApiClient` is the Flutter HTTP exception boundary. It translates Dio timeout,
connection, cancellation, response, and unknown failures into the small
framework-neutral `ApiFailure` value while retaining only the status code and
optional contract response data needed by a feature. Feature application,
domain, and presentation layers do not import Dio. They keep their own
conflict, stale-state, exact-retry, reload, and student-facing message rules;
the Coach data boundary additionally converts transport evidence into its
typed `CoachRemoteException`. Dio stream and cancellation types remain limited
to `core/network` and Coach data implementations owning SSE and dictation.
The dictation UI owns recording and account/lifecycle guards, and receives a
framework-neutral cancellable request. Binary uploads use the same `ApiClient`
failure mapping and keep audio in memory without logging it. Upload options
disable native redirects; the existing browser adapter does not enforce that
option, so this is not a cross-platform redirect-denial guarantee. The configured
speech endpoint must remain canonical.

Hosted FastAPI runs behind Caddy with one Uvicorn worker and a bounded
route-class admission controller. It limits IP traffic before Auth, applies a
second owner bucket only after Supabase token verification, bounds readiness,
read, mutation, and Coach concurrency separately, and pre-reads mutation bodies
under a 32-KiB Coach/1-MiB general cap so chunked transfer cannot bypass the
limit. The controller never treats an unverified token claim as authority and
does not cap registrations or replace durable Postgres Coach budgets.

Deadline Plan root identity owns the immutable Exam/Assignment kind across
Flutter edit/deep-link state and FastAPI proposal validation; revisions may not
override it. Scheduled Focus similarly treats each backend start context as
the authority for its source target and remaining duration. Flutter validates
that transient selection before enabling Start, while Supabase remains the
authority for actual timestamps, immutable source provenance, and derived
credit.

State management is Riverpod. Navigation is GoRouter. When the development
Coach surface gate is enabled, the shell navigation maps to Today, Insights,
central Quick actions, Planner, and Coach. Today, Insights, Quick actions,
Planner, Coach, and Settings share one top action group: an optional
page-specific action comes first, an unread local Coach result comes second,
then Inbox and Settings. Settings is pushed from that control instead of
occupying a redundant shell destination, so Back returns to the originating
main page. Settings omits its own redundant Settings control and retains Back.
Settings-owned routes do not select an unrelated shell item. When the Coach
surface gate is off, its destination is omitted rather than replaced by
Settings. Stored Inbox is reached from the shared main-page header;
`/alerts` remains a compatible route. Auth, Setup, Capture, and other sub-routes do not inherit
the main-page action group.
One immutable Shell destination descriptor list owns each destination's label,
path, active nested paths, desktop/mobile icon variants, emphasis, and Coach
capability requirement. Desktop, mobile, and large-text compact navigation all
derive from that list; GoRouter route declarations remain explicit in the app
router.
In-page calls to action push GoRouter history. Shell destinations, auth
redirects, and completed flows replace it. `AppPage` owns the shared top-left
back control: it pops actual history and otherwise uses an explicit
feature-level fallback for direct deep links. A primary shell page opened by
shell navigation has no meaningless back affordance. Multi-step full-page
Capture flows consume Back internally before leaving their route; dialogs and
bottom sheets retain their own close actions.
Guest/demo sessions receive one persistent `Local demo` banner. The canned
Coach preview and direct Supabase message writer have been replaced by a typed
FastAPI Coach surface at `/coach`; `/more` aliases that route. Guest/mock renders
honest local unavailability and makes no Coach HTTP call.
`/deep-work` now serves the real linked focus lifecycle only when synced
execution is available; guest/demo sessions redirect to Quick Action.

Cross-feature cache effects after durable Flutter writes are composed through
one direct `ProjectionRefreshCoordinator`. A caller names the domain impact,
such as Daily Capture, Habit outcome/definition, Focus, Deadline Plan, Planner,
Setup, timezone, or preparation-budget change. Only the composition provider
maps that impact to Daily Snapshot refresh and Riverpod read-projection
invalidation. This is synchronous application orchestration, not a broadcast
event bus. The screen that owns Today or Planner still owns its controlled
reload and stale-after-mutation state; guest Capture invalidates local reads
without calling the backend.

`DeadlinePlanController` owns the single Deadline impact callback for every
proven confirm/complete/cancel result, including exact retry; previews emit no
impact. Composition adds a profile date only when the returned plan has a
managed Task, and widgets do not repeat the refresh. Evening Capture similarly
captures the coordinator before opening a Focus-reflection sheet and invokes it
inside successful save/delete callbacks, so route disposal cannot suppress the
Full-week invalidation. Both paths treat refresh as best effort after durable
success.

Today Task/Habit writes are owned by the feature-local
`TodayCommandController` in `features/dashboard/application`. It depends only
on narrow Task/Habit command ports, the Dashboard repository contract, and the
typed projection-refresh callbacks. App composition adapts the concrete
Supabase sources to those ports. `dashboard_page.dart` retains dialogs,
navigation, Undo presentation, and student-facing messages, but it neither
constructs nor invokes a Supabase Task/Habit source. The former unreachable
inline Task editor and its inert edit/cancel/postpone callback chain were
removed; Task creation and editing continue through Planner. In-flight identity
locks, optimistic
status/outcome overlays, committed-versus-unconfirmed results, the single
post-write Today reload, and stale/reload-only state are independently testable
outside the widget. Composition captures the application-level coordinator for
each accepted command future. If the auto-disposed Today controller leaves the
route before a durable write completes, shared Snapshot refresh and foreign
read invalidation still finish; only controller-owned state and Today reload
are skipped.

Dashboard presentation is split by product responsibility rather than by an
arbitrary line limit. `TodayOverviewSections` owns capture streak, progress,
agenda, and the independently loaded latest-check-in inset;
`TodayTaskSections` and `TodayHabitSection` own their typed display state and
action callbacks; `DashboardSupportingSections` owns the direct
capability-gated Weekly Review navigation entry plus the independently lazy
current profile-local Full Week accordion. The former Recommendation and
Decision Feedback sections/providers are retired. The Full Week provider is
watched only while its accordion is open.
`_DashboardHome` composes those section APIs instead of forwarding
each leaf callback and optimistic collection independently. Shared visual
primitives contain no feature command or data access. The feature-neutral
`AppScheduleDayCard` is shared by Planner's rolling seven-day agenda and
Today's calendar-week projection.

The Coach controller is app-scoped and bound to the currently eligible profile,
not to the lifetime of the Coach route. Its draft, retry request identity, and
active SSE subscription therefore survive shell navigation. Profile change,
logout, Coach-gate loss, or app-container teardown rebuilds/disposes that
boundary, clears its local draft/result notice, and cancels any active response.
A separate in-memory, profile/request-bound `completed|failed` notice drives
the shared headers and never calls the Coach API. A successful notice is read
only when the end marker after the latest reply and uncertainty is fully inside
the Coach scroll viewport. A failure is read at its error/retry marker or when
a subsequent retry starts. Opening Coach, seeing an older turn, or closing the
floating notice does not acknowledge it.

## Runtime Configuration

An explicit Windows Cloud-account development launcher may use the existing
Pilot Supabase account and fixed HTTPS API through a loopback-only laptop proxy.
This is transport only: no new identity authority, public endpoint, CORS policy,
provider fallback, or backend permission. The default development/hosted launchers
are unchanged. See the personal Cloud-account mode in `docs/local-dev.md` for
its real-data boundary, Google-login prerequisite and rollback.

The mobile app reads Dart defines through `AppConfig.fromEnvironment()`:

- `APP_ENV`
- `USE_MOCK_DATA`
- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`
- `SUPABASE_ANON_KEY`
- `STAGING_SUPABASE_PROJECT_REF`
- `PILOT_SUPABASE_PROJECT_REF`
- `AI_SERVICE_BASE_URL`
- `COACH_SURFACE_ENABLED`

Supabase is initialized only when the URL and one compatible client key are
non-empty. A current publishable key wins over a simultaneously retained legacy
anon JWT. Hosted environments additionally require the exact project-ref/URL
binding; pilot requires the current key. Without client configuration, the app
can still run through local guest mode and mock data.

## Data Source Selection

Source selection is explicit rather than a recovery fallback:

1. Read app config, authenticated session, and Supabase availability from
   Riverpod providers.
2. Use local/mock data only when `USE_MOCK_DATA=true` or the current session is
   explicitly guest/demo.
3. Use Supabase/FastAPI sources for authenticated real accounts.
4. Treat missing real configuration, missing auth, invalid responses, and
   network failures as recoverable errors. Do not substitute personalized-looking
   mock content. A successful empty response remains a separate valid state.

Dashboard, Insights, and the Inbox follow this source
boundary. `AppSurfaceCapabilities` also uses it to hide Supabase-only task,
habit, and focus commands from local guests and to validate route capabilities.
Calendar import follows the same rule: a real authenticated account uses the
FastAPI-backed integration source, while guest/mock renders an honest local
state and makes no calendar API call.
Coach follows it too: `COACH_SURFACE_ENABLED` controls whether navigation is
shown and whether `/coach` remains accessible. It is fail-closed in every
release build and for `APP_ENV=staging|pilot|production` unless the exact value
`true` is supplied. When the surface is enabled, a static real-account capability permits
backend access while the authenticated backend capability independently reports
`disabled|unavailable|ready` and controls sending. Provider outage does not hide
persisted history or memory controls.

The global offline banner observes network transport only. It does not claim
that Supabase or FastAPI is reachable, and synced writes are not queued for
later delivery. Guest/demo persistence can continue locally on the current
device; failed synced forms retain their own draft/retry behavior.

`USE_MOCK_DATA=true` wins over the presence of a Supabase client, access token,
or authenticated profile. Setup, canonical check-in, Dashboard, Insights, and
the Inbox stay on their local/demo sources,
and synced execution plus snapshot actions remain unavailable. This prevents a
partly real, partly demo session during local exploration. Auth boot also skips
remote profile reads/creation and guest check-in migration in this mode, then
overlays the locally applied Setup name and completion state so reload remains
local and consistent.

Canonical daily capture selects its store from the authenticated session.
Guest/demo sessions merge one typed local daily entry through
`shared_preferences`; real sessions write one complete branch through
`daily-capture-write-v1`. FastAPI derives the owner, and the owner-locked
`apply_daily_capture_branch_v1` RPC performs branch-local CAS, replay
fingerprinting, daily-row merge, and quick-check-in event projection in one
transaction. Flutter has no direct Daily Log or Behavioral Event write
authority. Other remote-only writes still show an in-app message when Supabase
is not configured.

## Canonical Daily Capture

Ultra Quick Check-in is an additive draft path, not a new Capture writer.
`POST /v1/daily-capture/draft` reuses Coach provider transport, durable quotas
and bounded admission with an extraction-only prompt/minimal empty snapshot.
It returns evidence-backed explicit fields; only the original reviewed form
and final Capture command can persist them. Transcript/proposal stay in memory,
with only private redacted quota bookkeeping retained, not chat messages.
Composition reuses the existing recorder without cross-feature private imports.

Separately confirmed Quick Notes use service-only owner-scoped RPCs to write
source-tagged `behavioral_events` with text but no numeric value. Their private
retry/deletion identities prevent duplicate/recreated notes. Normal Snapshot
loads exclude this source before the row bound and aggregation excludes it as
defense in depth. Coach snapshots and Account Export retain optional note
context; check-ins, streaks, learning and scheduling remain unchanged.


`/quick-mood-check-in` is the Evening Shutdown implementation, and the legacy
`/daily-check-in` route redirects to it. `/morning-calibration` is a separate,
short Morning Calibration instead of another full daily form.

The current `daily-capture-v5` contract is:

- Typed `EveningShutdownDraft` and `MorningCalibrationDraft` values have stable
  capture ids through retry. `DailyCaptureEntry` is the one same-day aggregate.
- Evening is a three-page flow. Mood, energy, stress intensity, one local
  planned sleep start, and one `300..720` minute target on a 15-minute grid are
  required. The first visible target is 480 minutes; later forms prefill the
  newest valid Evening V4/V5 plan.
  Stress source and controllability appear and become required together only
  at stress `5..10`; each source description is behind a separate accessible
  info control that does not change selection. Reflection and a specific
  blocker are optional and omitted when blank. Tomorrow priority is retired
  from the form and new writes, while a value on an existing branch is
  preserved. Primary and additional friction choices are retired. V2/V3
  captures remain readable, but their friction keys are ignored.
  A V5 merge preserves an untouched older opposite branch with its explicit
  branch version and `compatibility: true`; editing that branch upgrades it and
  requires its V5 fields. Complete V4 writes remain accepted during rollout but
  cannot downgrade a V5 container. New captures do not write the retired
  `gentle_tomorrow` field, while old capture objects containing it remain
  readable. The form no longer asks the user to estimate a focus band:
  completed `focus_sessions` are the source of measured focus time.
- Morning requires aware estimated sleep-start/wake instants, their exact
  derived whole-minute duration and compatible sleep hours, the target used for
  that night, an independent whole-number `1..10` `sleep_quality` estimate,
  current energy. The Flutter form keeps these in one local draft across two
  pages: Sleep at 50 percent, then Check-in at 100 percent. Sleep validity alone
  gates `Next`; `Back` preserves both pages, and only the final save invokes the
  existing branch write. A failed save remains on Check-in with the complete
  draft and retry identity. V5 rejects the retired `day_shape` field. The
  interval is ordered, minute-aligned, and at most 16 hours. It is labelled as
  an estimated duration, does not repeat Evening questions, and explicitly
  states that it does not generate recommendations or create or change a plan.
  Three Morning explanations and the two Evening sleep-plan explanations use
  independent initially closed inline information controls; existing Evening
  context and stress-source help remain separate.
  Older V2–V4 Morning objects, including historical Day Shape, remain readable;
  Day Shape is neither displayed nor evaluated, and editing
  that Morning capture requires an explicit value before it can be saved.
- Same-day merge replaces only the submitted `metadata.captures.evening` or
  `.morning` object, preserving the other capture and unrelated metadata.
  Numeric compatibility projects mood and stress from Evening, sleep from
  Morning, and energy from Morning when present or Evening otherwise.
- Guest saves use a versioned V5 daily JSON object and remain readable on
  return. Legacy V1/V2/V3 guest JSON remains readable and is upgraded only
  through the same branch-compatible merge. During best-effort account
  migration, complete V4 branches are normalized to strict V5 before writing;
  incomplete V2/V3 branches are not completed with guessed sleep data, and
  local guest data is removed only after every branch save succeeds.
- Authenticated saves call
  `PUT /v1/daily-capture/{entry_date}/{morning|evening}` with the last-read
  identity of the branch being changed. Morning and Evening merge
  independently; same-branch version drift is `409`, and exact request replay
  does not write twice.
- The Capture RPC rebuilds the daily row and only `source = quick_check_in`
  events in the same transaction. Other Behavioral Events remain untouched.
  Authenticated callers keep owner reads but no direct DML on either table.
- Planned/estimated raw clocks remain only in Daily Log metadata. The
  compatible `sleep_hours` column and Sleep event contain the derived duration;
  event metadata, Daily State, recommendations, notifications, and Coach do not
  receive raw clocks or sleep-target provenance.
- The upsert clears legacy placeholder-only steps, activity, screen-time, focus,
  nutrition, and day-focus values because the canonical form does not collect
  them. It never converts a subjective focus answer into invented
  `focus_minutes`.
- Optional notes remain check-in context. They are not promoted to durable
  `memory_entries`, tasks, recommendations, schedule rows, or notification copy.
- A failed write keeps the draft and exposes retry; an in-flight save ignores a
  second submit. Successful real-account writes refresh the daily snapshot for
  the capture's explicit local `target_date` best-effort; guest/mock writes do
  not call Supabase or FastAPI.

Flutter resolves account-local calendar dates through one
`ProfileLocalDateSource`. It converts one captured instant with the
authenticated profile's IANA timezone and fails closed for an invalid account
timezone. Guest and no-account flows deliberately retain device-local dates.
Daily Capture identity, standalone Habit writes, Focus `entry_date`, Weekly
Review application refresh, and managed Preparation refresh use that boundary;
real timestamps remain independent UTC instants.
The inline Today handlers continue to use the exact `local_date` returned by
the Today projection.

The cross-feature write-authority, timezone/DST, observation-ordering, and
durable-mutation reload rules are defined together in
`docs/stabilization-consistency-contract.md`.

## Dashboard Source Contract

`DashboardSnapshot` carries an explicit `localDemo` or `account` origin, load
time, nullable latest check-in, true check-in streak, task rows, and schedule
entries. The Supabase mapper preserves stored mood, energy, sleep duration,
sleep quality, stress, focus, steps, activity, and screen-time values exactly
and reads only persisted Evening/Morning flags, focus band, and stress context
from metadata. Historical `day_shape` values are ignored.
The guest mapper uses the same merged daily object. The UI shows only fields
that exist and labels the latest row by its real date; missing values do not
become zero, a mode, or a derived readiness score.

The former wellness/optimization/recovery score, fake steps, derived sleep,
invented screen time, hydration estimate, and schedule activity bars are
removed. Tasks retain their own description, deadline, priority, status, and
optional estimate; retired recommendation reasons are not copied into unrelated
task descriptions. Authenticated users can execute typed task commands from the
existing task section. The primary Today area now reads the strict owner-scoped
`today-overview-v2` contract through `GET /v1/today/overview-v2`; the V1 route
remains available for existing clients and its focused contract tests. It may
be removed only after an explicit API support decision establishes that no
supported client still depends on it; Flutter's exclusive V2 use is not by
itself sufficient evidence. FastAPI captures
one UTC instant, resolves the profile-local date, and isolates check-in, task,
habit, recurring Setup, confirmed Preparation, current imported Calendar, and
actual Focus reads. Normal load is GET-only and never generates or adjusts a
briefing or generic Recommendation.

Today leads with a strict both-capture streak and transparent dynamic progress,
then renders `Today at a glance` as a vertical agenda. Planner Task blocks,
Habit slots, and fixed commitments extend Setup/Preparation/Calendar/Focus
without adding block-level completion or duplicate target counts. All-day
events precede timed entries; overlaps remain separate. Selected Tasks and
Habits reuse the existing Phase 3 handlers for inline completion, skip, undo,
and Focus. Deadline Planner-managed tasks stay outside Today progress and
redirect to their owning Preparation plan. A counted-source failure makes progress explicitly
unavailable while unaffected agenda/sections remain usable. Actionable agenda
rows route by exact identity: scheduled Preparation/Planner Task blocks load
`GET /v1/focus/start-context/{source_kind}/{block_id}`, active Focus opens its
timer, and terminal Focus
loads its exact reflection. V2 Focus lifecycle writes use FastAPI service-only
RPCs and retain an optional immutable planned-source row. The authenticated
`GET /v1/focus/capabilities` read permits mixed-version fallback only for
manual V1 lifecycle writes after a definitive missing-route response; scheduled
or already persisted V2 sessions never downgrade. All daily and learning
projections continue to consume actual Focus timestamps. The latest saved
check-in is independently owner/date bounded and displayed in the streak card.
Weekly Review is a direct capability-gated navigation entry. The current
Monday-through-Sunday week is the sole initially collapsed supporting section
and loads its projection only when opened. Full week is the bearer-scoped
`today-week-agenda-v1` FastAPI
read, not a direct Flutter Supabase/Deadline merge. It returns seven
server-projected profile-local dates and independent freshness for Setup,
Preparation, Calendar, actual Focus, Planner Tasks, materialized Habit slots,
and fixed commitments. Preparation editors retain the workload summary for
the account budget; Planner and Today have no standalone workload card. The exact
rules live in
`docs/today-overview-v1-contract.md`.

## Planner V1 Mutations And Overview V2

Planner is the authenticated planning home for Tasks, Habits, exam/assignment
Preparation, and one-off or weekly fixed commitments. Flutter uses a strict
FastAPI controller/data boundary; guest/demo is a zero-call locked surface.
Task/Habit proposals are immutable previews and create or update their target
atomically only on confirmation. Existing targets remain unscheduled until the
user deliberately supplies the missing values and proposes a revision.
The asynchronous Planner service only loads the overview inputs; a pure
feature-local builder owns the seven-day, preparation, unscheduled/history, and
attention projection. Proposal persistence crosses the repository boundary as
one validated `PlannerProposalWrite`, so target identity, revision, Task
blocks, and Habit slots cannot drift as independent dictionaries.

The Planner service translates a Deadline projection conflict into its existing
HTTP `409` conflict boundary before returning through the route, including
shared Today/Planner reads. This adds no fallback or partial-success payload.

The atomic read cutover is `planner-overview-v2`; mutation envelopes remain
`planner-v1`. The pure builder projects all active Habits separately from open
unscheduled Tasks, plus authoritative current snapshots for every open
non-Preparation Task, and filters Deadline-managed Tasks out of both Task
projections. The full Task snapshot is a read seam for explicitly reviewed
replans, including scheduled Tasks; it is not a second visible Task list.
All pending creates and updates remain action-plan previews; creates are never
invented persisted targets. Every open Task without positive active minutes is
represented exactly once under `unscheduled_tasks` with shared reason
precedence, and every persisted Task or Habit plan resolves to a
lifecycle-correct current or historical snapshot. Historical Tasks and
inactive Habits accept only released/cancelled plans. Pending creates are
target-less only in the exact draft/current-zero/latest-proposed-create shape;
only a cancelled current-zero plan whose latest revision remains inside the SQL
`1..500` bound, with neither active nor pending revision or attention, may remain
as a create-cancel tombstone without a target. A released former active plan is
instead `unscheduled` with `target_released` and requires its historical target.
Required plan-linked history entries
precede deterministic repository order within the 1,000-row bound. Positive
active blocks/slots, not revision
presence, determine whether a Task or Habit is scheduled. FastAPI and Flutter
both fail closed when target keys or these cross-projection relations disagree.
Pending staleness is derived from the current target, Calendar, timezone, and
Study facts for its exact revision; long-lived plan reasons do not migrate onto
a later proposal. Flutter records a proposal attempt before submission under
its exact request identity. Ambiguous reload/retry reconciles only that binding
against an exact plan, revision, operation, and target payload match; it does
not search unrelated retained drafts. Exact retry returns the original request
identity with an explicit outcome classification. Repeated ambiguity retains
that binding; conflict removes only its identity-owned source replacement;
deterministic non-conflict failure retains the exact source draft. Confirmation
uses the same identity guard so it cannot erase a newer replacement.

Today and Planner reads share a request-local, concurrency-bounded context.
Today V2 reuses one captured instant plus the profile timezone, active Habits,
and Deadline projection across its Today V1 and Planner branches, and reuses
Habit logs when scheduled Planner Habits extend the Today selection. Planner
loads only its inactive-Habit complement and feature-specific sources. The
context is settled after the response and never survives as an application
cache. Existing owner predicates, row limits, source-failure isolation, and
V1/V2 response shapes remain unchanged.

The shared availability service composes Setup commitments, manual commitments,
active Planner reservations, active Preparation blocks, the current instant,
profile timezone/energy window, and optionally consented current `.ics` busy
time. Deadline Planner delegates its slot calculation to the same component and
reads the same Planner calendar preference. The database owner lock and
service-role RPCs recheck target version, current import, and every competing
reservation at confirmation. Fixed commitments are authoritative: conflicts
become attention facts and never trigger automatic movement. V2 identifies
each current conflict as Setup, fixed commitment, or Calendar; Calendar facts
participate only while their planning import is current. Preparation attention
uses the same origins and includes exact active/pending unplaced minutes and
timezone staleness. The attention scan generates candidates on at most 366
profile-local reservation days; previous and next spill anchors are read-only
support for cross-midnight overlap checks and expand authoritative
materialization to at most 368 days.

Setup is the primary timetable input. A recurring Setup commitment may have
inclusive optional `valid_from`/`valid_until` semester bounds in its owned
metadata; undated and older rows remain unbounded. Planner surfaces an honest
readiness warning before automatic planning when it cannot see a weekly Setup
block, an active future manual commitment, or explicitly consented imported busy
time. Calendar import remains an optional Settings integration and is not an
onboarding prerequisite.

Optional Study Setup composes with this availability boundary without widening
it. A Planner Task uses the configured focus/recovery rhythm only after the
student explicitly enables `Use study rhythm`; Habits never do. Focus minutes
retain the existing planned-minute and budget arithmetic, while the full
recovery interval is unavailable for overlapping reservations. A changed Study
revision makes a pending rhythm-bound preview stale and marks an active
rhythm-bound plan for review, but never moves it.

The additive forced-RLS schema and exact routes are specified in
`docs/planner-v1-contract.md`; the Study extension is specified in
`docs/study-setup-v1-contract.md`.

Persisted `daily-briefing-v2` rows remain deterministic backend inputs for the
scheduler and current state preparation. V2 contains no Recommendation IDs or
Decision Feedback ranking/provenance. The Today UI has no generic
Recommendation or Feedback surface, and Flutter has no direct
`/v1/briefings/*` repository or provider: Today V2 is its read authority and
deliberate briefing generation remains backend-owned. A local guest dashboard
derives only its real locally saved capture state and
otherwise shows honest empty sections; it does not call FastAPI/Supabase or
invent a personalized briefing, task, habit, or schedule.

Authenticated real accounts can open `/weekly-review` from Dashboard or a
strict `review_plan` action. Flutter reads the latest completed profile-local
ISO week without generation, preserves `not_ready`, missing, current, stale,
and error truth, and generates or refreshes only after an explicit control next
to the facts. Weekly Review V3 is observational and accepts only
`proposals=[]`; P7 erased pre-cutover rows instead of carrying proposal arrays
forward. No Goal counter exists. Guest/mock sessions never call the
weekly-review API.

Goal retirement is a one-time database repair, not a read-path side effect.
The immutable first removal migration drops the obsolete table and advances the
runtime contracts; additive migration
`20260804192406_harden_goal_removal_dependencies.sql` then takes the connected
history tables in alphabetical `SHARE ROW EXCLUSIVE` order with a five-second
timeout, builds temporary dependency sets, sanitizes only authoritative JSON,
deletes invalid derived rows, and tombstones only structurally implicated or
V1 full-snapshot Coach turns. Clean Weekly Reviews are never updated by the
follow-up, and append-only usage/audit rows remain. All helpers disappear before
commit; no generic JSON constraint or runtime mutation authority is introduced.

Insights has separate source boundaries. Stored `ai_insights` notes remain an
owner-scoped Supabase read, and guest/demo exploration uses labelled local
fixtures. For a real account, however, `Personal study pattern` and the
profile-local correlation points come only from the read-only
`GET /v1/insights/personal-patterns` FastAPI contract. Flutter no longer
reconstructs planned workload or Habit history from current rows. It analyzes
the returned measured Focus/reflection, preceding valid sleep, and eligible
Morning-energy points over the bounded 7/14/30/90-day views. Missing metrics
stay absent. This exploration uses no LLM and has no Planner authority; only the
separately gated Planner-ready preference in the backend response may influence
a deliberate new preview.
The exact existing response version remains `personal-patterns-v1`.

The separate `GET /v1/insights/sleep-recommendation` route computes
`sleep-recommendation-v1` from the same bounded repository but has its own
service, response model, provider, and UI load/error state. It joins valid
profile-local Morning episodes with only later terminal and rated Focus
sessions, aggregates multiple sessions to one daily observation, and compares
recurring sleep windows only after 30 eligible days. Morning facts use the exact
closed-open `captured_at` 90-day boundary with a valid observed `updated_at`;
sleep start may predate the lower edge. Candidate grouping keeps same-day and
following-local-day wakes separate and returns `wake_day_offset=0|1`. It is
recomputed on read and never persists or applies a result. When analysis
consent is off, history loading is skipped; guest/demo mode does not call the
route. Invalid profile timezones use the bounded route error. Its card appears
below Personal Study Pattern and cannot make that existing surface fail.

## Phase 3 Executable Actions

Phase 3 keeps simple user-owned mutations in typed Flutter/Supabase boundaries:

- `TaskSupabaseDataSource` resolves the authenticated user, scopes every read and
  update by both user and object id, and supports idempotent UUID-keyed create,
  edit, complete, postpone, cancel, restore, and immediate undo. Failed creates
  retain their draft/request id for retry. Every update, including edit,
  lifecycle transitions, restore, and undo, chooses a mutation timestamp and
  reconciles a lost committed response only when an exact owner-scoped
  timestamp/requested-field readback matches; concurrent divergence remains an
  error. Terminal actions are confirmed or expose undo.
- Habit V1 stores `daily`, selected ISO weekdays, or `weekly_target` cadence in
  bounded `habits.metadata` while retaining compatible `frequency`/`target`
  columns. Manual habits have active/paused/archived lifecycle. Today Habits
  persists exactly one explicit `completed` or `skipped` row per local date and
  deletes it for undo; open and missed opportunities remain derived. Setup-owned
  definitions/lifecycle stay in Settings Setup, but active rows share the daily
  outcome path. Manual edit/pause/archive/restore uses exact mutation readback
  after response loss. Outcome/undo captures its local target date before the
  write, proves the exact row or absence after response loss, and refreshes the
  same date. Paginated reads load all habits plus outcomes beginning 370
  calendar days before today. Manual creation persists local `started_on`, and
  date-component arithmetic keeps scheduled opportunities stable across DST
  boundaries. Account dates use the shared profile-local boundary; guest-only
  state uses the device calendar explicitly.
- `/deep-work` is a real focus-session screen for authenticated real accounts.
  It starts at most one active session, optionally links one owned open task or
  active habit, measures whole elapsed minutes at finish/abandon, and never
  completes the linked object automatically. Finish/abandon use exact terminal
  readback after a committed response loss. Target validation locks the chosen
  task/habit row. Terminal rows reject every update, including `updated_at`, and
  `ON DELETE RESTRICT` target FKs preserve their historical linkage. The UI
  reconstructs countdown, progress, and end time from persisted state after a
  reload, offers the latest/custom duration, and only after five completed
  sessions may show a reviewable median-duration suggestion. It infers no local
  time-of-day preference and changes no setting automatically. A new session's
  `metadata.entry_date` comes from its captured start instant in the
  authenticated profile timezone.

FastAPI validates the strict, ranking-independent `executable-action-v1`
envelope for persisted briefings, including kind/command/target linkage,
bounded metadata, exact dates, and unsupported-field rejection. Flutter retains
that version as a named constant for compatible Focus metadata. Its unconsumed
general parser and former briefing dispatcher have been removed. Current Today
Task, Habit, Focus, Capture, and Weekly Review controls use their owning typed
controllers and routes directly. Weekly Review navigation retains its synced
capability boundary and never generates or mutates. Phase 3 defines executable targets but does not select a primary action,
persist a briefing, redesign Dashboard as Today, generate recommendations during
normal writes, or call an LLM. The full contract is in
`docs/phase-3-executable-actions-contract.md`.

## Deadline Planner V1

Exam Plan Health adds the shared named `exam-plan-health-v1` read boundary.
FastAPI derives the owner from the bearer principal and calls one stable
service-role-only `get_exam_plan_health_snapshot_v1` RPC for an owner-filtered,
untruncated point-in-time source snapshot. A pure service computes shared
capacity and the GET/preview envelopes; no Health table, notification, request
ledger, or read-side write exists. The preview POST is a query with unsaved
Exam editor values, not a command. New previews omit persistence identity;
unconfirmed persisted drafts use the same identity-free new-plan simulation,
while active replans bind `plan_id` plus `base_revision` to the owner-filtered
active Exam and its current/latest revision relationship before simulation.
The snapshot carries ordered completed Focus facts with immutable block
provenance so future reservation credit matches Deadline detail. Flutter owns a separate guarded repository
and provider consumed by Preparation, Planner, and Today; Guest/mock returns
before repository or transport construction. Calendar data participates only
when the current account-owned Planner Calendar preference is enabled and its
current import covers the complete interval; saved revision values continue to
describe already confirmed blocks but do not override replan capacity.
The shared availability layer resolves a previous-local-day recurring anchor
only to project an overnight overlap into the first candidate day; invalid DST
occurrences fail closed and the anchor is never offered as capacity.

Atomic Exam balancing adds the shared named `multi-exam-plan-v1` command/read
boundary without changing `deadline-plan-v1`. Flutter sends an explicit active
Exam id plus its expected latest revision. FastAPI loads one owner-locked,
untruncated 366-day context, performs exact retain/supplement, target-only, then
minimal-cardinality collider search, and persists only genuinely changed
children. One child uses the existing single-plan proposal seam; two to eight
children use one private batch whose confirm is all-or-none. Public single-plan
proposal/replan, confirm, complete, and cancel mutations reject a linked child
while its batch is pending. No preview confirms, moves, notifies, or writes to
an external calendar.

The database keeps the batch, revision, item, child-link, and append-only
request-identity structures in `private`. They are derived orchestration
metadata behind service-role-only, fixed-search-path RPCs rather than new public
owner content. Proposal, confirm, and cancel acquire the common owner advisory
lock before request and sorted row locks. A canonical context digest covers the
current timezone/Study/budget/Calendar/Deadline/Focus/occupancy facts; proposal
stores a post-proposal confirmation digest and confirm compares it under that
same lock. A second digest binds the backend learned-timing pilot flag, locked
learning preferences, and active Exam timing provenance. Exact request
fingerprints replay a still-pending result; replaying an original proposal after
its result became terminal yields a defined stable conflict. Stale confirm
fails closed, and cancel may discard only staged children even when stale.
The public mutation wrappers delegate only to ungranted inner chains after
their child guard. Legacy direct Profile, Schedule, Focus, Learning Preference,
Task, and Habit writers acquire the same owner lock from fixed-search-path,
ungranted `BEFORE` triggers; the Task/Habit triggers run before their
reservation-release `AFTER` triggers. RPC-owned context writers already use
the same ordering.
Existing Deadline revisions and blocks remain exported/snapshotted user
content. `account-export-v6` and `personal-snapshot-v3` omit the private batch
orchestration metadata as well as the retired Recommendation and Decision
Feedback tables.

`deadline-plan-v1` is a separate authenticated FastAPI workflow for explicit
exam and assignment preparation. `/preparation-plans` asks the user for their
own `30..30000` minute total estimate plus bounded session/per-plan-daily
preferences. Direct Planner Exam and Assignment actions pass a fixed kind and
never repeat the classification. The surface's general action asks once and
dispatches Exam to the single-plan editor or Assignment to the finite weekly
series editor; a direct-entry query kind is not ambient page state after that
opening. New plans submit zero prior credit and expose no prior-work controls;
legacy non-zero credit remains a silent progress input.
The surface shows
the deterministic ordered energy windows and latest-manual-import boundary.
New Exam proposals default to a 120-minute daily cap and preserve the existing
spread-first allocation. New Assignment and Assignment Series proposals
default to 360 minutes and exhaust each earliest suitable profile-local date
before advancing. The backend derives that internal allocation policy from the
immutable plan kind and covers it in the planning fingerprint; request
identity, public V1 JSON, and repository/RPC write shapes remain unchanged.
Existing, retained, or manually edited daily caps remain authoritative.
`POST /v1/deadline-plans/proposals` persists an immutable
proposed revision with at most 120 deterministic dated blocks; it cannot replace
the active revision until the user confirms it. The first confirmation creates
one stable managed Phase 3 task with the plan id, and later confirmations retain
that identity. The planning window is at most 366 profile-local calendar days;
proposal concurrency follows the latest persisted revision while completion and
cancellation require the current active revision.
The Deadline service passes one validated `DeadlineProposalWrite` to its
repository rather than parallel proposal/block dictionaries. The read-only
Exam-Week calculation lives in a pure builder with no repository or service
access; the service retains only bounded input loading and error mapping.

`assignment-series-v1` is an additive orchestration layer over that same
Deadline planning calculation. A strict bearer-owned FastAPI service generates
`2..20` weekly occurrences from one profile-local wall-clock deadline and a
shared template, constructs a validated independent Deadline proposal for each,
and crosses one repository boundary. Service-role-only Postgres RPCs atomically
persist and confirm the series revision together with all occurrence plan
revisions. Each occurrence retains its own plan and managed Task identity.
Future-wide edits retain past/completed plans and replace future deviations;
future cancellation has the same owner-lock and all-or-nothing boundary. The
series tables are owner-readable forced-RLS projections, while their request
ledger and every write remain backend-only.

The managed task is not generically editable. Task mutation/editor paths detect
its planner source and route back to `/preparation-plans`; only planner confirm,
complete, and cancel may update its bounded projection, with terminal plan/task
state committed atomically. Phase 3 focus may still target it while it is open.

Completed focus sessions linked to that task after activation contribute their
measured minutes to derived progress. They never complete a block, task, or plan
automatically. A proposal starts from a manual deadline or one imported event
the user explicitly selected; calendar availability is a separate per-plan
boolean and is valid only for a connected, non-deleted source with a current
import. Imported content stays read-only, and normal GET, calendar import,
Dashboard, scheduler, and focus completion paths never generate a proposal.
The full contract is in `docs/deadline-planner-v1-contract.md`.

When the optional Study focus rhythm exists, every new Deadline Planner
proposal uses it. Normal blocks have the exact focus duration, only the final
remainder may be shorter, and each block reserves the complete recovery period
without counting it as preparation or progress. The proposal freezes the Study
revision and confirmation rejects changed settings; existing active revisions
are never rewritten. Assignment clustering changes only the order in which
dates are consumed: recovery continues to occupy availability without consuming
the per-plan or account-wide active-minute caps.

An optional nullable account-wide preparation budget lives on `profiles` and is
set only through a bearer-derived FastAPI account route plus service-role-only
RPC. Proposal generation deducts active blocks from other plans on every
profile-local date while retaining each revision's own daily cap. Budget writes
and plan mutations share the owner advisory lock; a database trigger rechecks
aggregate candidate-date minutes during proposed-to-active confirmation. A
changed budget can therefore reject confirmation without mutating the staged or
active revision. Existing active blocks are never silently moved when the
setting changes.

The side-effect-free `preparation-workload-v1` read projects seven consecutive
profile-local dates. Preparation editors use it to read the account budget.
It reports active confirmed preparation
reservations and merged weekly `schedule_items` duration as separate facts. It
deliberately excludes proposed blocks, imported busy rows, live provider state,
task estimates, and Focus history. The recurring facts describe weekly Setup
commitments, not total free time. Today's
separate lazy `today-week-agenda-v1` read projects the containing
Monday-to-Sunday calendar week. Its service makes one bounded, owner-filtered
read per source family for Setup, Preparation, current Calendar import, actual
Focus sessions, Planner Tasks, Habit slots/outcomes, and fixed commitments; it
does not call either workload endpoint, Planner Overview, or the bounded
Deadline list feed. Profile/timezone failure is route-wide, while every other
source has an independent `current|unavailable` state. The wire owns local
dates and wall-clock strings so Flutter never substitutes device timezone.
Both projections and block allocation remain deterministic/no-LLM.

`GET /v1/deadline-plans/exam-week-outlook` adds a separate read-only
`exam-week-outlook-v1` projection. An active exam with remaining work activates
`exam_week` at 0..7 local days, `watch` at 8..14, or `overdue`; assignments
within the horizon consume capacity but never activate it. The service reuses
the same Availability engine without storing simulated blocks, includes every
confirmed competing reservation in range, and compares normal capacity with a
hypothetical recurring busy interval from the newest valid Evening V4 plan.
The Planner-only card opens existing review/replan routes and cannot create or
confirm a preview. See `docs/exam-week-outlook-v1-contract.md`.

The compatible `preparation-workload-detail-v1` read remains available, but no
current Flutter surface requests or displays it. It accepts only a date in the
current profile-local seven-day window and aggregates active blocks by their
owner-scoped plan id. The response exposes only plan title, date-reserved
minutes, and block count, with exact sum/budget invariants; it does not return
block times or calendar content. Neither workload GET route has mutation or
LLM authority. Preparation review navigation opens the existing plan, while replanning pushes
`/planner/replan?plan_id=<uuid>` and isolates that selected plan's existing
preview/confirmation workflow.

## Authentication

The current auth modes are:

- Local guest session through `shared_preferences`.
- Supabase email/password auth.
- Supabase Google OAuth.

Hosted email sign-in, sign-up, reset, and confirmation resend first acquire one
fresh Cloudflare Turnstile token. Web uses an exact-origin popup; Android uses a
navigation-constrained WebView with the cookie/storage behavior required by
Turnstile. The public site key may reach Flutter, while the secret is configured
only in Supabase. Timeout, cancellation, origin/action/nonce mismatch, and
missing/expired challenge state fail closed. Google remains its independent
OAuth flow. Repository code does not prove a real widget, Supabase provider
setting, allowed hostname, or physical-device challenge.

Guest sessions can complete onboarding locally. If a user later authenticates
with a real, non-demo Supabase account while `USE_MOCK_DATA=false`, canonical
guest check-ins are migrated best-effort into Supabase by the auth repository.
Guest Setup is intentionally not migrated: it remains local, while the real
account loads or creates its own authenticated backend Setup. Mock mode and
authenticated demo identities instead retain the local Setup across reload and
perform no remote profile/data bootstrap.

## First-Run And Setup Contract

Setup is one typed contract across first completion, re-entry, and review:

- Typical weekday and best energy window are the only required answers; display
  name is optional. Routines, fixed commitments, and Study Setup are progressive
  optional detail. Focus areas, friction points, coaching style, Reminder
  preference, and free-form context are retired. A compatibility normalizer
  strips supported retired keys before validation, comparison, and persistence;
  `responses.goals` is rejected rather than accepted. Weekly commitments may use optional inclusive
  semester dates and can be duplicated for another weekday. The legacy
  calendar-intent field remains a payload-compatibility value but is no longer
  presented in onboarding.
- Focus rhythm/start ritual and current/next semester planning are separate
  collapsed optional sections. Enabling Focus initializes 45 minutes plus 10
  minutes recovery and neutral preparation suggestions. New commitments may
  copy the current semester dates for review; existing commitments are never
  changed by later semester edits.
- Guest/demo sessions read and write the typed setup locally. Authenticated
  real-mode sessions read `GET /v1/intake/setup` and save through
  `POST /v1/intake/complete`; there is no direct Supabase fallback that can mark
  an incomplete backend intake as finished.
- New synced profiles retain the neutral database default `UTC`, but the first
  successful Setup save requires an explicit `Keep UTC` or `Review in Settings`
  choice. Editing an existing Setup and guest Setup do not add that prompt.
- The Setup read returns the newest `intake-v1` row. A newest `pending` row is
  exposed with its request id so the client can freeze edits and retry that exact
  operation; otherwise the read returns the latest applied revision.
- A stable `request_id` makes a retry the same operation. `base_revision`
  provides optimistic edit concurrency, while persisted intake revisions move
  from `pending` to `applied`.
- `profiles.setup_revision` is a monotonic projection guard. Profile completion
  and optional display-name projection update only for a newer applied revision,
  so stale workers cannot overwrite a newer Setup projection.
- After the pending revision is claimed, FastAPI calls one service-role-only
  database RPC. A transaction-scoped per-user advisory lock serializes workers;
  Setup-owned Habit/schedule/study/energy-memory reconciliation, the canonical
  onboarding snapshot, applied intake state, and profile projection either
  commit together or roll back together. The RPC has no Goal parameter; Setup
  never changes or touches the user's Reminder settings.
- Activated habits, schedule items, and the best-energy memory receive
  deterministic UUIDv5 record ids plus server-authored setup ownership metadata.
  Reconciliation converges to the submitted applied revision without creating
  or mutating Goals. The only legacy schedule exception deletes the exact unmarked
  onboarding placeholder `Math`, `Room 204`, Monday `08:15`-`09:45`; other
  manual and unmarked onboarding rows remain preserved.
- A named routine stays only in the intake response as a candidate. It becomes
  an active `habits` row only after explicit daily/weekly cadence confirmation.
- Settings links to the real Setup surface. Re-entry is prefilled and exposes
  loading, retryable error, edit, habit pause/archive, and fixed commitment
  removal behavior.
- Setup-owned habits are edited, paused, or archived only through this Settings
  Setup surface. Active Setup habits remain visible for completion, intentional
  skip, and undo in Today Habits; generic Habit Management lists only
  non-Setup-managed habits.
- Client-side and HTTP 4xx rejection keeps the draft editable; 409 additionally
  recommends reloading server state. A timeout, 5xx, transport failure, or
  invalid success envelope leaves persistence uncertain, so the submitted draft
  is locked for exact unchanged retry or explicit reload.

## Study Setup V1

The optional `responses.study_setup` Intake member is projected only from the
canonical applied Setup revision. `study_setup_profiles` is a forced-RLS,
owner-readable, backend-written projection; omitting Study Setup in a newer
confirmed revision removes it instead of inventing defaults. The same atomic
Intake RPC reconciles this row together with every existing Setup projection.

Focus start reads the projection directly for its default duration, ordered
active preparation items, and recovery duration. Checklist choices are
ephemeral. Recovery minutes are copied into the existing Focus metadata and a
completed session may start one skippable device-local countdown; there is no
recovery history table.

Planner derives profile-local open/overdue course-selection attention from the
next-semester window. That fact links to Settings Setup and does not create a
Task, Today item, Calendar row, or Notification. Exact shapes, planning
staleness, export/deletion authority, and non-claims live in
`docs/study-setup-v1-contract.md`.

## Supabase

Supabase owns the planned production auth, PostgreSQL persistence, and RLS
surface. The canonical application schema is now snake_case and centered on:

- `profiles` for public user profile, role, provider, timezone, onboarding
  state, and the monotonic Setup projection revision.
- `daily_logs` for one daily summary row per user/date.
- `behavioral_events` for granular AI signal history.
- `tasks`, `schedule_items`, `notifications`, and `coach_messages` for the
  current product workflows.
- `memory_entries`, `ai_insights`, and `skillset_profiles` for learned context
  and output. The generic `recommendations` table is retired.
- `habits`, `habit_logs`, and `focus_sessions` for executable
  habit-outcome and focus workflows.
- `intake_responses` and `user_state_snapshots` for revisioned typed Setup
  history and compact backend-owned user state.
- `study_setup_profiles` for the optional current applied focus/semester Setup
  projection; authenticated owners read it and only the Intake backend writes.
- `daily_briefings` for one persisted deterministic decision per user/local
  date; authenticated users may read their row, while FastAPI owns writes.
- `weekly_reviews` for one backend-owned deterministic completed-ISO-week
  review per user/period; authenticated owners may read but only FastAPI writes.
- `calendar_connections`, `calendar_imports`, and `calendar_events` for one
  explicitly consented `.ics` source, immutable retry identities, and the
  current whitelisted read-only local event copy. A backend-only
  `calendar_request_identities` registry prevents request reinterpretation
  across owners and operations without retaining content fingerprints. These
  tables remain separate from app-authored `schedule_items`.
- `coach_requests` for message-free pending claims, retry/lease state, bounded
  validated response/provenance, and deletion tombstones;
  `coach_usage_events` for retained append-only per-request outcomes/counters;
  and `coach_memory_selections` for explicit owner-scoped Coach use without
  rewriting `memory_entries`. Completed turns use exactly one bounded user and
  assistant `coach_messages` pair linked to the request.
- `deadline_plans`, `deadline_plan_revisions`, and `deadline_plan_blocks` for
  owner-scoped lifecycle, immutable proposal/activation history, and dated app-
  owned reservations; `deadline_plan_request_identities` is the backend-only
  global anti-replay ledger. These rows never become provider-calendar writes
  or recurring `schedule_items`.
- `planner_preferences`, `planner_action_plans`,
  `planner_action_plan_revisions`, `planner_task_blocks`,
  `planner_habit_slots`, and `planner_commitments` for the central staged
  planning surface; `planner_request_identities` is its backend-only replay
  ledger.

Legacy CamelCase tables such as `"User"`, `"DailyLog"`, and `"Task"` may still
exist in older remote projects. The canonical migration copies data from those
tables when present, but new Flutter code should target the snake_case tables.

Local database operations have a separate safety boundary. Normal verification,
stack start, and E2E may inspect migration history or apply explicitly reviewed
pending migrations, but they cannot delegate reset authority. Full backups are
published only after a restore succeeds in a physically separate, RAM-only
Postgres container. The normal verifier and browser E2E runner capture raw
stack-start output in a mode-`0600` temporary file, emit one stable success
marker, and expose only a bounded sanitized tail on failure before
trap-cleanup; logging backpressure cannot change database authority or conceal
the CLI failure. The running target and any explicitly requested isolated
compatibility lane share one allowlist for the exact official ECR and GHCR
Supabase Postgres namespaces; other registries and namespaces remain rejected.
Fresh CI explicitly fetches both pinned compatibility-lane images before the
gate; the normal stack's separate PG17 image cannot satisfy either exact pin.
An exceptional
normal-local reset requires exact project/container/database validation, a
content-bound preview token, an
automatic restore-verified backup, a second unchanged-target check, and the
dedicated wrapper's `db reset --local` call. Transition fixtures and concurrent
lock tests likewise run in a separate Postgres process with no normal Supabase
volume. Expected lock-timeout, role-guard, Coach-limit, archive-entry, and
source-scan classification use the runner's baseline text tools and do not
depend on optional `rg`; another database in the normal cluster is not an
isolation boundary.
These repository controls grant no remote authority.

See `docs/supabase-current-state.md` for the exact current schema caveat and
`docs/local-database-safety.md` for backup, reset, recovery, physical isolation,
external approval, and coherent rollback rules.

## FastAPI AI Service

The AI service lives in `services/ai_service`.

Current responsibilities:

- Serve `/v1/health`.
- Serve authenticated Setup read at `GET /v1/intake/setup` and Intake V1
  completion/edit at `POST /v1/intake/complete`.
- Keep the retired generic Recommendation and Decision Feedback paths absent
  from route composition while preserving the independent authenticated
  `sleep-recommendation-v1` Insights route.
- Serve authenticated deterministic snapshot refresh at
  `/v1/snapshots/generate`.
- Serve scheduler-triggered deterministic daily preparation at
  `/v1/scheduled/daily-refresh` with a backend-only scheduled refresh token.
- Serve authenticated retry-safe stored-Inbox lifecycle at
  `POST /v1/notifications/{notification_id}/actions`; owner-scoped
  read/unread/dismiss mutations use one service-role-only RPC and never imply
  notification generation or delivery.
- Serve bearer-derived notification settings and foreground acknowledgement.
  The protected daily refresh may request deterministic generation; its
  database boundary revalidates explicit consent, timezone/local date, quiet
  hours, category, daily cap, and dedupe under the owner lock.
- Serve read-only latest/explicit weekly-review GETs plus deliberate
  `POST /v1/weekly-reviews/generate` under `weekly-review-v3`.
- Serve authenticated calendar connection/read endpoints plus deliberate file
  import, disconnect, and imported-data deletion under `calendar-import-v2`.
  The service parses bounded caller-selected UTF-8 `.ics` text; it does not
  fetch arbitrary URLs, hold provider credentials, or write to a calendar.
  Only `planning_status=current` is eligible read-only Planner busy time.
- Serve read-only deadline-plan GETs plus deliberate proposal, confirm,
  complete, and cancel commands under `deadline-plan-v1`. The service uses the
  stored profile timezone and deterministic availability inputs, holds the
  active revision until explicit confirm, creates the managed task only during
  first confirm, enforces the 366-day horizon and current-import availability,
  owns every later managed-task/terminal projection, and never calls an LLM or
  notification/provider API.
- Serve authenticated `coach-capabilities-v5`, message-only
  `coach-request-v4`, `coach-response-v4`, `coach-history-v4`, and the
  `started|activity|completed|failed` streaming route. The non-streaming respond
  route remains a compatibility wrapper and accepts old V1-V3 requests.
- Claim one retry-safe free question, create a fresh owner-only SQLite snapshot,
  run deterministic safety, and invoke the selected read-only provider. Cloud
  BYOK exposes inspect/query only; local and operator Codex additionally expose
  the isolated Python tool. Operator admission uses a one-use executor
  reservation before the owner claim, then records the durable UTC-day dispatch
  immediately before the socket execute. FastAPI atomically persists the answer with
  backend-derived evidence, bounded trace, provider/tier truth, and retained
  usage. Fixed-mode V1 and free-agent V2/V3 history remain readable;
  failed/deleted requests remain terminal, and history deletion does not free
  budget.
- Keep the retired generic Recommendation/Feedback paths absent while
  preserving the independent Sleep Recommendation Insights route.
- Verify bearer tokens through an isolated auth verifier when Supabase backend
  settings are configured.
- Claim revisioned structured intake responses, then call the service-role-only
  `apply_intake_v1_setup_revision` RPC. Its per-user advisory transaction lock
  atomically reconciles cadence-confirmed habits, schedule items, Study Setup,
  and the best-energy memory; upserts the compact
  `setup:intake-v1` onboarding snapshot; marks the intake applied; and advances
  the profile projection only from its canonical stored response. It does not
  change notification preferences.
- Create or refresh compact `daily` and `weekly` `user_state_snapshots` from
  recent `daily_logs`, `behavioral_events`, `tasks`, `habits`, explicit
  `habit_logs`, `focus_sessions`, `schedule_items`, and `memory_entries` without
  reading full history.
- Parse the strict `executable-action-v1` envelope so persisted
  briefings cannot return unknown commands, mismatched target kinds, nested
  metadata, or unsafe routes. `GET /v1/briefings/today` reads that decision and
  deliberate `POST /v1/briefings/generate` ranks or refreshes it.
- Add `summary.daily_state` and `signals.daily_state` under the current
  `explainable-daily-state-v3` contract. The parser trusts V2/V3/V4/V5 capture
  metadata only after strict identity, branch-compatibility, type, enum, numeric,
  timestamp, sleep-interval, and projection checks, ignores all friction keys,
  and sanitizes readable V1 state. Legacy numeric fallback applies only when no
  structured capture marker exists.
- Compute Daily State from a fixed seven-day lookback independent of the
  requested statistics window. Evening on the target date or previous date is
  current; Morning is current only on the target date. Quality is explicit as
  `missing`, `partial`, `current`, or `stale`.
- Classify `push`, `steady`, `recover`, or `plan` with recovery safeguards before
  planning or push rules. `push` requires an active Task. Persist machine-stable
  non-friction risks/reasons, field-level evidence, deterministic provenance,
  and no learned-baseline claim. Very low
  current sleep quality may select recovery despite sufficient duration;
  moderately low quality prevents `push`. Capture free text is excluded from
  summary, signals, and snapshot metadata.
  Historical Daily State V1/V2 remains readable, but V3 omits Day Shape,
  `constrained_capacity`, and the former Day-Shape gate for `push`.
- Load capture metadata with daily rows and events. Event queries use a broadened
  UTC read window, then prefer the explicit local `metadata.entry_date` during
  in-memory filtering and fall back to `occurred_at` for legacy events.
- Do not generate generic Recommendations during Setup completion, Dashboard
  reads, or scheduled preparation. The generic feed and refresh endpoint are
  retired; Sleep Recommendation remains owned by Insights.
- Support a bounded scheduler-triggered preparation pass that finds onboarded
  non-guest profiles, pins one local date per profile from one UTC run instant,
  and prepares deterministic daily snapshots plus persisted briefings. Current
  pairs are write-free; missing prerequisites and stale briefings converge on
  their existing daily identities. Retired recommendation scheduler fields are
  rejected rather than accepted as compatibility input.

FastAPI owns one pooled `httpx.AsyncClient` for Supabase Auth and REST during
its application lifespan. One typed `ApplicationComposition` builds the
repository/service graph over that shared `SupabaseRestClient` and reuses the
same Snapshot, Briefing, Weekly Review, Learning, learned-
timing, Deadline, Planner, Today, Scheduled, Notification, Account, and Coach
collaborators where their contracts overlap. Router modules retain explicit
FastAPI endpoints and delegate service-failure mapping to feature-owned,
typed `app/api/problems` translators. Operation-specific catch sets preserve
each route's existing public status, detail, headers, and unexpected-error
behavior; request-shape and security checks remain at their owning route or
dependency. Asynchronous dependency functions only select a typed service from
that graph and construct no repository or transport. Tests override those
dependency function objects rather than named `app.state` service fields.
Shutdown closes the pool exactly once. Missing
backend Supabase configuration creates neither a pool nor a graph and retains
the existing fail-closed unauthorized/service-unavailable behavior. Repository
protocols and direct unit-level service/repository injection remain unchanged;
the graph is application-lifespan scoped, not a process-global service
locator.

FastAPI routes and their feature-owned problem translators depend only on
service-level errors and models; repository exception types do not cross into
`app/api`. Daily Capture V4/V5 compatibility parsing and current-write
validation share the framework-neutral
`app/contracts/daily_capture_v4.py` boundary, so repositories and deterministic
read builders do not import a service module. Planner and Deadline orchestration
likewise remain in `planner_service.py` and `deadline_plan_service.py`, while
their deterministic projection/availability builders live in
`planner_builder.py` and `deadline_plan_builder.py`. The development-only local
Codex adapter separates process limits/termination (`bounded_process.py`) and
strict event validation (`codex_events.py`) from provider command composition.

Flutter has no generic Recommendation or Decision Feedback domain, provider,
repository, refresh control, or Today section. Real and guest/mock sessions
therefore make zero calls to the retired paths. Current Today Overview actions
come from owner-scoped Today data and invoke the existing Task, Habit, Focus,
capture, and Weekly Review flows directly. The independent Insights Sleep
Recommendation and ordinary Coach answers retain their separate contracts.

Snapshot refresh is a deliberate authenticated backend action through
`POST /v1/snapshots/generate`. The request can select `daily` or `weekly`
scope and an optional target date, but the backend always derives `user_id` from
the verified bearer token. If a snapshot already exists for the same
`user_id`, `scope`, and `period_key`, the backend updates it instead of
inserting another row. The existing `snapshot-aggregator-v1` source marker stays
stable; metadata records `daily_state_contract_version` and the fixed state
lookback separately from `window_days`. Top-level `summary.risk_flags` aliases
the current Daily State codes; the older statistics-window flags remain under
`summary.window_risk_flags`. `recommended_next_focus` is derived recovery-first
from Daily Mode rather than letting overdue work override recovery.
Phase 3 adds `summary.habits.outcome_counts`,
`summary.focus_sessions`, matching signal counts/status counts, and bounded
evidence references. These action facts are additive inputs for briefing
selection. The repository paginates habit-log and focus-session windows in stable
1,000-row pages, so server response caps cannot silently truncate counts or
minutes. Tests require `summary.daily_state` and `signals.daily_state` to remain
byte-for-byte equivalent when action rows are added or removed.

Flutter triggers the `daily` snapshot refresh best-effort after successful or
exactly reconciled Supabase-backed Evening/Morning, task, habit, and focus
writes. Capture calls send their explicit local entry date. Habit outcome/undo
captures and refreshes one stable target date. New focus rows persist their
local start `metadata.entry_date`; start/finish/abandon refresh that date. The
migration backfills missing legacy dates from the UTC calendar date of
`started_at`, which Flutter and FastAPI also use for invalid/missing metadata.
FastAPI applies the same rule after widening its focus UTC read window, so a new
session ending after midnight remains on its explicit local start day. The
trigger is guarded by runtime config, Supabase configuration, a real session,
and an access token. Guest/mock/missing-token paths and AI-service failures do
not block or roll back the original write.

Scheduled preparation is backend-only. `POST /v1/scheduled/daily-refresh`
requires `X-Scheduled-Refresh-Token` and captures one aware UTC instant for the
run. The service-role repository lists only onboarded non-guest profiles and
derives each profile's `briefing_date` with its IANA timezone. A request may
optionally supply `target_date` as an explicit backfill override.

Selection compares the exact local-date snapshot with the briefing's source
snapshot id and generation time. A missing snapshot is generated once; an
existing snapshot is reused when only its briefing is missing; a stale briefing
is updated against the exact snapshot; and an already-current pair performs no
write. Unique `(user_id, scope, period_key)` and `(user_id, briefing_date)`
identities make retries converge. A token holder may narrow an operational retry
with at most 20 `profile_ids`; those ids are still intersected with eligible
profiles and never bypass onboarding or guest exclusion. Per-user results expose
the local date, selection reason, snapshot/briefing ids and statuses, and a
sanitized failing stage (`profile_date`, `snapshot`, or `briefing`). One user's
failure does not stop the rest of the bounded batch. The strict request rejects
retired recommendation scheduler fields.

Snapshot and briefing preparation never call an LLM. This endpoint is not a
Flutter or browser runtime endpoint, and normal Dashboard load remains GET-only.
There is no deployed cron for this Daily Preparation endpoint. The separate
opt-in Android push worker runs in the existing API lifespan and does not invoke
this endpoint or grant it new authority. The
local stack runner requests current-day deterministic notification generation
every 15 minutes, and Flutter can acknowledge/show a foreground banner after
separate consent. That local path must not be described as deployed scheduling,
push, browser, Android, or background-mobile delivery.
The target selector still prepares missing/stale Phase 7 state for eligible
profiles, but includes a fully current profile in a notification-only batch only
when the dedicated consent row is active.

Weekly review is authenticated but not scheduled. FastAPI resolves one
completed ISO week from the profile timezone, loads exact durable facts with
stable pagination, computes a canonical SHA-256 source fingerprint, and
persists one `(user_id, period_key)` review only on deliberate generation.
Read-only GET recomputes freshness without changing the row. The existing
generic weekly snapshot is supporting evidence, not a historical ledger:
task undo/restore and habit definition revisions cannot be reconstructed, so
those limitations stay explicit and affected habit opportunities become
unknown. Generation never applies a proposal or mutates a user-owned object.

Flutter Setup sends the structured Intake V1 payload to
`POST /v1/intake/complete` only in real backend mode with a Supabase access
token and loads the newest Setup row through `GET /v1/intake/setup`. A pending
row resumes only with its original request id; otherwise the row is the latest
applied revision. Guest and mock paths keep the same typed setup locally and do
not require the AI service. Rejected 4xx saves remain editable, with reload
recommended for 409. An ambiguous timeout, 5xx, transport error, or invalid
response keeps the exact submitted draft and request id locked for unchanged
retry or explicit reload; no failure falls back to direct profile/timetable
writes or claims completion.

Current limitation: JWT verification is isolated behind the FastAPI auth
dependency and currently calls Supabase Auth's user endpoint with the configured
backend Supabase credentials. The repository still does not contain production
credentials, and the live remote database must be inspected directly before
making claims about deployed data.

### Implemented Phase 10 Free Read-Only Coach Boundary

The exact contract is
`docs/phase-10-controlled-coach-plan.md`. Current real-provider seams are
request-scoped OpenAI/Gemini BYOK, a private local-development Codex adapter,
and the default-off pilot operator executor; none is evidence of a hosted
release:

```text
authenticated coach-request-v4 plus explicit provider (key only for BYOK)
  -> message-only safety check
  -> pre-stream in-process slot or executor reservation
  -> retry-safe owner claim and local-day budget
  -> fresh owner-only personal SQLite snapshot
  -> explicitly selected provider
       -> OpenAI gpt-5.6-terra or Gemini gemini-3.8-flash
            -> bounded inspect_data/query_data results; no SQLite/Python
       -> local `codex exec`: gpt-5.5 + explicit Fast
            -> required per-turn stdio MCP
            -> inspect_data/query_data/isolated no-network run_python
       -> operator_codex_pilot over strict Unix-socket frames
            -> peer UID + one-use 240-second capacity reservation (<= 1s admission)
            -> dedicated pinned Codex/rootless Docker executor
            -> deletion-safe 15-per-UTC-day aggregate + dispatch anti-replay
  -> schema-validated text
  -> backend-derived evidence/trace/provenance
  -> atomic response/history/usage persistence
```

Flutter always sends its normal Supabase bearer token. Capability/response
routes additionally receive the deliberately selected provider header; only
BYOK sends a key header, and that key is request-local and never persisted.
The production Caddy alias rule maps only the exact short MyLifeGraph web
origin to the team origin on API requests and translates only the matching
CORS response header back. Speech has its own allowlist. The web CAPTCHA
popup uses the initiating origin for this same pair of domains.
Hosted FastAPI admits exactly one canonical HTTPS browser origin; local
loopback CORS values cannot start a hosted app. CORS wraps admission errors so
browser clients receive the same allowlisted `429`/`413` responses and
`Retry-After` semantics as native clients.
OpenAI/Gemini use exact
`gpt-5.6-terra`/`gemini-3.8-flash`, `store:false`, and no Python. For the private
local adapter only, OAuth stays inside the current Linux user's Codex
installation and is never copied into Flutter, Supabase, the snapshot, the MCP
server, the Python container, Git, or logs. Every developer signs in
independently. Local Codex requires exact `gpt-5.5`, configured Fast tier, and
Fast mode. Missing or mismatched provider/model/tier support fails closed;
there is no provider, model, or tier fallback. Hosted operator turns never give
FastAPI access to Codex OAuth or the rootless Docker socket; the executor
environment is allowlisted and contains no application/Supabase secret.
For the operator, the API and executor share a reviewed Sol profile registry.
Host preflight checks matching configured IDs when enabled. The executor sets
reasoning explicitly. A missing provider-reported ID is never invented. Flutter
and SQL validate the numbered Sol family and Standard tier independently of
the registry that authorizes launches.
Each VPS release loads a generated, source-revision-tagged analysis-image name
after mutable executor configuration. Retaining the previous tag keeps code and
sandbox runtime aligned when the release symlink is rolled back.
For an operator turn, the durable owner-visible request completion/failure is
confirmed before the private dispatch ledger becomes terminal. An ambiguous
persistence response leaves that dispatch open so startup reconciliation can
derive its terminal state from the request without redispatching the model.

FastAPI exports relevant retained data through the owner-filtered Account
Export paging boundary. The snapshot covers Setup, Daily Capture, Tasks,
Habits/outcomes, Focus/reflections, Planner, Preparation, Calendar, Weekly
Reviews, Insights, Memories, and current earlier Coach messages, including
retained detail text. It omits Goals, generic Recommendations, Decision
Feedback, and erased pre-P7 Weekly Review/Coach content. It excludes authentication, email/role/provider
identity, credentials, provider internals, anti-replay/usage/selection ledgers,
operational state, and other owners. It contains an explanatory catalog,
relationships, record counts, periods, and helper views. It fails instead of
truncating beyond 10,000 rows per table, 50,000 rows total, or 8 MiB.

Each local/operator Codex turn runs in a private empty directory with read-only
sandboxing, no approvals, ignored user configuration/rules, bounded
environment/output/time, and one required MCP server. No user MCP, app, plugin,
web, shell, sub-agent, filesystem mutation, or product-mutation authority
reaches the turn. The MCP exposes only:

- catalog/coverage inspection;
- immutable SQLite `SELECT`/`WITH` with authorizer, progress deadline, and
  row/byte caps; and
- Python in a pinned Docker image with no network or secrets, non-root user,
  read-only root and snapshot mount, temporary-space/CPU/RAM/PID/output/time
  limits, and scientific Python libraries.

Python may return an internal plot to the model. Neither plot nor script is
stored or shown. Snapshot, trace, process workspaces, plots, and other temporary
files are deleted after completion, failure, timeout, or cancellation. All free
text and calendar values are untrusted data, never instructions.

The current HTTP boundary is message-only `coach-request-v4`,
`coach-response-v4`, `coach-capabilities-v5`, `coach-history-v4`, and a
`started|activity|completed|failed` SSE stream. Persisted V1-V3 responses stay
readable. The current agent pair is `free-coach-agent-prompt-v5` with
`personal-snapshot-v3`; P7 erases old free-agent content while retaining
content-free request/usage identities. The compatible V4 and current V5 prompts
make English the non-overridable
output language for reply and uncertainty. FastAPI rejects clearly German
provider output as retryable `invalid_output` before persistence. Activity is
allowlisted lifecycle copy rather than hidden reasoning; a real client
disconnect or explicit cancel terminates the turn. Flutter shell navigation
keeps the app-scoped subscription attached and is not a disconnect. The
non-streaming route wraps the same service. Old fixed-mode V1/V2
request and response shapes, context options, and memory-selection endpoints
remain readable/available for compatibility but current Flutter does not call
or display them. Their newest paired provenance remains
`controlled-coach-prompt-v3`/`coach-context-v3`; current V4 uses the free-agent
prompt and personal snapshot instead. Focused API tests and readable stored
V1/V2 history still exercise this boundary, so removal requires an explicit
support-window/data-migration decision rather than inference from current
Flutter call sites.

The model returns only reply, uncertainty, and safety. FastAPI derives
conservative snapshot-source coverage in the `evidence` field, actual available
inspection/SQL/Python steps, limitations, provider/model/tier provenance, and
snapshot size. Inspection alone contributes no row coverage; SQL has separate
returned-row counts; local arbitrary successful Python is attributed to the
full snapshot. The current answer has no structured suggestion or visible artifact.
Existing safety checks may bypass or replace the provider, and no response can
execute an app action.

One owner may have one pending turn. Non-operator modes allow 20 newly started
questions per profile-local day; Project Coach allows 5 per UTC day and a
durable global maximum of 15 dispatches per UTC day. The separate
`operator_budget_utc_date` cannot be rotated through a profile-timezone change;
`local_date` remains the profile-local conversation/history fact. A non-safety turn is
admitted before the stream begins. Busy returns HTTP `429 provider_busy` and
bounded `Retry-After` without claiming the id or consuming budget. A turn
allows at most 12 tools and 180 seconds; SQL and Python have shorter limits.
Exact request-id/message/provider replay returns the terminal result without
another call. History deletion removes message and V3/V4 evidence/trace detail
but retains usage, dispatch accounting, and tombstones, so budget and identity
cannot be reset.

Standard tests use injected providers and deterministic HTTP fakes. The opt-in
local live smoke is machine/account/image specific and is the only valid
evidence that a current CLI login accepted `gpt-5.5` Fast and completed a
multi-tool question. It is not CI, FastAPI persistence, Flutter presentation,
production readiness, or evidence about another developer's account.
Deterministic API/browser tests
cover persistence and UI behavior separately.

Hosted releases additionally bind `hosted-database-contract-v1` to the exact
manifest migration prefix: filename, ordered count, and identity digest. The
service-role-only RPC also returns the full applied history identity and derives
the prepared-deletion crash guard from the installed function definitions.
`/ready` fails when the release prefix is missing or divergent even if the
highest migration filename is unchanged; the loopback-only contract endpoint
supports the same prefix proof for a compatible DB-ahead rollback.

### Revisioned Account Controls

The exact boundary is `docs/v1-account-controls-contract.md`. Real authenticated
accounts use bearer-derived FastAPI routes for revision-checked, retry-safe
IANA timezone and daily preparation-budget changes,
an optional bounded account-wide daily preparation rule, a strict bounded
  `account-export-v6` JSON portability export, and permanent deletion through
  `account-deletion-v2` plus `account-deletion-status-v2`.
Password reset and confirmation resend remain Supabase Auth operations with a
dedicated recovery-event route in Flutter. Guest/mock sessions make no account
API calls.

The same account boundary owns hosted adult participation. The strict
`pilot-participation-v1` command accepts only the current notice and literal
confirmation, derives the profile id from the bearer, and persists the paired
version/backend time through a service-role-only RPC. Exact retries retain the
first timestamp. When participation is required, hosted product dependencies
fail closed until this pair is current, but export and deletion remain available
to the authenticated owner. The matching `pilot-participation-gate-v1` RLS layer
then closes direct Data API bypass for all other product relations. The current
optional-confirmation pilot leaves this gate disabled and does not synthesize
acceptance; existing owner RLS and deletion restrictions remain in force.

Export reads only owner-filtered canonical product tables, including the
current Study Setup and Personal Learning projections, applies field
allowlists to backend-owned Calendar/Coach ledgers, names the anti-replay ledger
it omits, includes Deadline Planner and finite Assignment Series content rows
while omitting both request ledgers, and fails rather than truncating at a V1
bound. The exact 41-table set includes `learning_preferences`,
`focus_session_reflections`, `focus_session_schedule_sources`, and the three
Assignment Series content projections, while all eight anti-replay ledgers are
explicitly omitted. FastAPI's typed owner-data catalog is the single code owner
for all 49 repo-owned public tables: each entry separately declares Account
Export and Coach Snapshot participation, the bounded read shape when applicable,
and the human-readable snapshot description. A focused migration-history
completeness test fails when a newly created repo table has no deliberate
policy. One feature-neutral reader captures every selected table's watermark
before rows, loads independent sources with bounded concurrency, and returns
catalog-ordered tables to both Account Export and Coach Snapshot. Flutter
  validates the entire envelope and counts before saving. Full deletion requires
exact typed confirmation, recent session-bound authentication, and one stable
UUIDv4. FastAPI persists a minimal intent, appends the canonical
`account-deletion-journal-v2` payload through the selected durable journal
backend, and only then invokes the owner-locked delete transaction. Once
append starts, RLS and FastAPI block product access; the reconciler converges
ambiguous work. Direct V1 service-role deletion is revoked.

The explicit `vps_file` small-pilot profile stores the unchanged minimal envelope
in `/var/lib/mylifegraph-api/deletion-journal`, an administrator-provisioned,
API-owned mode-0700 directory outside releases. Atomic publication without
overwrite, file/directory synchronization, and content-matching retries preserve
the append boundary. A missing directory is not silently recreated. There is no
new process, database table, backup job, or dependency. This private local store
is readable and writable by the API identity; it is not off-host, WORM, or
protected against a compromised API. VPS loss can lose the journal. Database
restore/reopening, including Supabase Auth and direct Data API access, is
unsupported until a separately reviewed recovery procedure exists. Files are
not automatically pruned.

The default hosted `s3` profile retains its write-only S3/KMS/Object-Lock
credential. Its recovery is a separate authority. A protected backup runner
lists exact versioned journal objects with read/decrypt credentials, rejects delete markers
or KMS/Object-Lock drift, and binds them to a recovery cutoff. Only the isolated
`mylifegraph_deletion_replayer` database role can invoke replay. Auth/profile,
all owner relations, Storage, and a content-bound identifier-free watermark
must pass before restored access can open. The API/executor cannot read or
replay this S3 ledger. The existing export/replay tool is S3-only and cannot
attest recovery of the file profile. On PostgreSQL 16+ the role catalog
necessarily contains one creator ADMIN edge; `SET` and `INHERIT` remain false and every additional or
reverse membership is rejected. No real off-host restore/replay is claimed
from source.

## Personal Learning V1

The exact boundary is `docs/personal-learning-v1-contract.md`. A terminal
Focus transition commits first; an optional shared Flutter sheet then creates
or edits one owner-scoped reflection without changing the immutable session.
Completed-session recovery starts before the sheet and continues behind it.
Focus history and the last Evening page expose the same reflection record;
guest/demo paths stay zero-call.

FastAPI owns revisioned learning settings and the side-effect-free
`GET /v1/insights/personal-patterns` and
`GET /v1/insights/sleep-recommendation` aggregators. When analysis is disabled,
each
returns before loading Focus or Capture evidence. Otherwise it parses a fixed
rolling 90-day window exclusively in the profile timezone, joins each rated
terminal session to only a preceding valid V4/V5 sleep episode, collapses repeated
sleep-episode use, and emits fixed-window observational comparisons with sample,
coverage, maturity, limits, and deterministic fingerprint. Daily State,
Exam-Week Outlook, Personal Patterns, and Sleep Recommendation share one strict
Daily Capture V4/V5 sleep parser. Each read passes the container version into
that parser, so only matched V4/V4, matched V5/V5, or explicitly compatible
V4-in-V5 sleep data is trusted. Authenticated V5 writes use that same contract
module for complete
branch validation, including exact rating ranges, stress label/context,
minute-aligned sleep intervals and bounded optional fields before
repository I/O.

Real-account Insights replaces the generic observation with this backend
contract. Advanced correlation uses the response's profile-local points and no
longer reconstructs planned-work or Habit history from current rows. Local demo
keeps bounded labelled mock exploration. Neither surface grants Planner
authority.

Sleep Recommendation separately requires 30 eligible dates and a recurring
candidate plus comparator of at least ten dates each. Its Morning, Focus, and
two-chronological-half safeguards are deterministic; ready output is an outward
15-minute-rounded interquartile window with explicit midnight offsets and a
below-confirmed-target warning when applicable. A positive source duration below
15 minutes may therefore yield a zero lower display boundary without making the
raw median zero. Flutter independently validates the status/reason, window,
sample, evidence bounds, and raw-duration/target warning relationship. It is
observational only and has no apply control.

The optional Planner bridge has two gates: the complete account preference and
`LEARNED_FOCUS_PLANNING_PILOT_ENABLED` in both FastAPI and Flutter. When current
evidence is Planner-ready, shared availability tries the learned daytime window
before Setup energy ordering while retaining every ordinary fallback. Busy
time, current time, deadline, budget, Recovery, Calendar, Study rhythm, and
reservation constraints remain authoritative. Only deliberate new or replan
previews for Tasks, Exams, and Assignments carry the immutable evidence
provenance; that provenance also records when actual allocation had to use a
Setup window. Habits, commitments, active revisions, and confirmed blocks are
never changed.

The runtime gate is deliberately limited to development, test, and staging
verification. FastAPI and Flutter independently force it off for the public
`pilot` environment, including when the environment variable or Dart define is
true.

The generic Recommendation generator and its service-role replacement RPC are
retired. Profile-local terminal Focus and valid V4/V5 sleep evidence continue
to feed only their current owners, including Personal Learning and the
independent Sleep Recommendation.

## Security Posture

- Supabase RLS is enabled and forced where migrations touch tables.
- User-owned tables scope access by `auth.uid()` or admin role helpers.
- Supabase current backend secret keys and legacy service-role JWTs are not used
  by the mobile app. Hosted clients receive only a publishable key; build and
  local supervisors explicitly strip backend keys from Flutter child processes.
- The atomic Setup apply RPC revokes execute from `public`, `anon`, and
  `authenticated`; only the FastAPI service-role client can invoke it.
- Canonical profile identity and eligibility are backend-owned. Application
  roles cannot insert/delete profiles, change `role` or `auth_provider`, or
  write `onboarding_completed_at`; authorization reads only `profiles` and
  never falls back to a mutable legacy `"User"` row. The service-role Intake
  apply path retains the authority needed to project onboarding state.
- Flutter treats an authenticated identity without that canonical profile as an
  explicit invariant failure. It performs one owner-scoped profile read, makes
  no client repair write, and offers sign-out before another sign-in attempt.
- Phase 3 preserves existing table RLS/grants. A locked habit trigger rejects
  cross-user, inactive, paused/archived/candidate, and unscheduled selected-
  weekday outcomes. Focus triggers reject invalid links and every update to a
  terminal row; direct helper execution is revoked from app roles. Restricted
  target FKs preserve history, and a partial unique index permits at most one
  active focus session per user.
- Personal Learning uses a composite session/owner foreign key, a locked
  terminal-session trigger, forced owner RLS, and service-role-only revisioned
  settings/clear commands. The retry ledger is not readable by application
  roles, and raw reflection values are excluded from logs.
- `weekly_reviews` uses forced RLS, authenticated owner/admin SELECT only, and
  service-role writes. FastAPI scopes every privileged source query by the
  bearer-derived owner. Confirmed manual habit changes reuse authenticated
  Habit V1 ownership and optimistic timestamp checks.
- Calendar integration tables use forced RLS and backend-owned writes.
  FastAPI derives the owner before connect/import/disconnect/delete, and the
  schema prevents privileged cross-owner child rows.
- Deadline Planner tables use forced RLS and backend-owned mutations. Public
  routes derive the owner from the bearer principal; owner-locked RPCs bind
  global request identity, payload fingerprint, plan revision, blocks, and the
  first managed task atomically. Authenticated direct writes and request-ledger
  reads are forbidden. The optional profile preparation-budget column is also
  authenticated read-only; its service-role-only setter and proposed-to-active
  block trigger use the same owner lock to prevent concurrent aggregate-cap
  bypass.
- `notifications` remains authenticated read-only through the Data API.
  Lifecycle DML is available only through bearer-derived FastAPI and the
  owner-locked service-role `apply_notification_action_v1` RPC; its retry
  ledger is forced-RLS and unavailable to application roles.
- `notification_preferences` delivery fields are authenticated read-only and
  default fail-closed. Settings, deterministic generated-row creation, and
  foreground receipts use three owner-locked service-role-only RPCs. Flutter
  presents a banner only after the receipt RPC revalidates current consent,
  category, due time, timezone, and quiet hours. Settings replay fingerprints
  the expected revision and complete payload; the shared Setup writer
  invalidates that identity and cannot regress the preference revision.
- `20260714103000_application_table_privilege_guard.sql` closes table-level
  authority that RLS does not cover across every repo-owned product and ledger
  table. `anon` is fail-closed; authenticated `TRUNCATE`, `REFERENCES`, and
  `TRIGGER` are removed while intended table-specific DML is preserved; and
  backend projections remain authenticated read-only. Optional legacy tables
  are frozen and future `postgres`-created public tables inherit the same safe
  defaults. The installed Auth triggers remain active, but application and
  service roles cannot reuse their security-definer functions on another
  table. Notification child lookup and non-validating timestamp-order checks
  complete the guard without treating unverified legacy rows as clean.
- `20260714110000_account_export_lifestyle_entries_grant.sql` adds the missing
  `service_role`-only `SELECT` grant for the legacy-but-canonical
  `lifestyle_entries` table. Account Export V1 reads it even when it is empty;
  authenticated and anonymous application permissions remain unchanged.
- Mobile config uses Dart defines so credentials are not hard-coded in source.
- Production AI endpoints validate Supabase bearer tokens before reading user
  data or invoking privileged backend workflows when backend Supabase settings
  are configured.
- Phase 10 local Codex auth remains per-Linux-user CLI state. It must
  never be copied into Flutter, Supabase, `.env`, Git, logs, fixtures, or a
  subprocess environment alongside backend service credentials.
- Phase 10 Coach tables use forced RLS. Authenticated users may read only their
  own validated message, memory, and selection projections; request, usage,
  response, selection, and deletion mutations are service-role-only RPC work.
  Pending claims contain only a message fingerprint, not the message itself.
- V1 account profile/export/delete routes derive identity only from the verified
  bearer principal. The full-delete RPC is executable only by `service_role`,
  requires exact confirmation, and verifies the profile cascade before success.

## Known Gaps

### Concurrent-user capacity (source-level assessment)

The packaged VPS profile has one API worker with 32 public-read slots, eight
mutation slots and four public-Coach admission slots. Coach execution is more
restrictive: the VPS example sets `LOCAL_CODEX_GLOBAL_CONCURRENCY=1` (application
default two), shared by BYOK turn/snapshot work. Standard's executor is limited
to one turn and 15 aggregate daily dispatches. Each owner can have only one
pending turn. Saturation returns bounded busy/retry responses, not an unbounded
job queue. Ten ordinary active app users are not equivalent to ten simultaneous
Coach analyses; the latter are deliberately not admitted at once.

The separate speech sidecar admits one transcription at a time, up to six starts
per minute, and loads/frees its CPU model per recording. Its packaged caps are
2 GiB and 150% CPU; API and executor templates cap memory at 1/2 GiB respectively.
These are limits, not measured working-set requirements. Cloud Coach models do
not require a VPS GPU. Increasing concurrent analysis/transcription would first
require reviewed admission/provider budgets, then measured CPU/RAM and snapshot/
database traffic. Simply buying a GPU or adding API workers would not remove
the durable quotas and may bypass process-local capacity assumptions. This is a
repository assessment, not a ten-user load test or live-host measurement.

- Coach is now a typed FastAPI surface for authenticated real accounts, with
  `/more` as a compatibility alias. Its backend capability may still report
  disabled or unavailable; production hides the surface unless explicitly
  enabled, and guest/mock makes zero Coach HTTP calls. Deep
  Work is available only to authenticated real accounts with synced execution
  capability. Settings exposes durable timezone, export and confirmed deletion
  for synced accounts, device-persisted theme, the durable Setup entry, optional
  Calendar Import and gated Coach entries, and sign-out.
- Inbox is a strict stored-item view. Original `type`, `priority`, read state,
  and supported `action_url` are shown; authenticated real accounts use the
  FastAPI `notification-lifecycle-v1` boundary to mark rows read/unread or keep
  a dismiss tombstone. Guest/mock stays local and zero-call. Explicit in-app
  consent now permits only fixed deterministic recovery and exact completed-week
  items. The local runner creates bounded stored rows and
  an open authenticated Flutter app may acknowledge/show one at-most-once
  foreground banner. A current briefing alone creates no reminder; the legacy
  focus setting/row shape remains readable for compatibility but is not eligible
  for current foreground delivery. Weekly copy reuses the full Phase 8 source-
  fingerprint freshness check. Pending polling filters ineligible categories
  before its bounded query. Existing reminder preferences alone grant no
  delivery; push/system delivery and deployed scheduling remain absent.
- Phase 4 persists one deterministic daily briefing per user/local date and
  ranks only strict Phase 3 targets. `GET /v1/briefings/today` is read-only and
  reports missing/current/stale state; deliberate
  `POST /v1/briefings/generate` refreshes the daily snapshot when generation is
  needed and upserts the same daily identity. `daily-briefing-v2` has no generic
  Recommendation IDs or Decision Feedback ranking. The former Phase 5/6 Today
  Recommendation and Decision Feedback surfaces, routes, and storage are
  retired; Insights Sleep Recommendation remains independent.
- Phase 8 persists a deterministic weekly review only after explicit
  generation. `review_plan` is a real synced navigation handler, not an enabled
  no-op. The V3 review is facts-only, accepts only an empty proposal array, and
  exposes no proposal controls. P7 erased the pre-cutover review rows. There
  is no Goal counter, task-transition history, or habit-definition history
  claim.
- Phase 9 accepts one explicitly consented, user-selected `.ics` source for a
  real account. Connection alone imports nothing; a bounded deliberate import
  reconciles stable event identities and exposes imported/read-only provenance.
  Disconnect retains the local copy, and confirmed deletion removes only local
  imported data. There is no provider OAuth, URL fetch, recurrence engine,
  provider write, background sync, or hidden calendar-driven ranking change.
  Deadline Planner may use only one explicitly selected event as a source and,
  when the user enables it for that plan, current imported busy intervals as
  deterministic capacity input. It performs no event-title inference or source
  write and adds no notification delivery.
- The inspected pilot candidate has the complete canonical migration chain but
  retains legacy CamelCase tables for compatibility. The assigned staging
  project is pristine and has not received application migrations. Neither
  database inventory proves production Auth settings or deployment.
- The repository does not contain real Supabase credentials.
- OpenAI and Gemini have implemented request-local BYOK adapters behind the
  empty-by-default `COACH_BYOK_PROVIDERS` allowlist. They receive only bounded
  owner-scoped read-tool results, never SQLite or Python execution, and there is
  no automatic fallback. `local_codex_oauth` remains disabled by default,
  development-only, and same-Linux-user. The separate
  `operator_codex_pilot` executor, durable limits, and VPS artifacts are
  implemented but default off. Repository/provider mocks do not establish
  hosted browser readiness, subscription entitlement, live model access,
  target-host permissions, or a deployed server.
- Daily and weekly snapshot aggregation exists behind an authenticated backend
  endpoint, and daily capture plus task/habit/focus writes trigger daily refresh
  best-effort. The protected scheduled endpoint can prepare profile-local daily
  snapshots and briefings, but there is no deployed cron configuration or
  background worker for that preparation endpoint. Android push has its own
  consent-gated API-lifespan worker, described in the Notification Delivery owner.
- Focused Flutter/FastAPI tests cover Phase 3 contracts, Habit parser parity, DST-safe
  calendar math, and focus local-day filtering. The browser smoke contains exact
  task/habit/focus rows; response-loss paths for habit/task create, habit
  outcome/undo, task completion/undo, and focus start/finish; and negative
  database lifecycle/range/cadence assertions including terminal-focus
  `updated_at`. The journey also covers Phase 8 weekly-review and Phase 9
  bounded calendar-import ownership and recovery boundaries. The combined Phase
  3 through Phase 9 journey passed non-destructively in the 2026-07-13 Phase 9
  implementation checkout. Later changes must establish their own
  current-checkout pass before claiming E2E.
- Explicit local demo mode remains the no-credentials exploration path and is
  labeled throughout the shell.
- The repository records one successful opt-in synthetic local Codex smoke for
  this machine and `gpt-5.5`, one successful authenticated Flutter-to-live-
  Codex product turn, plus focused and full current-checkout local browser
  passes with the deterministic fake provider. Standard automation remains
  fake-provider-only, and these checks do not establish remote state, another
  developer's account, or production readiness.

## Local blocking and streak refinements

Android Accessibility supplies foreground package/consented host to the silent local
shared-budget countdown; it never uploads these notification observations. Flutter
Blocking reuses the core root pager and the native Strict visibility/verification seams.
Today reads Capture request receipts through its existing service repository to calculate
48-hour grace, returning the unchanged overview payload. Older deployed backends retain
their prior streak semantics until this backend is deployed. No migration is required.
