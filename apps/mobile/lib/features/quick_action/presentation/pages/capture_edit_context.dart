import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../composition/capture_draft_providers.dart';
import '../../../../composition/profile_local_date_providers.dart';
import '../../domain/capture_draft_proposal.dart';
import '../../domain/quick_check_in.dart';
import '../widgets/capture_date_picker.dart' show captureDayOffset;

typedef CaptureDraftScope = (String?, String?);
typedef CaptureDraftKey = (String?, String?, String);

/// Recheck the local day after the asynchronous read in case midnight passed.
/// Each editor retains its own handling of unavailable optional history.
Future<EveningShutdownDraft?> loadPriorSleepPlan(
  QuickCheckInStore store,
  DateTime day,
  String Function() todayKey,
) async {
  final key = dailyCaptureEntryDate(day);
  if (key == todayKey()) {
    final latest = await store.loadLatestEvening();
    if (key == todayKey() &&
        (latest == null || latest.entryDate.compareTo(key) < 0)) {
      return latest;
    }
  }
  return (await store.loadToday(captureDayOffset(day, -1)))?.evening;
}

CaptureDraftScope currentDraftScope(WidgetRef ref) => (
  ref.read(captureDraftOwnerProvider),
  ref.read(profileLocalDateSourceProvider).timezoneName,
);

extension CaptureDraftContext on CaptureDraftScope {
  CaptureDraftKey keyFor(String day) => ($1, $2, day);

  // Manual drafts can change days. A reviewed voice draft is bound to today.
  bool matches(
    WidgetRef ref,
    CaptureDraftProposal? proposal,
    String day,
    String branch,
  ) {
    if (proposal == null) return this == currentDraftScope(ref);
    final dates = ref.read(profileLocalDateSourceProvider);
    return proposal.matches(
          ownerId: ref.read(captureDraftOwnerProvider),
          entryDate: dates.todayKey(),
          timezone: dates.timezoneName,
          branch: branch,
        ) &&
        proposal.entryDate == day;
  }
}

const voiceDraftMismatch =
    'This voice draft belongs to a different account, day or timezone. Start a new check-in.';
const captureLoadFailure =
    'This day’s saved check-in could not be loaded. Retry before saving. Your draft is still here.';

String captureSaveFailure(Object error) => switch (error) {
  QuickCheckInConflictException() => error.message,
  QuickCheckInUnavailableException() =>
    'Synced check-in saving is unavailable. Your answers are still here; try again when your account connection is available.',
  _ => 'Could not save. Your answers are still here. Try again.',
};
