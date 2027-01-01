# Android Focus Protection V1 Contract

## Open-end Focus extension

For canonical `focus-open-end-v1` only, the new activateOpenEndLease bridge starts
an explicit unbounded Focus lease with no deadline. Finite activateLease retains
its arguments. A persisted open-ended flag distinguishes absence from finite
expiry: no expiry alarm, no immediate end=0 overlay dismissal, same-session
reconciliation and emergency-release suppression remain enforced. Finish/Abandon
clear only the matching lease. Missing native capability is reported as partial
protection rather than silently fabricating a timed lease. Phone Lock's independent
Timer/NFC and always-available emergency/Phone paths are unchanged. An open-end
Focus launch leaves its independently selected Phone Lock duration editable.
See the Focus owner for coordinated client/backend/migration compatibility.
Physical Samsung shade/notification/background behavior is not proven by JVM tests.


Customize adds bounded `accent` (`theme`, `mint`, `blue`, `violet`, `rose`) and
`layout` (`compact`, `balanced`, `spacious`) fields to the existing custom map.
Missing fields retain theme/balanced defaults. Its native draft preview uses the
same renderer as the overlay, six icon choices, four backgrounds, unchanged
title/message limits and Return delays. Save stays outside the scroll area.
Cancel writes nothing; native revision and Strict/Focus edit locks still apply.

Status: implemented repository boundary, 2026-08-01.

## Phone Lock (additive device-local mode)

Inactive setup must not dead-end on a disabled review button: missing protection
or Accessibility offers the existing Permissions & limits page, and returning
rechecks native readiness without discarding the draft. Pull-to-refresh also
rechecks inactive status. Optional additive native `protectionEnabled`,
`accessibilityEnabled` and `phoneAvailable` diagnostics identify the missing step;
older hosts keep the generic setup hint. Only native `ready` authorizes review,
and native start rechecks every existing safety gate. Missing NFC/chip proof still
cannot start a lock. Neither configuration nor permissions are enabled silently.

Allowed apps uses the shared device-local app picker. It checks the current
installed-app disclosure before catalog access. If that disclosure is missing,
the user can decline or explicitly agree. Re-read protection settings before
merging only the disclosure version and require a confirmed configuration.
An unavailable status or active Focus lease blocks the consent change.
Choosing apps updates the Phone lock draft only. It never grants Android
permissions, starts a lock or changes existing blocking plans.

Plans has a separate Phone lock entry below Block now. Focus setup has an optional,
initially off entry immediately before Start. Both open the same theme-owned 92%
sheet; ordinary scrolling never dismisses it. Focus setup returns a reviewed draft
without activating Android. Only a successful canonical Focus start activates the
chosen lock; Timer uses that session's actual start plus planned duration. A failed
native activation reports that Focus is running without Phone lock and offers a
same-session retry, never another Focus start. Existing Focus records, plan OR rules,
Discipline, analysis and cloud contracts are unchanged.

Phone lock uses private `mylifegraph_phone_lock_v1` preferences and additive methods
on the existing `blocking-plans-v2` channel. Timer and NFC are explicit alternatives;
there is no automatic NFC selection. The native renderer is shared by its
Accessibility overlay and non-exported control Activity and uses the saved appearance
theme. Ordinary apps and Home are blocked unless explicitly allowed. System UI,
Settings, permission controllers, keyboards, MyLifeGraph's native control flow,
phone/default dialer, resolved call UI and alarms stay available. MainActivity
redirects to the native control screen while active. The Phone / Emergency action
opens the system dialer without placing any call. Starting requires an available
dialer, enabled app protection and Accessibility. This is consumer self-control,
not a device-owner/kiosk, uninstall-proof or OEM-survival guarantee.

All saved chip identities are snapshotted natively at NFC activation. A saved backup
can unlock; subsequent chip enrollment/replacement does not replace the running
lock's accepted identities. Android Reader Mode skips NDEF and retains contact
ownership until removal. A cancelled, wrong or stale-session scan cannot unlock.
Recovery is disclosed in the start review: a saved backup or an explicit 15-minute
background wait. Repeated recovery requests cannot restart/shorten that deadline.
There is no immediate recovery/replacement bypass. Physical RF and OEM behavior
require separate device acceptance.

Phone lock remains independent from Finish/Abandon, Discipline release and ordinary
Blocking emergency release. Same-request retries never extend or resurrect it.
Timers/recovery use elapsed time during a boot, then rebase bounded remaining wall
time after reboot. Expiry, reads, service ticks and an inexact Android alarm reconcile
the same persisted deadline. Expiry is automatic and does not finish a Focus record.
Screen-off hides the overlay; a foreground event after unlocking restores the lock.
Phone/system exits remain reachable, including when a scan or recovery is pending.

Normal Focus countdown notifications are separately described in
[Notification Delivery](notification-delivery-v1-contract.md#local-android-focus-timer).

## Named Blocking Plans V2

The current Android surface is **App blocking**, reached from the header shield
or existing Settings entry. Its four local tabs are Plans, Strict, Insights and
Customize. This route hides the main shell navigation to avoid stacked bars.
Flutter uses existing themes, icon, spacing and surface tokens.
The header keeps only Permissions & limits at the right. Top-edge pull-to-refresh
uses a theme-owned progress indicator on all four local tabs, including short
contents. It reads local native status, additionally reloading usage on Insights;
it makes no cloud call or Strict visibility change. Explicit refresh is
single-flight and suppressed during writes, editors and active plan reordering.
Failed reads retain the previous view and can be retried with another pull.
Compact plan cards open their editor on one tap when editable. Pending operations
ignore repeat taps rather than opening a fallback overview. Locked taps show a
short Strict/Focus hint; read-only Details remains an explicit plan-menu action.
Dedicated six-dot handles reorder plans, with
accessible Move up/down menu alternatives. Hold the handle for 500 milliseconds to
arm dragging; only a successfully armed drag uses the saved subtle-haptic
preference. Earlier swipes remain ordinary scrolling. Plans use one page-owned
sliver viewport so edge dragging can reach offscreen cards. The saved plan-array order is
presentation-only: it never changes OR-combined enforcement. Reordering uses
the opening revision and preserves the prior view on failure. Its native
`reorder` command accepts only `revision` and an exact ID permutation, retaining
every saved definition/customization; it may run under Strict or a Focus lease
without permitting rule edits. Edit, Pause,
Resume and temporary Pause replace a plan in place rather than moving it.
The selected local tab adds a quiet palette-owned pill behind its unchanged
icon/label and selected semantics; large text retains the two-column wrap.
The four destinations share one navigation surface. In Liquid Glass the
selected destination has a violet highlight. Unselected destinations, the
Plans Add action and the per-plan options menu omit decorative glass sheen.
Keyboard focus, pressed feedback and touch targets still use the theme.
Plan cards show short rule labels, native active status, a finite end for
single-rule timers/weekly windows, or daily allowance remaining. Missing usage
access is unavailable, not unused allowance. Combined OR rules conservatively
retain Active rather than promising one rule's end is the end of protection.
Details/editors show every stored weekly window, with start weekdays, local wall
times and an explicit next-day end where needed. `Device time` distinguishes
these native schedules from profile-timezone Planner facts; no inferred or
example windows are displayed.
Detailed weekly clock/text groups wrap without dropping weekdays or overnight
information. Compact cards retain status pills, target counts and plan menus.
Customize embeds a bounded interactive Android preview
using the same `BlockingScreenView` as the app Accessibility overlay. Its timer
and Return replay are preview-local: no rules, attempts, lease or release change.
Changing saved appearance recreates the view. Unsupported/web surfaces retain a
clearly labelled approximate Flutter preview and matching centered edit action.
The embedded Android preview accepts taps, while vertical drags belong to the
containing page rather than its native inner scroller. Its Customize action is
above the tall preview so editing remains reachable on short screens. The actual
blocking overlay retains its native scrolling and return authority unchanged.
The native effective `active` flag uses the semantic danger-red accent on the
rim, icon and status pill: targets are currently blocked. Native `tracking`
uses semantic success green when a daily allowance remains. Effective blocking
takes precedence over tracking when an independent OR rule is active. An explicit
shield/status pill supplements color. Paused, expired and scheduled cards remain
neutral. Neither remaining minutes, a saved rule nor an enabled plan alone claims
working protection: native master, Accessibility, usage and effective-target
gates still apply. Presentation does not synthesize either native status flag.

`blocking-plans-v2` is a device-channel contract, not FastAPI/Supabase. It has
explicit registry coverage because its named constants are Kotlin/Dart, not
Flutter/FastAPI. The private `com.mylifegraph.app/blocking_v2` channel returns
that version; Flutter rejects incompatible responses. V1 Focus lease/DND
channels remain unchanged. No cloud table, route, upload or analysis input is added.

### Plan authority and compatibility

Plans hold id/name/icon, app/domain sets, enabled/paused state, up to twelve
weekly windows, a timer, shared daily minute budget, Focus and Always selections.
Rules combine with OR; overlapping plans also combine with OR. Editing,
pausing or deleting one cannot clear another. When duplicating a plan,
the editor keeps complete graphemes within the existing name prefix limit
before adding the copy suffix. Menus provide Details, Edit, Duplicate,
Pause/Resume, ten-minute pause and confirmed Delete. Block now creates a
normal plan with an initial one-hour timer; custom timers/budgets accept
1–1440 minutes. Names are limited to sixty characters. Weekly windows retain
V1 device-zone/DST, overnight/start-day and exclusive-end semantics. Focus
uses only the existing real lease; no synthetic session is created.

Native writes validate targets/rules, exclude essential packages and reject
stale revisions. A plan editor starts with its opening revision. It advances
that expectation only for its own confirmed website or usage consent when the
native reply increments it by exactly one. A refresh never advances it.
Cancelling discards the plan draft and leaves separately granted access intact.
Opening Edit from a retained detail resolves its ID against the current status
snapshot; removed IDs cannot be recreated. The resolved definitions stay fixed
while the catalog loads and throughout saving.
After catalog consent, the editor opens without awaiting installed-app enumeration.
Its existing Rules/name/site draft stays usable while Apps loads asynchronously;
failure exposes Retry inside Apps and does not erase selected package IDs or drafts.
Late catalog success/failure after closing is ignored. The editor retains all
persistence/Strict/Focus guards.
The modal uses a fixed 92% height and ordinary section/target scrolling. A deliberate
100px downward pull may dismiss only when the gesture starts with both the active
target list and section at their top. Returning to the top during the same gesture
cannot dismiss it; saving disables dismissal. Close/Back retain existing semantics.
Plan Rules/Apps/Websites and Customize Content/Style/Delay support horizontal
content swipes through the existing root pager: finger-follow, settlement,
directional order, reduced-motion policy and focused-text/nested-scroll ownership
are reused. Section tabs stay selected in sync; kept-alive sections retain their
independent scroll positions and unsaved inputs. Neither an offscreen section nor
a horizontal/diagonal movement can trigger the vertical pull-to-close action.
Customize shares the same top-start-only dismissal guard and save protection;
its actual blocking overlay and expanded native preview keep their own behavior.
Save sheets remain open on failure and cannot be dragged away during persistence.
Revoked website/usage access stops enforcement/observation, not plan management:
unchanged retained targets and budgets can be saved, reduced, paused or deleted;
new website targets and new/increased budgets require the relevant access.
`mylifegraph_blocking_v2` private preferences hold plans, website/usage consent,
Strict, customization and local counters. Until first plan save, read-only
compatibility projects V1 selections into named plans preserving each app's
Focus/weekly/Always/timer choices. First save establishes V2 authority without
deleting V1 settings or lease/DND state. Thereafter legacy Permissions manages
master/app-blocking/DND switches only; named plans own targets and rules.
Active Focus leases still prevent configuration changes. Master, app-blocking
and granted Accessibility gate protection/status.

Rapid Add/catalog and Strict Wi-Fi/NFC setup opens are single-flight, including
repeated taps before the next rendered frame. Status and usage loads have independent
generation guards, including failures; denied usage is unavailable, never zero.
Editors retain drafts after failed persistence and freeze focused keyboard input
while saving. Strict setup advances its expected revision only for its own
successful enrollment, not unrelated page reloads. Foreground refresh tracks timer,
pause, budget and weekly boundaries and stops on background/disposal. Expired
timer-only plans say `Expired`, not `Scheduled`. Active status requires an effective
app or consented website target as well as the protection gates.

Legacy selections above the new-plan bounds remain compatible without discarded
targets or truncated labels: an existing set above one hundred plans can be
retained/reduced, but cannot add new IDs until it is within that bound. Existing
overlength names/IDs/packages are grandfathered only unchanged; new values retain
the normal V2 bounds.

The disclosed launcher picker uses native icons, search, Clear, Social media,
and Games (Android-declared category). Its bounded, independently scrolling list
uses separate Rules, Apps and Websites editor sections; a fixed footer retains
the Apps shortcut, selection count and Save above keyboard/navigation insets. Checks use the
current theme's primary/on-primary contrast. Preset chips reflect whether all
their installed apps are selected; tapping remains additive and never removes
manual choices. Section changes and search preserve the draft; only Save persists it.
The editor measures only newly added preset members when preserving the
viewport. Repeating an already complete preset keeps the selection and scroll
offset unchanged. The reading anchor includes a partially visible first row
when selected items move to the top or back into the list.
Android's limits apply independently to apps and websites
(500 each) and to the normalized host (253 characters). Validation leaves the
draft editable. When usage access has been revoked, a retained budget can
only cover previously saved targets. New ones require access or removing
the budget. Android still rechecks the grant and revision on save.
Missing categories are not guessed. Domains match exact host or subdomain boundaries.
Existing bare hosts retain whole-site behavior. The editor accepts known site
names and offers a whole host, section or more specific path for pasted URLs.
The selected path matches that case-sensitive segment and its descendants.
For example, /shorts also matches /shorts/abc but never /shortstuff. Queries
and fragments do not participate. Narrowing a covering rule replaces it only
in the edited plan, with one notice before selection. Path rules require a
visible supported browser address, and do not target the native video app.
The existing local site list holds the chosen targets, never a browsing log.
Optional category suggestions never silently select websites. The editor snapshots
selected targets first immediately after every selection, preserving the original
catalog/domain order inside both groups. Deselecting returns a target to that
order. Apps and websites share visible-row anchoring: a mid-list selection or
additive preset moves targets, not the user's viewport. Near the new end, bounded
trailing space preserves the anchor instead of pulling it upwards. Temporary
anchor space is discarded when search/category result IDs change. Rapid selections
before a layout frame exclude all moving rows from the viewport anchor. Explicit
search/category changes may change the visible result set. App row sizes and
picker bounds are unchanged; selected targets remain visible through filtering.
Websites use checkbox rows, local bundled marks for known hosts and a globe fallback;
no external favicon requests expose the user's domain list. Custom normalized domains
and unchecked draft rows remain available. Social media and Video switch suggestions.
Known marks use pinned Simple Icons brand geometry (attribution in
`apps/mobile/assets/brand/WEBSITE-MARKS.md`), not hand-drawn approximations.
Only exact hosts and real subdomains match; unknown/lookalike hosts retain the
neutral globe. App rows continue displaying the installed PackageManager PNG,
bound to package ID through every selection reorder; missing/invalid images
fall back safely. Website glyphs never replace installed-app artwork.

The plan name and six existing icons remain editable in the compact header/icon
dialog; short/keyboard layouts let the name scroll. Each section retains its
draft and scroll position. Rules / Apps / Websites use the same icon-and-label
selector as Customize, with adjustment, app-grid and globe icons respectively;
counts and selection semantics are unchanged. Customize uses Content, Style and
Delay sections with
the same title/message limits, six icons, five accents, three layouts, four
backgrounds and existing delay values. Its compact same-renderer preview can be
expanded; on short large-text/keyboard layouts the expand action keeps the full
preview reachable without squeezing out the controls. The labelled desktop/web
approximation has an isolated theme background, not text showing through from
the underlying page. Save/failure/Cancel and unknown stored appearance keys are
unchanged. No native policy, wire version, lease, consent or persisted format changes.

Rules uses separate Time windows and Shared daily budget toggles. Existing saved
rules reopen enabled; unused rules start disabled. Disabled controls hide their
details and Save omits those rules, while switching back on restores their draft.
Explicitly enabling a new budget suggests 45 minutes; it is persisted only on Save.
Websites and Rules offer the same separate disclosure flows as Plans. Usage
settings open only after consent if Android access is still missing. Returning
refreshes the grants without replacing the draft or enabling a budget. Missing
base protection links to Permissions & limits. These paths include Block now.
Revoked usage access still permits retaining/reducing an existing budget, never
increasing it. Revoked website access permits retaining/reducing saved domains,
never adding new ones. Block now remains in Rules below a thin divider; Focus,
Always, overnight scheduling, validation and failed-save retention are unchanged.

### Local timer notifications

Saved, enabled, unpaused plans with a future timer show their name and Android's
live countdown in a separate silent `Blocking timers` notification channel.
The large artwork decodes the dedicated PNG drawable, not adaptive launcher XML;
the small status-bar icon remains the monochrome graph required by Android.
Master/app protection, Accessibility and effective app/consented-site targets
must still be available. Multiple plans use independent stable notification tags;
pause, deletion, disable, consent/access loss and expiry remove only this feature's
notifications. A tap opens MyLifeGraph, with no command or Strict shortcut.
Android 13+ notification permission is requested once after saving a timer;
denial leaves the saved plan and enforcement unchanged. Users can disable the
channel in Android notification settings independently of Cloud push consent.

The OS chronometer renders seconds, not per-second notify calls. Existing service
ticks, mutation/resume, clock/package/boot broadcasts and an inexact expiry alarm
reconcile persisted truth. API 26+ also sets a notification timeout. On API 24–25,
hard process death/Doze can delay cleanup until an allowed alarm/service/app path.
Clock changes rebuild the countdown; no fixed timezone offset is used.
Plan names are private on the lockscreen, with generic public copy.
The device-only `showBlockingTimersInDnd` preference defaults to true when
absent. An older client omitting it on save preserves the current value.
It applies only to the silent `mylifegraph-blocking-timers-v1` channel used by
timed plans and the foreground budget. With protection and app blocking enabled,
Android 8+ can grant a priority-mode exception with Notification Policy access
on an unmodified silent channel. The app does not replace a channel, raise its
importance, change global DND, or change the Focus rule. Settings reads the
effective channel back and links to the channel if Android requires action.
Android 7, restrictive modes, OEM settings and Focus silencing on Android 15+
can limit visibility. Off suppresses the timer in active or unknown filters,
even if the channel has a manual exception. Reconciliation restores eligible
timers after DND using the original deadline or usage, preserving per-visit
dismissal. No FCM, Supabase row, Focus timer, analysis or enforcement change.

### Usage budgets and charts

Window-state events use Android window ID/type metadata to distinguish real
application windows from foreign Accessibility/system/keyboard overlays.
Confirmed foreign overlay events neither replace the remembered foreground app
or browser host nor advance its observation timestamp. System UI keeps its
existing safety/shade behavior; application windows and unavailable/unknown
metadata retain normal app-change handling. Up to thirty-two transient window
IDs are kept process-locally for removal events; application reuse clears an ID.
While the app block screen is visible, Samsung Smart Capture window and
usage-recovery events and System UI screenshot classes preserve the current
screen and deadline. Notification shade and phone transitions retain their
existing handling. Unknown OEM screenshot events need device verification.
The existing Accessibility capability enables interactive-window metadata, but
this path never queries roots, sources, titles, text or other screen contents.
No package-specific AppBlock exemption, permission request, upload or usage
arithmetic change is introduced. OEM events without identifiable window metadata
and the reported cross-app five-minute usage difference still need device evidence.

On Accessibility connection/reconnection and normal ticks, enabled app protection
can recover a missed foreground transition from the existing consented UsageEvents
read. The same five-second daily cache is reused, not a new per-event history scan.
Only newer resumed-activity evidence may replace a remembered window event;
MyLifeGraph/System UI, unknown evidence, screen-off and locked-device states do
not restore a blocked target. Real MyLifeGraph resume remains authoritative.
Recovery clears old browser-host meter/display state. No foreground nodes or
additional screen content are queried, and denied Usage Access has no fallback.
An accepted recovered package transition also re-evaluates the overlay in legacy
Focus-only mode; remembering the app without enforcing its active lease is not
sufficient. Unchanged/rejected recovery preserves the existing Focus behavior,
and the periodic schedule cadence and permission gates remain unchanged.
Without that optional access, protection still relies on the existing window
events; exact restart-time/OEM survival is not guaranteed. The boot receiver and
persisted rules remain unchanged; Android permits startup after first unlock.

The foreground daily-budget notification keeps its remembered app through System
UI and MyLifeGraph-generated notification window events; actual MyLifeGraph entry
is reported separately by Activity resume. Closing the notification shade is not
a dismissal. The allowance notification is dismissible, and its explicit Android
delete callback suppresses redisplay for the current app/plan visit. Its opaque
process-instance/visit token prevents an old callback from dismissing another app,
a later visit to the same app, or a restarted process's timer. Leaving that visit resets suppression;
expiry, permission/protection loss and real app exit still remove the display.
This session is process-local, not a durable notification preference. Restarting
the service/process may show the optional display again. Rule enforcement is
unaffected. Physical OEM shade behavior remains a separate acceptance check.
Consented website-budget display retains its last observed host through shade
windows, while observation/metering never queries an unrelated System UI root.
Real browser-host changes refresh it; actual app exit clears it.

Budgets require separately disclosed Android Usage Access. Native reduction
tracks resumed activity classes through the public UsageEvents API. The latest
resumed package owns the interval, but multiple resumed classes in that package
count once until the last class pauses. Pausing a newer class does not drop time
while another remains resumed; duplicates and unrelated pauses do not add time.
The reducer clips to the current
device-local day and stops at screen-off. Denied access is not zero usage and
cannot authorize a budget. App usage refreshes within five seconds while the
service runs. Today/Week/Month ranges use calendar days, not fixed 24-hour
offsets. OS foreground history is not proof of attention and may include time
under an accessibility overlay. Same-class multi-window instances cannot be
distinguished by this public API. Histories remain on-device.

Website budget time measures only observable foreground time for selected
budget domains **since both website and usage consent/access**, not reconstructed historical or universal
browser usage. Hidden/unsupported address bars cannot be metered. When a browser
is an app target, its site time is not added again. Usage buckets cover only
configured targets for at most thirty-two days. A configured path can have
its own bucket. Never persist visited links, query strings or fragments as
usage data. Matching overlapping rules must not double-charge time. Site
persistence batches at five seconds and flushes on service interruption or
destruction; abrupt process death may lose the last unflushed interval.
Returning to MyLifeGraph clears browser meter state. Attempts count blocking
entries, not every redraw, with today/total counters.
Usage charts display a range total from the returned daily measurements.
Within one Insights visit, repeated requests for the current period share
one pending read. A 30-second UI timeout allows retry. A late reply cannot
replace a newer result or populate a different period. This deadline does
not affect native enforcement or the daily budget. Every accepted native
snapshot that reports lost usage access clears chart data, pending result
eligibility and usage errors, even when received while switching tabs.
Returning to a non-Discipline tab from system UI still refreshes protection
and plan status. Animation frames outside Discipline do not repeat the tab's
visibility command. Discipline continues to report movement and lifecycle
changes to the native unlock guard.
Today/Week additionally show each daily magnitude directly; enlarged text wraps
dated values rather than shrinking them. Month keeps its thirty bars and
individual accessible tooltips, with a compact total and peak scale instead of
thirty cramped value labels. App rows, totals, peaks and daily labels share
compact measured durations (`30m`, `2h 30m`, `1d 9h 20m`), using the largest
applicable units and up to three components without changing stored milliseconds.
These are elapsed days of 24 hours, not calendar-day or timezone arithmetic.
Durations use the measured whole seconds/minutes,
with a nonzero subsecond value shown as `<1s`; unavailable data remains unavailable.
Insights app rows reuse the catalog's local PackageManager PNG renderer (64px
source on the existing worker). The optional base64 `icon` field is additive to
`insights.apps`: missing, uninstalled or failed icons return an empty string;
older responses may omit it. Flutter retains its existing IconTheme-sized
leading slot, spacing and generic fallback for absent or invalid images. No full
catalog/extra consent, remote icon lookup or cloud upload is introduced, and
the bounded top-twenty ranking, measurements and channel version stay unchanged.
Plans omits the redundant permanent browser list; the explicit website-consent
dialog still explains address-bar-only detection, unsupported/hidden bars and
no page-content or browsing-data upload.

### Discipline (native Strict) and customization

Visible copy calls Strict `Discipline mode`; native identifiers/wire keys remain
unchanged. `Quick Block` is now `Block now`, retaining the same one-hour action.
Unlock method's right chevron opens a dedicated Unlock settings page, then its
method row opens the existing editable conditions on a dedicated page. Named
NFC chip enrollment/removal, Wi-Fi, charger, wait, save/retry and consent remain.
Stay on screen defaults **off** for fresh/disabled configurations. The setting
can be changed only with Discipline fully disabled and no active Focus lease;
a temporary release is not permission to change it. Native revision/authority
checks persist the policy, and normal method saves cannot silently replace it.
Already-enabled legacy configurations without the field retain their previous
stay-required behavior until disabled/configured, avoiding an implicit weakening.

The Strict status ornament keeps its lock fixed while a theme-owned light arc
turns once per four seconds only while actually locked. This is decoration,
not unlock progress; the existing labelled countdown remains authoritative.
Reduced Motion freezes the ring. Hidden routes, other tabs and inactive app
lifecycle stop its ticker; disposal releases the controller and observer.
The user-approved feature-local motion does not change any rule or permission.

Strict guards weakening mutations natively, including V1 master/configuration,
emergency and app-blocking release. Unlock requirements combine with AND:
immediate or 10s/30s/1m/3m/5m/10m/15m wait, connected charger, enrolled current
Wi-Fi name and enrolled NFC tag. Wi-Fi setup requests location permission to
obtain an unredacted SSID; unknown/disconnected networks fail closed. During an
authorized editing window, a retained Wi-Fi condition can still be removed
while disconnected; adding or re-enabling it requires an available SSID. NFC
enrollment requires two matching scans; changing IDs are rejected. The
in-app reader dialog (enrollment as well as verification) retains Strict-screen
visibility before reader mode starts, so opening it cannot cancel its own scan.
Background/route exit still cancels. Empty and previously written tags work
without reading/writing their payload; an empty or changing UID is rejected.
Setup explains both scans. If protection/master or Accessibility is missing,
the primary setup action opens Permissions & limits rather than attempting
Strict activation. Native prerequisite checks stay authoritative. Platform
failures show their readable message, not a raw channel exception.
NFC registration is additive: up to eight named chips, with duplicate hashes
ignored. The former single `nfc_hash` is read as `Main chip` without a read-side
write; chip mutations persist `nfc_tags` plus an atomic first-chip `nfc_hash`
mirror for older-APK unlock compatibility (removed only when the list is empty).
The named list remains authoritative in this implementation; this does not
promise bidirectional named-list editing through an older APK.
Status exposes only opaque IDs/names, never tag hashes. Add/remove commands
recheck Strict/Focus edit authority and the supplied opening revision at commit.
Removing the last chip while enabled Strict requires NFC is rejected: add a
replacement first or disable that requirement while authorized. The owner-approved
`Lost NFC chip?` recovery deliberately allows enrolling a replacement while locked
NFC Discipline is enabled. It is self-control recovery, not strong authentication:
anyone with access to this screen can enroll a chip. The opening revision and
foreground Discipline screen are rechecked at commit. Two matching physical
contacts are required. Registration alone never supplies unlock proof or changes
wait, charger, Wi-Fi, plans or active Focus. Existing chips remain valid; at the
eight-chip limit the user must explicitly select one lost chip to replace atomically.
The replacement picker wraps long names so the distinguishing part remains
readable. A blank chip name cannot start a scan. Opening the name dialog
retains the editor's admission guard without showing a background save spinner.
Duplicate scans never remove the selected chip. Other settings remain protected.
Blank/written tag contents are neither read nor overwritten.
One reader session accepts each physical contact once; enrollment requires
an Android removal callback between its two matching scans. After recognition,
reader ownership plus `NfcAdapter.ignore` (500ms removal debounce) is retained
until removal or actual app exit/disposal, preventing immediate normal Android
tag redispatch while held. Pending scans time out after 30s; a completed held
scan does not remain a pending reply. Adapter refusal fails visibly and is
retryable. Ready verification completes natively in the same turn as its proof;
remaining waits/conditions and the configured stay policy still apply. A completed unlock
is not undone by later scan callbacks. Hardware/OEM acceptance is separate.
Only the tag-ID hash and user-assigned name are stored. SSIDs and NFC IDs are self-control checks, not strong
authentication. Unlock requests use monotonic time/boot identity. Starting a
request or NFC reader still requires the visible foreground Discipline screen.
At deliberate request/scan admission, Android reconciles cached resume/focus
callbacks with the actual Activity RESUMED state, window focus and unlocked
screen. The independent Flutter route-visibility guard is retained: current
host facts cannot authorize a hidden Discipline route or a background request.
Flutter also binds delayed request/reader admission to the uninterrupted screen
visit and the originating route. Leaving and returning before a visibility reply
does not revive that start; ordinary refresh does not cancel it. NFC enrollment
uses its current Unlock method route, not the covered Blocking page. Opening an
unrelated route while admission is pending invalidates it. This does not cancel
an already admitted background-enabled countdown.
When Stay on screen is on, actual tab/route exit, Home/background, screen lock or
Activity recreation cancels the request and NFC proof. Notification-shade/window
focus loss only suspends foreground completion; it does not reset the request.
The countdown shows `Stay on this screen` / `Leaving resets the timer.` only for
that policy. `Stay focused` deliberately cancels either kind of request without
disabling Discipline. Returning after cancellation requires another Unblock.
When Stay on screen is off, a deliberate request survives those navigation and
lifecycle changes. Accessibility-service ticks and an explicit non-exported
inexact allow-idle alarm reconcile it natively, checking the same conditions and
intent; neither starts a request. Doze/OEM scheduling or force-stop can delay
completion: no exact background-time guarantee is made. Reboot/unknown boot
never credits elapsed time or unlocks; a new deliberate request is required.
The in-app NFC scan dialog belongs to the same visible unlock screen. While it
is pending, the underlying page hides countdown/status/Stay focused controls.
Explicit verification Cancel first cancels the unlock request, then stops the
reader, returning to locked Unblock without an expected scan-cancel error.
Enrollment Cancel does not cancel an unrelated unlock request. Successful scan
closure preserves any remaining configured wait and other AND conditions.
The Stay on screen warning appears only during a positive remaining wait;
immediate NFC verification does not show a timer warning. Backgrounding stops the reader and cancels a
stay-required request, but retains a background-enabled request.
Completion rechecks all
conditions natively and consumes recent NFC proof. `Unblock` first opens a
compact choice: `15 minutes` or `Turn off Discipline`. Cancelling starts nothing;
choosing starts the monotonic request with immutable `temporary`/`off` intent.
Missing intent retains the legacy temporary behavior. Duplicate requests with
the same intent preserve the deadline; a different intent is rejected.
Flutter polls only on the foreground visible Discipline screen and invokes
`tryFinishUnlock` automatically after zero. Stay-required suspended focus or
unmet charger/Wi-Fi/NFC conditions return unchanged status, not completion.
Background completion never bypasses fresh NFC, configured conditions or Focus.
Temporary completion permits changes for fifteen minutes, then relocks; Lock
now closes the window. Permanent completion disables Strict while preserving
plans, customization and configured unlock requirements; the active-Focus
configuration guard still applies. Neither choice releases blocked apps/rules.
Enabling Strict clears the old request and locks indefinitely; no unlock countdown
starts until the explicit `Unblock` action. Before that request, the surface shows
only Active, the configured method and Unblock, not a countdown, completion button
or NFC scan. After choosing, a required NFC scan opens automatically in the
same visible unlock flow, without an extra Scan tap. Wait, fresh NFC proof and
other configured native conditions still apply; there is no second completion button.
Merely waiting without a request, refreshing or reopening cannot start a request.
Late pre-exit command/status
responses cannot restore cancelled countdowns in Flutter. Duplicate requests preserve its
original deadline. A request is valid only with a known matching boot identity and
a non-future monotonic start; unknown boot cannot start a new request. Invalid or
rebooted requests require a new deliberate Unblock; no elapsed time is credited.
Emergency release requires Strict to be **disabled**, not merely temporarily
unlocked for editing. Both native release entry points recheck this condition;
the overlay hides the emergency control while Strict is enabled. Ordinary
countdown Return remains available and never unlocks Strict or releases rules.
The existing Unlock method summary uses compact minute units for full minutes,
seconds for short waits and both units for a remainder; zero is `Immediate`.
Its charger/Wi-Fi/NFC requirements remain visible on that same summary line.
No additional explanatory line is added; the existing Limits disclosure remains.
Discipline buttons retain all commands with equal full width, at least 48px height,
oval corners and 12px spacing. Configure is outlined beneath the primary
Lock now action. Pending NFC scan is separated from its timer and status;
Unlock choices remain stacked in a compact scrollable dialog. The Wait dropdown
constrains its selected value to available width, including large-text layouts.
Permission/tag launch failures clear their pending reply before retry; completion
and cancellation consume the reply once even if driver cleanup fails. Strict
configuration shares the same active-Focus edit boundary as plan configuration.

Strict does not prevent canonical Focus Finish, expiry, DND cleanup, calls,
alarms, Android Settings or uninstall. Customize saves title/message,
fixed decorative icon, Liquid Glass/Dark/Light/Space background and return delay
0/1/3/5/10/15/20 seconds or 1/3/5/10/15 minutes. Native app overlays and website
pages apply these choices. The app overlay and Android preview share native
icons, text, bounded palette and scrollable layout, with system-bar/cutout insets.
The six saved icon IDs (shield, work, games, social, sleep, study) resolve to
fixed outline vectors, not font-symbol substitutes. Native preview/overlay and
the offline website SVG use the same path definitions and theme foreground.
The independent `glass` tone follows the default violet palette on the native
block and Phone Lock screens. The Flutter Legacy preference is local to app
appearance and adds no new blocking-policy tone.
All four saved backgrounds remain independent Customize choices; reopening
restores the selected icon/background without changing protection authority.
They do not claim Flutter's blur compositor. The website's existing offline
document remains a separate renderer, not the exact Customize app preview.
On web/desktop, Customize shows a clearly labelled, read-only illustrative
preview using the same saved choices; it does not pretend to be a native
Android surface or run a real return timer. Long text remains scrollable.

An app-blocking attempt owns one finite monotonic `BlockReturnDelay`. Home or
opening MyLifeGraph retains that screen until its oval Return control is used;
switching between blocked targets/redraws does not restart or extend the wait.
The fill progresses left-to-right, snaps to ready at expiry and respects Android
animation settings. Progress ticks at 100ms; rule/expiry checks are bounded to
one second. Return rechecks the deadline in the service, consumes the attempt,
opens MyLifeGraph directly and retains the overlay until a safe foreground
transition (Home fallback on launch failure). No target exception, Focus completion or Strict change occurs.
Master-off/source expiry clears the screen; phone, alarms, Settings and other
unblocked apps remain safe exits. System UI may hide the overlay without
resetting the deadline. Home is never globally blocked without a pending attempt.
Interrupt/destroy/dispose remove callbacks and animations. This is self-control,
not kiosk security: OS permission revocation, uninstall and OEM lifecycle cannot
be made tamper-proof. Installed-device evidence remains a separate requirement.

### Optional website observation

The XML declares window-content capability, but **no node query runs without
separate website consent**. Runtime content events and resource-ID reporting
activate only with consent, website targets and enabled app protection. Turning
either consent off from Plans stops that observation or usage reads; Strict
and active Focus guards still apply. Saved plan definitions are retained.
Package-only protection works
without consent. Exact package/resource-ID adapters target Chrome/Beta, Edge,
Brave, Firefox and Samsung Internet. These require installed-device verification
and may change with browser updates. Hidden bars, focused editable searches and
other browsers are not promised support. Page contents/messages/clicks and
arbitrary node text are never inspected or uploaded.

Chrome's observed English `Connection is not secure` suffix in its unfocused
allowlisted URL bar is removed before host validation and neutralization.
This narrow adapter does not relax saved-domain validation, parse search text,
or inspect page content. Other browser/localized annotations remain unverified.

Whole-browser app rules take precedence over domain handling. Matching domains
open non-exported `LocalBlockPageActivity`: an offline WebView document with
JavaScript, network, file and content access off, escaped user text and rejected
navigation. Return and Back/predictive Back go Home. Before opening that page,
a bounded current-browser/current-window operation attempts to navigate the
denied tab to `about:blank`, a local browser document with no server/network
destination. Only allowlisted address-bar/editor IDs are queried. It clicks an
unfocused bar, requires a focused editable field still naming the denied host
(or the empty/hint-only editor the browser opened after our own focus
for a whole-domain rule). Path rules require the denied path to still match.
The operation requires
advertised IME submit support before setting the fixed neutral address,
then submits and verifies a non-editing neutral address. No arbitrary URL,
keyboard injection, page-content query, tab enumeration or broad click traversal.
The operation ends after five seconds, cancels on package/window/consent/rule
changes and retains normal blocking on unsupported/failed actions. API 30+ and
browser-provided IME support are required for automatic navigation; other cases
retain the offline page/Home route and do not claim a rewritten tab.
Below API 30 the offline screen opens immediately without focusing the editor.
A different visible non-editing host in the same window cancels the previous
operation and triggers a new rule check. A domain denial sends no media key
to the entire browser. Replacing the document is what interrupts its playback.
Real return to MyLifeGraph clears the duplicate-launch guard so a new denied
browser entry is checked again. Whole-browser app rules still take precedence.
No VPN/DNS filtering or temporary domain permission is introduced.
App overlay Return waits for its existing monotonic delay and launches the
single-top MainActivity directly. A real resume confirms return. Home is a
fallback if launch fails. No delayed relaunch can steal focus from a later app.
Queued origin events cannot start another attempt during that transition;
the existing Return button stays retryable. Other foreground apps are immediately
checked against their own rules. Failed Home navigation retains the attempt
for retry; no force-stop, lease release or Strict/rule mutation.
The offline Activity uses the existing AndroidX back dispatcher for both legacy
and predictive Back, preserving its monotonic return countdown.

Build/unit tests do not prove installed-device Accessibility, OEM survival,
browser adapters, NFC/Wi-Fi, calls or alarms. Evidence belongs in
`docs/verification.md`.

## Product Boundary

Focus Protection V1 is optional, Android-only and device-local. Its default
mode follows the real authenticated `focus_sessions` lifecycle; explicitly
chosen weekly/always app blocking runs independently. It is off by default and is not
shown on web, non-Android platforms, guest sessions, demo accounts, or mock-data
runs. The direct `/settings/focus-protection` route returns to Settings when
either the Android or synced-account capability is absent.

The canonical Focus session remains authoritative. Focus Protection adds no
Supabase table, FastAPI route, behavioral fact, recommendation input, or cloud
preference. Android receives only the confirmed `FocusSession.id`, `startedAt`,
and `plannedMinutes` required for a local lease. A native failure never rolls
back or reinterprets a durable Focus mutation.

## Explicit Configuration And Disclosure

The device configuration contains one off-by-default master switch, separate
selected-app and notification-silencing switches, selected Android package
names, and versions for the app-catalog, Accessibility, and notification-policy
disclosures. Before each sensitive system handoff, Flutter explains the narrow
use and offers `Agree ...` or `Not now`. Declining affects no Focus or other
product capability.

The native configuration and lease use the private SharedPreferences file
`mylifegraph_focus_protection_v1`; nothing is uploaded. They remain available
without a Flutter engine. Configuration is locked while an unexpired active
protection lease exists.

### Combinable app-blocking rules

The editor saves additive `appRules`, keyed by selected Android package.
Each rule combines `focus`, `weekly`, `always`, and optional `untilEpochMs`
with OR, not exclusive modes. Weekly days/times use the existing semantics
below. Temporary 15-minute, 1-hour and 2-hour shortcuts expire exclusively at
the saved instant; they create no Focus session. A selected app's tune button
edits only that app; `Rules for selected apps` explicitly applies one reviewed
rule to all selected apps. Cancelling writes nothing. Clear timer removes only
the temporary rule, not overlapping weekly/Focus/always rules.

Rules remain private device configuration. Essential packages, permission and
master switches still gate every decision. An overlay checks the foreground
app's own rule expiry even when another app remains blocked. The existing held
emergency release disables combined app blocking until explicitly re-enabled;
it does not alter the Focus lease or its independent DND behavior.

### Legacy configuration compatibility

Retained local configuration fields are `blockingMode` (`focus`, `weekly`,
`always`), `weekdays` (Monday=1 through Sunday=7), and `startMinute`/`endMinute`
(0..1439). Apps without an explicit `appRules` entry inherit these fields;
old configuration defaults to Focus. A weekly editor confirms the
days and times together; cancelling writes nothing. Empty days, equal times,
out-of-range values and unknown modes are rejected. Earlier end times mean the
following day, attributed to the selected start weekday. End is exclusive.

Weekly rules use current device wall time/timezone, including clock changes;
repeated DST wall-clock minutes follow the same selection. The Accessibility
service evaluates each package event and once per wall-clock minute while alive,
so it can block an already-open remembered app without Flutter running. There
is no page-content query, wake lock, new alarm permission or new service.
Android suspension/process death may delay checks until the service resumes or
a package event arrives; exact unattended start-time delivery is not promised.

Always/weekly rules persist on this device until disabled, not as account/cloud
records. Master-off and app-blocking-off stop them. The existing five-second
emergency confirmation disables app blocking in these two modes until explicit
re-enable; it does not mutate the Focus lease or DND. Essential-app exclusions
and the unchanged Focus emergency suppression remain authoritative. DND remains
Focus-only in every app-blocking mode. Finishing Focus never clears a weekly or
always preference and never creates a synthetic Focus session.

The consent-gated app list can collapse from its top or bottom without losing
selection. Deselect all clears the local selection. Block social media adds
installed selectable apps from an explicit package-ID preset (including X,
Instagram, Facebook, Threads, TikTok, Snapchat, Reddit, Pinterest, LinkedIn and
YouTube), preserving manual choices. No fuzzy labels, catalog upload, extra
visibility permission, or active-lease configuration bypass is introduced.

## Synced Focus Reconciliation

After the manual or scheduled backend `startSession` returns a confirmed row,
Flutter calls `activateLease`
before the slower projection refresh. An ambiguous committed start is first
reconciled against the exact active Focus id. Every Focus-page load and Android
app resume refetches the canonical active row and reconciles it idempotently.
An authoritative empty result clears a matching local lease; overlapping load
responses are generation-guarded so an older response cannot reactivate a
superseded lease.

The lease interval is exactly:

```text
[FocusSession.startedAt, FocusSession.startedAt + plannedMinutes)
```

For a makeup session, `startedAt` is the actual server-confirmed start rather
than the planned source time. Scheduled recovery remains outside this lease,
exactly like manual recovery.

Only a confirmed `finishSession` or `abandonSession` deactivates the matching
lease. A different session id cannot clear it. A native cleanup failure is
visible but does not undo terminal Supabase state. Reaching the lease end stops
device protection but never changes the stored Focus session.

A Handler while the process lives, persisted end time,
`AlarmManager.setAndAllowWhileIdle`, event-time expiry checks, and an explicit
boot receiver provide layered best-effort cleanup without Exact Alarm access or
a foreground service. Terminal, expiry, and emergency paths first persist an
inactive lease state, then persist a one-shot Zen-cleanup marker, publish
`FALSE`, and only then clear the ordinary lease. A process death at any point
therefore leaves either fail-open lease state or a retryable cleanup marker.

## Selected-App Blocking

App blocking is available from API 24. `FocusBlockAccessibilityService`
uses `TYPE_WINDOW_STATE_CHANGED` and `AccessibilityEvent.packageName` for
app protection. Optional V2 website observation is separately consented above.
Its XML fixes:

```text
canRetrieveWindowContent=true
canPerformGestures=false
isAccessibilityTool=false
```

Without website consent the service never queries foreground nodes. With
consent it reads only exact supported address-bar IDs, never page content,
notifications, messages or clicks. This follows Android's minimal
[accessibility-service configuration](https://developer.android.com/guide/topics/ui/accessibility/service).

The catalog is queried through `ACTION_MAIN` plus `CATEGORY_LAUNCHER`. Manifest
visibility declares only that intent signature; there is no
`QUERY_ALL_PACKAGES`. See Android's
[package visibility guide](https://developer.android.com/training/package-visibility/declaring).

MyLifeGraph, installed launchers, Android Settings, System UI, permission
controllers, package installers, the default dialer, and resolved alarm/clock
handlers are always allowed and not selectable where Android can resolve them.

A selected foreground package during its configured active blocking mode gets an API-owned
`TYPE_ACCESSIBILITY_OVERLAY` with Focus remaining time or a weekly/always status, Return to MyLifeGraph,
and, by default, a five-second emergency hold followed by confirmation.
Lifting the original hold never confirms release. Accessibility `ACTION_CLICK`
starts the same five-second gate and requires a second action after it arms;
`ACTION_LONG_CLICK` has no shortcut. The screen scrolls, scales text, and
exposes accessibility descriptions.

After the real app or Phone lock overlay draws, the service tries to pause
the denied app and move it behind Home once per foreground visit. It rechecks
the rule, overlay, interactive/unlocked display, foreground package and the
single application window ID. A launcher, an expired rule, a pending Return,
an ambiguous window or a package known only from usage history cannot trigger
this navigation. A package-scoped pause targets already registered receivers
only. Media handling is optional in the target app. There is no global media
key, volume change, audio focus request, notification reader or force-stop.
Home behind the overlay preserves the current return deadline. The Return
button still opens MyLifeGraph directly. Preview never initiates this action.

Window events from MyLifeGraph itself (including its notifications) and events
without a package do not replace the remembered foreground package. The service
still rechecks the lease on those events. MainActivity reports actual app resume
directly to dismiss the overlay, while other app/System UI events retain the
normal allow/block rules. This prevents overlay-generated events from repeatedly
removing and recreating the block screen without inspecting window content.

## Notification Silencing

Notification silencing requires API 29 and Notification Policy access. The app
owns one persistent `AutomaticZenRule` named `MyLifeGraph Focus`, backed by its
protected condition-provider component. Lease activation sends
`Condition.STATE_TRUE`; matching terminal transitions, expiry, and emergency
release send `Condition.STATE_FALSE`. The app never calls the global
`setInterruptionFilter`, changes another rule, or restores a captured global DND
state. Android's
[`NotificationManager`](https://developer.android.com/reference/android/app/NotificationManager)
remains authoritative, including user overrides.

Android 10 through 14 publish through the protected
`ConditionProviderService`; Android 15 and newer use the direct per-rule state
API. A persisted one-shot activation marker permits recovery only for an
unpublished fresh trigger. An ordinary replay or boot never republishes
`TRUE`, so it cannot undo a user snooze for the same session.

The rule allows alarms, starred callers, repeated callers, and media. It
disallows messages, conversations, events, and reminders, and hides full-screen
intent/peek, lights, badges, status icons, Ambient Display, and the notification
list. Before publishing `TRUE`, Android must return the stored rule enabled with
the exact owner, condition id, priority filter, and policy. Existing rules are
never silently updated or recreated. If the user deletes, disables, or edits
the rule, MyLifeGraph publishes `FALSE` where possible and reports
`zen_rule_missing_or_overridden`; an explicit notification-silencing off/on
cycle may reset only a deleted rule reference for a future fresh session. Below
Android 10, app blocking remains available and `dnd_unsupported` is shown.

## Public Interface And Status

Dart uses injectable `FocusProtectionGateway`; Android implements it over
`com.mylifegraph.app/focus_protection`, while other platforms use an unsupported
zero-effect implementation. Methods are `readStatus`, `listLaunchableApps`,
`saveConfiguration`, `openAccessibilitySettings`,
`openNotificationPolicySettings`, `activateLease`, `deactivateLease`, and
`emergencyRelease`.

Local status also returns `blockingTimerChannel` (allowed, off, needs an exception,
restricted or unknown). The optional `openBlockingTimerSettings` method opens
the existing channel settings, falling back to this app’s Android details.

Typed values are `InstalledLaunchableApp`,
`FocusProtectionConfiguration`, `FocusProtectionLease`, and
`FocusProtectionStatus`. Active mechanisms are `app_blocking` and
`silence_notifications`. Supported warnings are:

- `accessibility_disabled`
- `notification_policy_missing`
- `dnd_unsupported`
- `no_apps_selected`
- `zen_rule_missing_or_overridden`
- `native_failure`

The active Focus surface lists actual mechanisms and partial-protection
warnings; it never labels an unavailable mechanism active. Android exposes an
authoritative per-rule active-state read only from API 35. On API 29 through 34,
MyLifeGraph therefore does not attribute the global interruption filter to its
own rule: notification silencing remains unconfirmed in `activeMechanisms` and
uses `zen_rule_missing_or_overridden` with copy that also explains the
unconfirmed state. A failed initial channel read represents unknown
configuration and is never rendered as a known switched-off setting.

## Emergency Release

Customize > Delay separates Return from Emergency release. The latter reuses
the Discipline method choices with independent settings in the optional
local customization field `emergency`. Old configurations default to a
five-second hold. Other supported waits, charging, Wi-Fi and enrolled NFC
conditions still need explicit confirmation. Both the Focus page and the
overlay go through native checks for the current plan revision, active target,
Discipline and Phone lock. A stale attempt cannot authorize a different
session. NFC evidence is short-lived. Editing the Return delay never changes
the emergency challenge. Emergency calling stays separate.

Emergency release changes only native state. The synced Focus session remains
active. Native state retains that released session id and
`emergency_released`; reconciliation cannot reactivate the same id. A new Focus
id may be protected normally. Matching Finish/Abandon clears the marker.

## Honest Limits And Store Gate

Legacy V1 is not URL, DNS, pornography, VPN, or desktop protection. A browser can only
be selected as a whole app. It does not suspend/uninstall packages or read,
delete, or intercept messages or notifications. Background audio, PiP,
split-screen, and deliberate multi-window workarounds are not reliably stopped.
Settings and uninstallation remain reachable.

Without Exact Alarm access, a hard-killed process can delay DND deactivation
until an allowed alarm/boot/app path runs. Package blocking always checks the
persisted end and fails open. The Zen cleanup marker survives that process death
and is retried without touching any other app's rule or captured global DND
state.

Accessibility use needs Play-listing disclosure, final privacy/Data Safety
text, and a review video showing agreement, refusal, app choice, and blocking.
The service is not declared an Accessibility Tool. Play approval is external
and cannot be guaranteed by code.

## Repository Build Gate

The repository tracks the Gradle 8.14 Unix and Windows launchers plus its
wrapper JAR so a fresh checkout can execute `testDebugUnitTest` and `lintDebug`.
The wrapper properties pin the official distribution SHA-256, and the Android
release source gate verifies that value together with Gradle's published
wrapper-JAR SHA-256. It requires one exact active value for every wrapper
property and rejects comments-as-pins, duplicate keys, and extra properties.
Git preserves the Unix launcher as LF, the Windows launcher as CRLF, and the
JAR as binary. Local SDK paths and signing material remain ignored. A successful
JVM, lint, or APK build is source/build evidence only and does not replace the
physical acceptance matrix below.

## Physical Acceptance

Use Android 11+ Wireless Debugging directly from WSL:

```bash
.tools/android-sdk/platform-tools/adb pair <IP>:<pair-port>
.tools/android-sdk/platform-tools/adb connect <IP>:<debug-port>
.tools/android-sdk/platform-tools/adb reverse tcp:54321 tcp:54321
.tools/android-sdk/platform-tools/adb reverse tcp:8000 tcp:8000
cd apps/mobile
FLUTTER_BIN="${FLUTTER_BIN:-flutter}"
"$FLUTTER_BIN" run -d <device-id>
```

Acceptance covers master-off zero effects, selected/unselected/essential apps,
Flutter-process death, notification visibility without message access,
alarm/starred/repeated calls, Finish/Abandon/expiry/emergency isolation, access
revocation, boot, rule override, rotation, gestures, and large text.
Include a Reel at daily-limit expiry, a scheduled block while playing,
a denied video tab beside an allowed tab, and an unrelated audio player.
Check the visible countdown, direct Return, rapid app switches, a call and
re-entry. Record background playback and PiP separately for each tested app.

## Foreground daily-budget display and tab gestures

Plans with a shared daily budget show minutes and seconds remaining in their summary.
While a selected app (or a consented, currently observed browser host) is foreground,
the existing silent local timer channel can display the app label, plan name and
Android countdown chronometer. The earliest matching allowance is displayed; exhausted,
paused, unavailable or unselected budgets have no countdown. Leaving the app, locking
the device, losing usage/notification permission or showing the blocking overlay hides
it. The notification shade does not change the underlying foreground app. Tapping opens
MyLifeGraph and never unlocks. Notification permission is requested once when saving a
budget or timer. Cloud push consent and existing Block Now timers remain independent.

Blocking's four tabs reuse RootTabPager's live opaque movement preview, thresholds and
motion tokens. The bottom selected tab remains the location indicator. Editing/reordering
owns its gestures. Leaving Strict by movement cancels the request through the existing
native visibility seam only when Stay on screen is enabled; a scan dialog remains
part of that Discipline screen.
