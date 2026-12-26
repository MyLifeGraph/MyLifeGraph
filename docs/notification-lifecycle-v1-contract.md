# Notification Lifecycle V1 Contract

This document defines the first durable lifecycle boundary for stored Inbox
items. It covers reading visible/dismissed rows, marking them read or unread,
dismissing and restoring them. It does not itself define notification generation, scheduling,
or permission consent; the later local foreground boundary is specified
separately in `docs/notification-delivery-v1-contract.md`.

## Trust Boundary

- Only a real authenticated, non-demo account may mutate a stored Inbox item.
- Flutter reads owner-visible `notifications` rows directly through Supabase,
  but sends every lifecycle command to FastAPI with the current bearer token.
- FastAPI derives `user_id` only from the verified bearer principal. No request
  body, path, or query field may select another owner.
- FastAPI is the only application boundary allowed to call the service-role RPC.
  `anon` and `authenticated` retain no direct insert, update, delete, or
  truncate authority on `notifications`.
- The subsequent application-table privilege guard also removes reusable
  `REFERENCES` and `TRIGGER` authority, makes `anon` fail closed across the
  complete repo-owned table surface, and leaves the intended owner read plus
  FastAPI/service-role lifecycle boundary unchanged.
- Guest and mock/demo modes use only local example rows, expose no lifecycle
  buttons, and make no Supabase or FastAPI notification call.

## Visible Inbox Read

The authenticated Inbox initially reads the latest 30 owner rows where:

- `dismissed_at` is null; and
- `due_at` is null or no later than the captured current UTC instant.

`Load more` expands the prefix by 30, up to the 1,000-row read ceiling.
`Dismissed` selects rows with a non-null dismissal and resets the prefix.
Browsing waits while a mutation/reconciliation is unresolved.
Rows are ordered by `created_at` descending, then `id` descending. The UI reports that its counts
cover only those loaded rows, using the current list length after filtering or loading more. A stored row proves only that an Inbox item
exists; it does not prove that a Web, local, push, email, or other notification
was delivered.

The strict row projection includes `id`, visible copy and category fields,
`action_url`, `created_at`, `updated_at`, `is_read`, `read_at`, `dismissed_at`,
and `due_at`. Unknown, missing, malformed, naive-timestamp, or internally
inconsistent rows fail the real-data load instead of becoming mock content.
Only the existing internal route allowlist may turn `action_url` into an Open
button.
An allowlisted Open action pushes in-app history, while a direct `/alerts`
deep link uses Today as its Back fallback. Inbox is opened using the main-page
header icon immediately before Settings; its former Settings card is removed.
Back stays available in loading/error states. Neither Back nor Open implicitly
marks a row read or dismissed.

Rows with deterministic generation provenance use the visible label
`Rule-based reminder`. This concise positive provenance replaces repeated
prototype-oriented AI disclaimers and does not weaken strict `llm_used=false`
validation in the delivery contract. Inbox groups use the shared subtle
surface; failure, pending, exact-retry, reload, unread, and dismissed authority
remain visible outside decorative or optional help.

The Inbox identifies the source and loaded scope above three equal-width
counters in one group. The message has the full card width. Below it, actions
for read/unread, dismiss or restore and the allowlisted Open target share
space with provenance and wrap when needed. Tapping the card opens the same
allowlisted target without a lifecycle write; nested controls never activate
the card, including when disabled. Cards without a target stay non-interactive.
Tooltips and accessibility labels name each action; all original item fields
and lifecycle/error/retry behavior remain available.
The empty-list panel is an explicit live semantic container, so its status
remains available to screen readers after dismissal and route reload.

The creation timestamp precedes each stored message. Items at least 24 hours
old are labelled `Earlier` so relative wording is read as historical copy.
This is not an expiry claim: no expiry field exists on this projection. Bodies,
due/provenance dates, unread state and lifecycle actions remain unchanged.

## Lifecycle Endpoint

`POST /v1/notifications/{notification_id}/actions` accepts exactly:

```json
{
  "contract_version": "notification-lifecycle-v1",
  "request_id": "11111111-1111-4111-8111-111111111111",
  "command": "mark_read",
  "expected_updated_at": "2026-07-14T08:30:00Z"
}
```

`request_id` is a client-generated UUID. `command` is exactly `mark_read`,
`mark_unread`, `dismiss`, or `restore`. `expected_updated_at` is the timezone-aware value
from the row on which the user acted. Unknown or coerced fields are rejected.

The exact success response is:

```json
{
  "contract_version": "notification-lifecycle-v1",
  "notification_id": "22222222-2222-4222-8222-222222222222",
  "command": "mark_read",
  "is_read": true,
  "read_at": "2026-07-14T08:31:00Z",
  "dismissed_at": null,
  "updated_at": "2026-07-14T08:31:00Z",
  "replayed": false
}
```

Response timestamps are timezone-aware. `is_read` is true exactly when
`read_at` is non-null, and neither lifecycle timestamp may be newer than
`updated_at`. A dismiss response is always read and has a non-null
`dismissed_at`.

## Command Semantics

| Command | Durable result |
| --- | --- |
| `mark_read` | An active unread row becomes read and receives matching `read_at` and `updated_at`; an already-read active row is an idempotent no-op. |
| `mark_unread` | An active read row becomes unread, clears `read_at`, and advances `updated_at`; an already-unread active row is an idempotent no-op. |
| `dismiss` | The row remains as a read tombstone, receives `dismissed_at`, and disappears from normal Inbox reads. It is not hard-deleted. |
| `restore` | Clear `dismissed_at`, preserving read history and notification identity. Does not generate or deliver a new notification. |

Every state-changing timestamp is strictly later than the row's prior
`updated_at`, including when the database clock would otherwise compare equal.
The schema keeps `is_read`, `read_at`, and `dismissed_at` consistent. Existing
read rows receive a deterministic `read_at` backfill from their previously
persisted update or creation time before those constraints are enabled.

## Retry, Replay, And Conflict Rules

The database keeps one global service-role-only
`notification_action_requests` row per `request_id`. It stores request identity
and the exact result projection, but no notification title or message.

- An exact replay of owner, notification, command, and expected timestamp
  returns the stored result with `replayed=true` and performs no second
  mutation.
- Reusing a request id with any different identity is `409`.
- A current row whose `updated_at` no longer equals `expected_updated_at` is
  `409`; the client must reload before acting on the new state.
- A dismissed row rejects read/unread/dismiss with `409`; only an explicit,
  CAS-protected `restore` makes it visible again. Uncertain restore responses
  retain exact retry identity and require authoritative reload.
- A missing or foreign-owned notification is the same owner-safe `404`.
- FastAPI retries one ambiguous service-role call with the exact same request.
  Two unresolved transport, upstream `5xx`, or invalid-response outcomes become
  explicit outcome-unknown `502`.
- Configuration or non-ambiguous persistence unavailability is `503`; it is
  never reported as a successful local mutation.

Flutter keeps the item and shows a row-scoped pending/error state. An ambiguous
outcome permits only the exact stored request to be retried. Every proven
success, including replay, enters `committedRequiresReload`; the row and its
actions stay locked until Inbox reload proves an at-least-as-new row or the
absence of a dismissed row. A definite conflict offers reload so the stale
expected timestamp is not silently overwritten. The committed-state retry
loads Inbox only and never resends the lifecycle mutation.

The RPC takes the existing owner workflow advisory lock before its request and
row locks. Full-account deletion takes the same owner-first boundary, and the
ledger's composite notification-owner foreign key cascades with its owning
notification.

## Account Export And Deletion

The visible `notifications` rows, including lifecycle timestamps, remain part
of the bounded `account-export-v6` payload. The backend-only
`notification_action_requests` anti-replay ledger is explicitly named as
omitted, just like the Calendar request-identity ledger. Its omission does not
change the exported table count.

Permanent account deletion cascades both stored notifications and their action
request identities in the same owner-locked account-deletion workflow.

## Explicit Non-Claims

- This contract does not generate an Inbox row.
- Existing Reminder settings are not delivery permission and must not silently
  authorize a future delivery channel. Setup neither reads nor writes them.
- Notification Delivery V1 separately defines explicit in-app consent,
  timezone/quiet/category/cap/dedupe guards, local generation, and foreground
  acknowledgement. This lifecycle contract still implies none of those merely
  from a stored row or lifecycle action.
- Browser/system Web notifications, Android notification permission, FCM,
  push-token storage, email, and background delivery remain unimplemented.
- A repository migration is not claimed to be applied to any remote Supabase
  project.

## Verification Boundary

Standard tests cover strict FastAPI and Flutter envelopes, state invariants,
owner derivation, exact ambiguous replay, conflict/error mapping, retained
loaded data, row-scoped retry, loading/empty/error states, accessibility, due
filtering, migration grants, forced RLS, and account export/deletion policy.
Local Supabase and browser verification must additionally prove all three
commands, exact replay, request-id reinterpretation conflict, owner isolation,
direct authenticated DML rejection, dismiss persistence, and disappearance on
reload before this slice is called end-to-end complete.

Flutter lifecycle models reuse framework-neutral exact-key, UUID, boolean, and
aware-timestamp primitives. Command/state coherence, timestamp ordering,
request matching, typed lifecycle failures, and the V1 envelope remain owned by
the Notification feature and are unchanged.

The independent Playwright journey
`e2e/web/journeys/notification-lifecycle.spec.mjs` now proves that complete
boundary through visible Flutter Inbox controls. Its Node-only fixture creates
the owned row with the local service role; Flutter receives only the normal
authenticated client configuration, and both registered Auth users are removed
by exact UUID cleanup.

The FastAPI route now reuses the application-lifespan-owned Supabase HTTP pool.
This does not change Notification ownership, action identity, ambiguous replay,
RPC authority, lifecycle timestamps, dismissal, delivery non-claims, or
account-export/deletion behavior.
