# Flutter performance and regression audit, 12 December 2026

Started at 15:36:44 CET on local revision `25c4f078` with two earlier local optimization passes. Scope is a 45-minute local performance and reliability check. The [experience catalog](../testing/experience-catalog.md) supplies the twenty historical categories.

## Plan

1. Measure repeated typing and editing in Coach and both daily check-ins. Exercise draft, error, provider, late result and lifecycle guards (EXP-002–006, 013, 020).
2. Inspect root transitions, repeated Insights work and large inputs. Check nested gestures, navigation order, dates, partial data and state retention (EXP-001, 004, 007–011, 019–020).
3. Recheck neighboring pages and App blocking with the broader Flutter tests and relevant Android logic checks (EXP-001–020). Separate simulated platform coverage from physical evidence.

## Editing and navigation

The original local build failed the new widget identity tests in both check-ins
and Coach, rebuilt a root page for each of twelve transfers between non-editors,
and mounted the hidden Advanced trend tab before its first visit. The tests now
exercise the character counts and unsaved guards, transcript identity, real
focus transfers and retention after visiting Advanced. No data stores changed.

## Reproduced findings

Six independent performance mechanisms were reproduced on the starting tree.
All six were addressed locally. The first implementation of the long jump
also exposed a stale route selection in an interruption test. That candidate
regression was corrected before handoff and is counted separately.

1. Typing in Coach rebuilt and sorted the transcript. The page now observes
   transcript and availability changes. Draft edits update the composer count,
   error boundaries and send eligibility separately. The test checks a
   2,001-character message, emoji counting, recovery and the actual final send.
2. Both daily check-ins rebuilt the entire capture flow while typing. The
   counters listen to their own controllers. Edits still update the draft and
   the discard guard. Evening cursor movement also stays local.
3. On Today, opening All tasks recreated the overview and unrelated cards.
   A page-owned visibility notifier now rebuilds only the task section.
4. Insights constructed Advanced before first use, including comparison
   data. Both full and sparse views defer unseen panes and retain visited
   ones. Only Compare materializes chart pairs. The first Overview mount
   went from 1,728 to 686 elements in the checked fixture.
5. The Insights matrix repeatedly fetched the same daily signals and built
   temporary point objects for every pair. Typed columns are now local to
   one calculation. Dates, unavailable signals, shared samples and overlapping
   pair exclusions retain the existing definitions. Each of the 14 signals is
   read once per day. The previous regression fixture showed 178 lookups on
   ordinary rows. Public chart pair generation remains unchanged.
6. Root navigation rebuilt pages on unrelated focus events and loaded skipped
   pages for long jumps. Twelve non-editor transfers now cause zero extra
   builds. The pager reuses the departing page alongside the target for one
   slide. A four-tab jump mounts the two endpoints. The tests cover keys,
   swipe direction, settings cover, text editing, reduced motion and reversal.
   During development, interrupting a jump from index 0 to 3 with index 1
   selected 2 instead. Suppressing synthetic ends during controller jumps
   fixed that candidate regression.

## Local measurements

All times below are host wall time in milliseconds for Flutter widget tests
with controlled providers. They include debug framework and test harness
costs. The old and new page implementations ran in the same process per
fixture in ABBA and BAAB order. Each cell reports the median of four run
statistics. Per run there were 32 measured edits after six warm-ups, or 24
All tasks toggles after four warm-ups. Typing advances one simulated 16 ms
frame per edit. Today runs to settlement. Coach used 390 × 844 Liquid Glass.
The check-ins and Today used their repository test fixtures.

| Action | Old median | New median | Time saved | Old p90 | New p90 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Coach, empty history | 23.24 | 11.36 | 51.1% | 28.06 | 15.02 |
| Coach, 5 turns | 30.57 | 7.52 | 75.4% | 37.27 | 9.67 |
| Coach, 20 turns | 39.38 | 5.44 | 86.2% | 51.33 | 7.93 |
| Today, All tasks | 74.34 | 49.21 | 33.8% | 107.35 | 67.41 |
| Morning note | 29.16 | 9.85 | 66.2% | 44.14 | 12.86 |
| Evening reflection | 33.60 | 8.39 | 75.0% | 41.60 | 9.62 |
| Evening blocker | 31.55 | 9.08 | 71.2% | 41.45 | 10.53 |

On separate runs with 15 first mounts after three warm-ups, Overview went
from 597 to 426 ms (29% less). This includes mounting MaterialApp and resolving
the test providers. For 90 complete days the matrix calculation alone went
from 659 to 84 µs (87% less), or 515 to 73 µs with gaps. These are medians
of 41 batches of eight runs. A differential test with seed 20261212 covered
256 shuffled and sparse datasets, constant signals, nonfinite values, and
large offsets. All 19,141 pair results, message fields, dates, metric order
and 1,139 ranked entries matched the original calculation.

A Liquid Glass guest navigation probe alternated the old and new pagers with
the same current pages. Each of 12 runs per version made three direct
Today/Planner changes. Before explicitly visiting Insights, each original
run requested it once and every revised run requested it zero times.
Opening it explicitly still read it once. Each slide took 20 simulated
frames. Host medians were 111 and 102 ms across the 36 transitions per
version. The p90 rose from 174 to 226 ms in this run and the shorter pilot
also varied. This supports a reduction in unnecessary reads only. A
consistent latency improvement for direct slides remains unverified.

An additional 16 runs with 16 transitions each confirmed the expected
destination on all 256 switches. Median host time was 92.4 ms before and
91.3 ms after, with p90 of 175.6 and 171.6 ms. All eight old runs loaded
Insights while passing it. All eight revised runs deferred that request
until an explicit visit.

## Scope and compatibility

The broad and targeted runs are listed separately in the verification record.
The selection includes blocking permissions and labels, drafts and async
retries, target ordering, swipes and keyboard ownership, timers and locks,
NFC policy, browser return paths, notification lifecycle, time accounting,
recovery, date boundaries and large text. The catalog categories overlap.
They do not represent twenty new bugs. No confirmed functional failure from
the new code remains open in this selection. The visual differences and
uncertain long-jump latency remain separate limitations.

The Coach and daily capture contracts were reviewed. Neither the persisted
draft model nor save, retry, provider, or acknowledgement semantics changed.
Their existing owner documents still describe the resulting behavior. The
mobile README and visual owner now describe the shorter route taken for a
distant tab selection. The delivery state is local and uncommitted.

## Limits

Local testing does not verify physical Android frame rates, OEM notification
delivery, NFC hardware, real Coach latency or network speed. The six existing
component golden mismatches were run in isolation. All 24 diagnostic images
matched the previous files by SHA-256. No goldens were regenerated. Local
benchmark sources and logs are retained outside the tracked product files.
See the [verification record](../verification.md#current-verified-baseline)
for the scope of the final gates. No build was distributed or deployed.
