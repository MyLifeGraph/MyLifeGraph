# Agent Instructions

These repository-local instructions apply to every coding agent working in this
repository. They must not depend on private skills, secrets, or machine-specific
profile configuration.

Read this file completely before changing code, schema, scripts, tests, or
documentation. This is the only repository document that is always required.
Load the task-specific context selected below before the first edit.

## Context Preflight

Before the first change:

1. Inspect the target paths, adjacent tests, imports, and public interfaces
   read-only.
2. Identify every affected product and system boundary.
3. Read every owner selected by the routing table and conditional triggers
   below. A task spanning multiple boundaries requires all corresponding owners.
4. Write a short work note naming the selected owners before editing.
5. If later inspection reveals another boundary, pause edits and load its owner
   before continuing.

Read AGENTS.md completely. For other owners, read the sections relevant to the
change together with their cross-cutting invariants and compatibility rules;
unrelated feature details need not be reread. Name the selected sections in the
work note so a reviewer can check the boundary coverage.

For an unclear boundary, first search `docs/` and
`docs/current-contracts.json` with `rg` for the feature, route, contract, or
version name. If that search leaves no clear owner set because it finds no
owner or several plausible authorities, read `docs/architecture.md`. If
ownership remains ambiguous after those checks, ask the user before changing
code, tests, or documentation.

## Conditional Context

| Trigger | Read before acting |
| --- | --- |
| General orientation in an unfamiliar checkout | `README.md` |
| Returning maintainer, service inventory, or release handoff | `docs/development-handoff.md`; follow its feature-owner links and `docs/verification.md` for actual deployment evidence |
| Broad or cross-product user-flow work | `docs/current-product-guide.md` |
| VPS development, setup, deployment continuation, or Gregor/Matthias server handoff | `docs/vps-matthias-handoff.md`; `deploy/vps/README.md`; `deploy/vps/PROJECT_ADMIN.md` |
| Tooling, startup, environment, local URLs, or configuration | `docs/local-dev.md` |
| Local release retention or post-publication cleanup | `docs/local-release-retention.md`; `docs/local-dev.md`; `docs/verification.md` |
| Cross-system data flow, dependency direction, authority, or public architecture | `docs/architecture.md` |
| Selecting, running, changing, or claiming verification | `docs/verification.md` |
| Contract versions, wire shapes, public payloads, or cross-runtime compatibility | `docs/current-contracts.json` |
| Flutter navigation, persistence, or public surface behavior | `apps/mobile/README.md` |
| Public FastAPI routes or payloads | `services/ai_service/README.md` |
| Schema, Auth, RLS, grants, RPCs, data sources, or migrations | `docs/supabase-current-state.md` |
| Local database backup, reset, restore, or disposable migration-test isolation | `docs/local-database-safety.md` |

Read the applicable feature owner before changing code, tests, or documentation
inside its boundary. Presentation or student-facing copy changes additionally
load the copy and visual owners even when the feature row names another primary
contract.

## Product And Route Ownership

The paths in this table are routing signals, not permission to skip inspection.
Route names refer to modules below `services/ai_service/app/api/routes/`.

| Boundary | Flutter features / FastAPI routes | Required owners |
| --- | --- | --- |
| Daily Capture, Snapshots, Briefings, Recommendations, and Feedback | `quick_action`, `snapshots`, `briefings`, relevant `optimization`; `daily_capture.py`, `snapshots.py`, `briefings.py`, `recommendations.py`, `feedback.py`, `scheduled.py` | `docs/daily-briefing-implementation-plan.md`; add `docs/stabilization-consistency-contract.md` for Capture write authority, revision, timezone, projection, or reload behavior |
| Executable Tasks, Actions, Habits, and Focus | `tasks`, `actions`, `focus`, Habit execution inside `quick_action`; `focus.py` | `docs/phase-3-executable-actions-contract.md`; add `docs/personal-learning-v1-contract.md` for reflections or learned timing |
| Planner and Study Setup | `planner`; `planner.py` | `docs/planner-v1-contract.md`; add `docs/study-setup-v1-contract.md` for focus rhythm, recovery, semester, or course-selection behavior |
| Deadline Plans, Assignment Series, Preparation workload, and Exam Outlook | `deadline_plans`; `deadline_plans.py` | `docs/deadline-planner-v1-contract.md` and, for Capture sleep planning or outlook behavior, `docs/exam-week-outlook-v1-contract.md`; add Calendar or Study owners when those inputs are affected |
| Calendar consent, import, disconnect, and deletion | `calendar_integration`; `calendar_integrations.py` | `docs/phase-9-calendar-import-contract.md`; add `docs/stabilization-consistency-contract.md` for timezone-revision or planning-status authority |
| Insights, Personal Learning, and Recommendation cleanup | `insights`, `learning`, relevant `optimization`; `insights.py`, `learning.py`, relevant `recommendations.py`/`feedback.py` | `docs/personal-learning-v1-contract.md`; also load the Daily Briefing owner when recommendation ranking or feedback changes |
| Auth, Intake, Setup compatibility, and Account Settings | `auth`, relevant `settings`; `intake.py`, `account.py` | `docs/supabase-current-state.md`; `docs/setup-personalization-retirement-contract.md` or `docs/study-setup-v1-contract.md` for Intake/Setup; `docs/v1-account-controls-contract.md` for account controls |
| Notification lifecycle and delivery | `notifications`; `notifications.py`, `push.py`, notification work in `scheduled.py` | `docs/notification-lifecycle-v1-contract.md` and/or `docs/notification-delivery-v1-contract.md` according to the changed authority |
| Coach | `coach`, legacy empty `more`; `coach.py` | `docs/phase-10-controlled-coach-plan.md` |
| Ultra Quick Check-in and reviewed voice drafts | `voice_capture`, `quick_action`, draft operations in `coach.py` | `docs/daily-briefing-implementation-plan.md`; `docs/phase-10-controlled-coach-plan.md`; add stabilization owner when Capture write authority changes |
| Server and on-device speech | `speech`, Coach dictation, `services/speech_service` | `docs/phase-10-controlled-coach-plan.md`; `services/speech_service/README.md`; add VPS owners for installation/deployment |
| Optional Android Health Connect | `health_connect`; `health_connect.py` | `docs/health-connect-v1-contract.md`; `docs/supabase-current-state.md`; `docs/v1-account-controls-contract.md` |
| Weekly Review | `weekly_review`; `weekly_reviews.py` | `docs/phase-8-weekly-review-contract.md` |
| Today, app shell, dashboard, copy, and presentation | `dashboard`, `shell`, cross-feature presentation in `settings`; `today.py` | `docs/today-overview-v1-contract.md`, `docs/planner-v1-contract.md` where Planner facts appear, `docs/ui-language-and-copy-contract.md`, and `docs/frontend-visual-system-v2.md` |
| Android Focus Protection | `focus_protection` plus the synced Focus seam | `docs/android-focus-protection-v1-contract.md` and `docs/phase-3-executable-actions-contract.md` |
| Android app updates | `app_updates`, update Settings entry/startup host, installed package bridge | `docs/android-app-updates.md`; copy/visual owners for presentation |
| Service health and route composition | `routes/__init__.py`, `health.py`, or `app/main.py` | `services/ai_service/README.md` and `docs/architecture.md` |

Backend/AI/onboarding direction also loads `docs/backend-roadmap.md`. A fresh
whole-product Deadline Planner or usability review loads
`docs/product-review-handoff.md`.

For a new or otherwise unclassified public FastAPI route, read
`services/ai_service/README.md` and `docs/architecture.md`, then establish its
feature owner before changing behavior. Do not make an unowned public route.

## Task Authority

- For analysis, review, diagnosis, explanation, or planning, inspect and report;
  do not implement unless the request also asks for a change.
- For implementation, build, or fix requests, make the in-scope local changes,
  tests, and required documentation autonomously and run relevant
  non-destructive verification.
- Ask first when completion requires unspecified product semantics, a material
  scope expansion, a new architecture or security policy, a significant
  production dependency, or an external, remote, destructive, or otherwise
  hard-to-reverse action.

## Stable Architecture And Safety Boundaries

MyLifeGraph is a Flutter web/mobile client backed by Supabase Auth/Postgres and
an authenticated FastAPI service. New application code uses the canonical
snake_case schema. The complete current table and migration inventory belongs
only in `docs/supabase-current-state.md`.

Preserve these boundaries unless an explicitly scoped contract change says
otherwise:

- Historical migrations are immutable. Add a migration for schema changes;
  never rewrite an applied migration to make a checkout look clean.
- RLS, explicit grants, forced-RLS modes, service-role-only RPCs, advisory lock
  order, retry identities, and append-only usage/audit rows are security and
  concurrency boundaries.
- FastAPI derives owner identity from the verified bearer principal. Never
  accept a client-supplied owner id as mutation authority.
- Flutter may use only a publishable/anon Supabase key. Service-role credentials
  and scheduler tokens remain backend-only.
- Guest/mock mode stays local and makes zero authenticated product calls. A
  failed or empty real-account read must not silently become demo data.
- Read paths stay side-effect free unless their owning contract explicitly
  defines a deliberate generation command.
- Persisted wire formats, compatibility branches, public HTTP problems, retry
  semantics, and student-facing truth claims are contracts.
- Cross-feature Flutter imports may use application/domain seams, not another
  feature's private `data` or `presentation` internals.
- Do not claim remote deployment, provider freshness, installed-device
  behavior, push/background delivery, model availability, or live migration
  state from repository source alone.
- Dependency or SDK upgrades are separate compatibility work and must not be
  folded into an unrelated refactor.

`docs/current-contracts.json` is the machine-checked synchronization registry,
not the complete wire-format owner. New cross-runtime versions use named
constants in Flutter and FastAPI and `coverage: shared_named`; deliberate
single-runtime or literal exceptions use `coverage: explicit`. When a tracked
version changes, update its code sources, registry entry, and every listed owner
in the same change.

## Documentation Ownership

Documentation is part of the Definition of Done. Keep these owners aligned:

- Schema, RLS, grants, RPCs, migration inventory, or reset boundary:
  `docs/supabase-current-state.md`.
- Cross-system FastAPI/Flutter data flow or authority:
  `docs/architecture.md` plus the feature owner.
- Public FastAPI route or payload: `services/ai_service/README.md` plus the
  feature owner and client documentation.
- Flutter navigation, persistence, surface behavior, or copy:
  `apps/mobile/README.md` plus the feature/copy owners.
- Local environment or commands: `docs/local-dev.md`.
- Agent workflow or safety: this file.
- Verification automation, evidence, or gaps: `docs/verification.md`.
- Cross-runtime version synchronization: `docs/current-contracts.json`.

Update documentation when behavior, contracts, commands, or supported guarantees
change. A behavior-preserving refactor need not edit already accurate documents;
briefly explain that conclusion in the fix report and check it in review. The
docs-impact checker names unchanged owning documents as review hints, not a
requirement to manufacture documentation diffs. Missing contract documents,
incorrect versions, broken links, and the migration inventory remain errors.

A Supabase migration normally updates `docs/supabase-current-state.md`,
`docs/verification.md`, and its feature owner. Update this file only when the
stable workflow or safety boundary changes.

`docs/verification.md#current-verified-baseline` is the sole current source for
exact test counts, commit ids, E2E identities, and checkout evidence.
`docs/verification-history.md` is explicitly historical and never proves the
current checkout.

Before handoff, review code, schema, scripts, tests, and docs together; update
compatibility language and owner routing; run `npm run verify:docs` plus the
relevant product checks; run `git diff --check`; and inspect staged, unstaged,
and untracked changes.

## Verification Base Reference

Before the first task change, capture the task base with `git rev-parse HEAD`.
Run affected verification only as:

```bash
npm run verify:affected -- --base-ref <task-base-ref>
```

The selector deliberately fails closed without `--base-ref`. `HEAD` covers only
current working-tree changes; after task commits it omits earlier changes from
the same task. Use the commit captured before work began so committed, staged,
unstaged, and untracked task paths are classified together. GitHub supplies the
equivalent base commit to CI. The docs-impact checker itself compares
uncommitted work with `HEAD` unless `DOCS_BASE_REF` is supplied.

Read `docs/verification.md` before choosing, running, changing, or claiming a
gate. Run database or browser checks only when their affected boundary and
prerequisites justify them. Test source being present is not pass evidence.

## Supabase Workflow Safety

Use the repository workflows documented in `docs/local-dev.md`,
`docs/verification.md`, and `docs/local-database-safety.md`.

Normal local database verification is `scripts/verify_supabase_local.sh`. Its
default path inspects migration history and fails closed on a mismatch; it must
not apply SQL, reset the database, or infer remote state. After reviewing
pending SQL and affected local rows, `APPLY_MIGRATIONS=true` is the explicit
opt-in. A pending migration may change or delete local data.

Normal verification, local-stack, and E2E scripts have no reset authority and
must reject `RESET_DB=true`. Never run a raw `supabase db reset`, use reset with
`--db-url`/`--linked`, or create a destructive test target inside the normal
local Postgres cluster. If the user explicitly requests a local reset, follow
the two-phase `npm run db:reset:local` workflow in
`docs/local-database-safety.md`: preview the exact target, obtain the fresh
content-bound token, create and restore-verify the automatic full backup,
recheck target drift, and only then allow the wrapper's exact
`supabase db reset --local` invocation. A reset is a separate destructive
operation, never verification setup.

Use `npm run db:backup:local` for a full local archive. A backup counts as
verified only after restore succeeds in a physically separate RAM-only Postgres
container. Do not restore into the normal local database without a new explicit
user-approved recovery operation. Repository guards cannot revoke broad reset
approvals stored by the caller environment.

Before a Supabase CLI command, inspect its installed help instead of guessing
flags. Do not install replacement Node, Flutter, Docker, or Supabase binaries
inside the repository. Do not assume the live project matches local migrations;
inspect it through an authorized dashboard, CLI, or connector before making a
remote-state claim. Never paste, log, or commit Supabase keys.

## Local Workflow And Secrets

Treat `.env` and all local credential stores as secret material. Use
`.env.example` as the shape for local configuration and keep `.env` untracked.
Supported commands and loopback URLs live in `docs/local-dev.md`; prefer
repository scripts over ad hoc process stacks. The normal local stack is
`npm run start:local`. It must keep backend credentials out of Flutter, browser
output, logs, status files, and command arguments. Standard automation uses the
deterministic fake Coach provider; real local Codex is an explicit
machine/account-specific check.

- Do not print or commit `.env` contents.
- Do not copy keys, bearer tokens, scheduler tokens, or database passwords into
  docs, fixtures, chat commands, or client code.
- Pass required values through existing scripts or the process environment.
- Never read, print, copy, parse, commit, or move local Codex OAuth state such
  as `~/.codex/auth.json`; a sanitized login/capability status is the maximum
  routine inspection.
- Give any Codex subprocess an allowlisted environment that excludes Supabase
  and application secrets.

## Working Tree And Delivery Safety

The working tree may contain user changes. Before broad edits, inspect branch,
`HEAD`, status, staged/unstaged diffs, and untracked files. Preserve unrelated
work and never silently include it in a commit.

Do not use destructive Git commands to clean a worktree. Package managers may
change lockfiles; review and report those changes instead of discarding them.
Do not push, deploy, open a pull request, mutate remote state, or perform a
destructive action without explicit authorization.

### Local test build storage

Use `npm run build:android:local` for standard local ARM64 debug APKs or
`npm run build:android:local -- x64` for x86_64 emulators. Follow
`docs/local-dev.md` for the isolated Gradle home and temporary emulator mode.
Successful local verification manages only recognized debug Web cache entries
and old Flutter test kernels through the repository scripts. Preserve unknown
files and shared caches. This does not authorize cleaning original downloads,
release assets or user data. Keep universal signed builds on the release path.

### Mandatory Local Release Retention

After an authorized GitHub Release publication, complete
`npm run release:finalize-local -- --source <verified-output-folder> --tag <tag>
--sha <full-commit-sha>` on each laptop or development VM holding registered
release copies. On the publishing workstation for a release affecting Vercel,
use `npm run release:finalize` with the same arguments instead. It performs
that local step and automatically runs Vercel retention after success.
Exclude the production VPS and its parked recovery store from APK cleanup.
Follow `docs/local-release-retention.md`. A successful build or Actions artifact
upload is NOT publication. Verify the non-draft release, resolved tag commit,
uploaded asset identities and SHA-256 of downloaded bytes before cleanup.
Unavailable GitHub verification stops cleanup; it never waives release gates.

Only the marked `.tools/release-artifacts` store and exact allowlisted output
files are eligible. Run the finalizer after local builds/tests exit. Its
automatic build cleanup covers only Git-ignored compiler outputs listed in
`buildOutputs` in `scripts/local_release_retention.mjs`. Preserve the entire
Gradle cache, screenshots and unregistered APKs outside those exact debug
paths. Report removedBuildBytes separately from release bytes.
Keep the oldest and newest verified published output per
supported platform/variant, plus all protected outputs. Independent cleanup is
dry-run first, then apply its exact content-bound confirmation with fresh checks.
Protect unpublished/unknown files, originals, repositories, user data, backups,
secrets, signing material and all active/rollback server releases. Pin any needed
artifact copy before cleanup. No recursive/glob deletion, `flutter clean`, Git
cleanup, Docker prune or generic cache eviction is permitted by this policy.

Report failed/partial cleanup explicitly; do not claim completion. Publication
authority includes this bounded local step, not unrelated deletions. A request
to configure retention alone does not authorize GitHub publication or deployment.

### Standing permission for bounded post-merge cleanup

After an authorized PR merge use `npm run release:ship -- merge no-release PR_NUMBER`
for a non-release change, `docs` for guides or the approved RC tag for a release.
The owner permanently authorizes the following bounded cleanup without another
prompt. This does not authorize merges, hosting, new deployments or releases.

- Remove only that same-repository merged working branch on GitHub, locally
  and from origin tracking. Require protected Main, the identical merged tree
  and exact reviewed head. Detach the clean shipping checkout at that merge.
  Never touch other worktrees, protected branches, open PR branches, new work,
  tags or release assets. No general pruning or force updates.
- Run the existing two-project Vercel retention below after verified deployment
  (at finalization for an RC). Never touch the personal legacy/guest project,
  its domains or its deployments. Unknown or foreign source IDs stay protected.
  Never change account or project settings as part of automatic cleanup.
- Stop and report incomplete steps on drift or missing evidence. For an
  external merge or retry at the exact Main tip use
  `npm run release:ship -- cleanup PR_NUMBER`. Never republish to retry cleanup.

### Mandatory Existing Vercel Deployment Retention

After an authorized push/deployment affecting the existing `my-life-graph` or
`mylifegraph-website` projects, complete `npm run vercel:cleanup:auto` unless
the combined publisher command already completed it for that deployment.
All modes use `ssh -l ops mylifegraph` on `openclaw-01` and the installed
`/opt/mylifegraph-vercel-cli/retention` adapter. Require Vercel account
`adminmylifegraph-2867` and team `my-life-graph-s-projects`. Never fall back
to the laptop login, another SSH user or an interactive login. Report failure
and retry only the incomplete step. Keep GitHub PR checks on the workstation.
The command prints a dry-run, binds its
exact inventory, rechecks live/rollback/preview/PR/alias protections and applies
only obsolete deployment deletions in those two allowlisted projects. Do not
put operator tokens into Flutter defines, build logs or this repository.

Keep each live READY production output and two prior trustworthy production
sources, current project targets, recent outputs, active PR previews, custom
domains and unknown/in-flight deployments. Drift, unavailable inventories or
missing access stop cleanup; report incomplete cleanup rather than bypassing
the checks. Never delete projects, domains, settings, Auth, user data or provider
accounts. No cleanup step creates/promotes a deployment or enables Git integration.

Vercel's separately verified automatic retention is the background safety net:
Production seven days; Preview/Canceled/Errored one day. Preserve Vercel's
rollback minimum and exceptions. This is not an immediate per-push storage-meter
reset. The operator workflow and dated evidence are in
`docs/vps-pilot-release-plan.md` and `docs/verification.md`. General local work
without publication authorization does not authorize a push or remote cleanup.

### VPS release decision

For an authorized routine pilot release, use the protected GitHub Main tip and
its annotated RC from the operator workstation. Follow
`deploy/vps/PROJECT_ADMIN.md` under Direct transfer. Run
`npm run release:plan-vps -- --tag <tag>` before any VPS build. The existing
`ops` login invokes the fixed project helper. Use only `ssh -l ops mylifegraph`
on the verified `openclaw-01` host for normal VPS operations, including checks,
uploads, preparation, promotion and cleanup. Stop on identity or login failure.
Never retry via a bare SSH alias, personal login or direct root login.
Keep the dedicated build and runtime accounts separate.

Keep `mylifegraph-matthias` parked. Preserve access, existing work, recovery
files and volumes. Leave its user Docker disabled. Never use its home for
worktrees, downloads, SDKs, caches, staging, APKs or release finalization.
Build and verify on the workstation, development VM or CI. Stream only the
confirmed server bundle and manifest to managed incoming storage. Do not
recreate a development tree in the ops home. Personal recovery requires a
separate explicit request.

If unchanged, record the actual running identity and leave the
backend, image and rollback pair alone. A failed check is never a skip or a
build approval. Use the same confirmed pair with the guarded transfer phases
for separate preparation and promotion.
Independent recovery, client, migration and host-maintenance gates still apply.

The authorized `npm run release:ship` phases are documented in
`docs/vps-pilot-release-plan.md` under Release identity. For guide-only PRs
use `docs` in place of the tag for `pr` and `merge` and stop after the protected
merge. No APK, Main dispatch or publication is needed. Only release tags
automatically build signed APKs. Main test APKs are manual. The seven required
checks stay in force. Main may verify identical PR test evidence per
`docs/verification.md`. This does not replace live checks or authorize hosting.

### Authorization Before Updating Main

An explicit instruction to publish the current task, including in the initial
prompt (for example, "implement, test, then make it live"), authorizes its normal
end-to-end delivery: create or reuse a working branch and pull request, push,
run checks, fix and reverify in-scope failures, merge to `main`, build/sign/publish
release artifacts, and deploy the affected existing production services (including
VPS/Vercel and required reviewed additive Supabase migrations). Do not ask again
for these intermediate steps. Respect narrower instructions: "merge to main"
alone permits the necessary branch/PR/check/merge steps but not an otherwise
unrequested production rollout; "do not deploy" always keeps deployment held.
Unrelated changes, different targets, destructive data operations, new paid
services, weakened security or material scope expansion require fresh authority.
A general implementation request without publication permission still requires
confirmation before remote publication or deployment.

Before the authorized update, finish and verify the candidate, inspect the
current/proposed commits and check results, and report the exact operation.
If explicit authorization is absent, ask for confirmation naming the repository,
current `main` commit, proposed commit, operation and check results, then wait.
Recheck target drift before updating; never overwrite others' new work.

A pull request is optional. Required GitHub checks, administrator enforcement,
the force-push prohibition, and branch deletion protection remain mandatory.
Prepare and check candidates on a working branch; the complete manual CI run
documented in `docs/verification.md` supports promotion without a pull request.
The authorization is an agent workflow requirement, not a GitHub-enforced chat
approval. Create a pull request when explicitly requested or needed for an
authorized publication/merge workflow; otherwise ask before creating one.
