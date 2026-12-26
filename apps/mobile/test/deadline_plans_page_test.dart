import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_life_graph/core/widgets/app_editor.dart';
import 'package:my_life_graph/core/capabilities/app_surface_capabilities.dart';
import 'package:my_life_graph/core/errors/app_exception.dart';
import 'package:my_life_graph/core/network/api_failure.dart';
import 'package:my_life_graph/core/navigation/app_routes.dart';
import 'package:my_life_graph/core/widgets/app_surface.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'package:my_life_graph/features/auth/application/profile_local_date_source.dart';
import 'package:my_life_graph/features/auth/domain/app_session.dart';
import 'package:my_life_graph/composition/profile_local_date_providers.dart';
import 'package:my_life_graph/features/deadline_plans/application/multi_exam_plan_controller.dart';
import 'package:my_life_graph/features/deadline_plans/application/preparation_mutation_gate.dart';
import 'package:my_life_graph/features/deadline_plans/data/deadline_calendar_prefill_data_source.dart';
import 'package:my_life_graph/features/deadline_plans/domain/assignment_series.dart';
import 'package:my_life_graph/features/deadline_plans/domain/assignment_series_repository.dart';
import 'package:my_life_graph/features/deadline_plans/domain/deadline_calendar_prefill.dart';
import 'package:my_life_graph/features/deadline_plans/domain/deadline_plan.dart';
import 'package:my_life_graph/features/deadline_plans/domain/deadline_plan_repository.dart';
import 'package:my_life_graph/features/deadline_plans/domain/exam_plan_health.dart';
import 'package:my_life_graph/features/deadline_plans/domain/exam_plan_health_repository.dart';
import 'package:my_life_graph/features/deadline_plans/domain/multi_exam_plan.dart';
import 'package:my_life_graph/features/deadline_plans/domain/multi_exam_plan_repository.dart';
import 'package:my_life_graph/features/deadline_plans/presentation/pages/deadline_plans_page.dart';
import 'package:my_life_graph/composition/deadline_plan_providers.dart';
import 'package:my_life_graph/features/snapshots/application/snapshot_refresh_service.dart';
import 'package:my_life_graph/features/snapshots/presentation/providers/snapshot_providers.dart';

import 'package:my_life_graph/core/theme/app_theme.dart';
import 'package:my_life_graph/core/theme/app_icons.dart';
import 'support/ui_catalog_capture.dart';
import 'support/deadline_plan_fixtures.dart';
import 'support/assignment_series_fixtures.dart';
import 'support/multi_exam_plan_fixtures.dart';

const _berlinProfile = AppProfile(
  id: '10000000-0000-4000-8000-000000000001',
  email: 'student@example.test',
  name: 'Student',
  timezone: 'Europe/Berlin',
  role: AppRole.user,
  onboardingDone: true,
  authProvider: 'email',
);

void main() {
  final now = DateTime(2026, 7, 18, 10);
  for (final sample in [
    (const Size(393, 851), 1.0, 373.0, AppTheme.liquidGlass),
    (const Size(320, 740), 2.0, 300.0, AppTheme.liquidGlass),
    (const Size(851, 393), 1.0, 180.0, AppTheme.dark),
    (const Size(390, 844), 1.0, 320.0, AppTheme.light),
    (const Size(390, 844), 1.0, 320.0, AppTheme.space),
    (const Size(320, 740), 2.0, 300.0, AppTheme.dark),
    (const Size(320, 740), 2.0, 300.0, AppTheme.light),
    (const Size(320, 740), 2.0, 300.0, AppTheme.space),
  ]) {
  testWidgets('Exam keyboard pins actions ${sample.$1} ${sample.$2} ${sample.$4.brightness}',
      (tester) async {
    final size = sample.$1;
    final keyboardHeight = sample.$3;
    addTearDown(tester.view.resetViewInsets);
    if (captureUiCatalog) await loadCatalogFonts();
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      size: size,
      theme: sample.$4,
      textScaler: TextScaler.linear(sample.$2),
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam,
        initialDeadlineAt: DateTime(2026, 7, 25, 18),
        currentTime: now,
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('deadline-plan-title')),
      'QA-Device-20261004-Exam',
    );
    tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
    await tester.pumpAndSettle();
    final preview = find.widgetWithText(FilledButton, 'Continue');
    final cancel = find.widgetWithText(TextButton, 'Cancel');
    final keyboardTop = size.height - keyboardHeight;
    expect(tester.getRect(preview).bottom, lessThanOrEqualTo(keyboardTop));
    expect(tester.getRect(cancel).bottom, lessThanOrEqualTo(keyboardTop));
    expect(tester.getRect(preview).top, greaterThanOrEqualTo(0));
    expect(preview.hitTestable(), findsOneWidget);
    expect(cancel.hitTestable(), findsOneWidget);
    if (captureUiCatalog && size.width == 393) {
      await captureCatalog(tester, 'exam-keyboard-pinned-actions');
    }
    await tester.tap(preview);
    await tester.pumpAndSettle();
    final create = find.widgetWithText(FilledButton, 'Create preview');
    final back = find.widgetWithText(TextButton, 'Back');
    expect(find.byKey(const ValueKey('deadline-plan-title')), findsNothing);
    expect(create.hitTestable(), findsOneWidget);
    expect(back.hitTestable(), findsOneWidget);
    await _tap(tester, create);
    expect(find.text('Enter 30 minutes to 500 hours of total preparation.'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);
    expect(create.hitTestable(), findsOneWidget);
    expect(tester.getRect(create).bottom, lessThanOrEqualTo(keyboardTop));
    await _tap(tester, back);
    expect(preview.hitTestable(), findsOneWidget);
    expect(cancel.hitTestable(), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('deadline-plan-title'))).controller!.text,
        'QA-Device-20261004-Exam');
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('deadline-editor-footer')), findsNothing);
    expect(repository.proposalDrafts, isEmpty);
    expect(tester.takeException(), isNull);
  });
  }

  for (final sample in [('Europe/Berlin', 12, 45), ('UTC', 14, 45), ('Asia/Kathmandu', 9, 0)]) {
    testWidgets('Assignment picker saves profile-local deadline ${sample.$1}', (tester) async {
      final seriesRepository = _FakeAssignmentSeriesRepository(
        proposalResult: AssignmentSeriesResponse.fromJson(assignmentSeriesEnvelope()).series,
      );
      await _pumpPage(tester, repository: _FakeDeadlinePlanRepository(),
        assignmentSeriesRepository: seriesRepository,
        profileDateSource: SessionProfileLocalDateSource(
          session: AppSession.authenticated(_berlinProfile.copyWith(timezone: sample.$1))),
        page: DeadlinePlansPage(initialKind: DeadlinePlanKind.assignment, currentTime: now));
      await tester.enterText(find.byKey(const ValueKey('assignment-series-title')), 'Weekly coursework');
      await _tap(tester, find.byKey(const ValueKey('assignment-series-next-deadline')));
      Navigator.of(tester.element(find.byType(DatePickerDialog))).pop(DateTime(2026, 7, 25));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(TimePickerDialog))).pop(const TimeOfDay(hour: 14, minute: 45));
      await tester.pumpAndSettle();
      expect(find.textContaining('14:45'), findsOneWidget);
      expect(find.textContaining(sample.$1), findsOneWidget);
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.byKey(const ValueKey('assignment-series-estimate-1h')));
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.text('Create series preview'));
      expect(seriesRepository.proposalDrafts.single.nextDeadlineAt.toUtc(),
        DateTime.utc(2026, 7, 25, sample.$2, sample.$3));
      expect(tester.takeException(), isNull);
    });
  }

  for (final day in [DateTime(2026, 10, 25), DateTime(2027, 3, 28)]) {
    testWidgets('Assignment rejects ambiguous/nonexistent Berlin clock $day', (tester) async {
      await _pumpPage(tester, repository: _FakeDeadlinePlanRepository(),
        page: DeadlinePlansPage(initialKind: DeadlinePlanKind.assignment, currentTime: now));
      await _tap(tester, find.byKey(const ValueKey('assignment-series-next-deadline')));
      Navigator.of(tester.element(find.byType(DatePickerDialog))).pop(day);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(TimePickerDialog))).pop(const TimeOfDay(hour: 2, minute: 30));
      await tester.pumpAndSettle();
      expect(find.text('That time is ambiguous or unavailable in your timezone. Choose another time.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final size in [const Size(320, 900), const Size(1280, 1000)]) {
    testWidgets('compact Exam keeps basics and study settings usable at ${size.width} and large text', (tester) async {
      final repository = _FakeDeadlinePlanRepository();
      await _pumpPage(tester, repository: repository, size: size,
        textScaler: const TextScaler.linear(2),
        page: DeadlinePlansPage(
          initialKind: DeadlinePlanKind.exam, initialTitle: 'Algorithms exam',
          initialDeadlineAt: DateTime(2026, 7, 30, 10),
          currentTime: DateTime(2026, 7, 18, 9),
        ),
      );
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.byKey(const ValueKey('deadline-estimate-20h')));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
      await _tap(tester, find.text('Study rhythm'));
      await _tap(tester, find.byKey(const ValueKey('preparation-session-custom')));
      await tester.enterText(find.byKey(const ValueKey('preparation-session-minutes')), '60');
      await tester.pumpAndSettle();
      for (final group in ['Study rhythm', 'Limits', 'Availability']) {
        final tile = find.byKey(ValueKey('exam-settings-$group'));
        final title = find.descendant(of: tile, matching: find.text(group));
        await _tap(tester, title);
        await _tap(tester, title);
      }
      await _tap(tester, find.text('Study rhythm'));
      expect(tester.state<FormFieldState<String>>(
        find.byKey(const ValueKey('preparation-session-minutes')),
      ).value, '60');
      await _tap(tester, find.text('Study rhythm'));
      await _tap(tester, find.byKey(const ValueKey('deadline-planning-details')));
      expect(find.textContaining('Daily budget is shared'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(repository.proposalDrafts, isEmpty);
    });
  }

  testWidgets('Exam time control retains date and uses the existing time picker', (tester) async {
    await _pumpPage(tester, repository: _FakeDeadlinePlanRepository(),
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam, initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 30, 10),
        currentTime: DateTime(2026, 7, 18, 9),
      ),
    );
    await _tap(tester, find.widgetWithIcon(OutlinedButton, AppIcons.schedule));
    expect(find.byType(TimePickerDialog), findsOneWidget);
    expect(find.byType(DatePickerDialog), findsNothing);
    await _tap(tester, find.text('Cancel').last);
    expect(find.textContaining('Jul 30, 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Exam settings scrolling keeps heading and Close pinned on short phone', (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(tester, repository: repository, size: const Size(390, 550),
      page: DeadlinePlansPage(initialKind: DeadlinePlanKind.exam,
        initialTitle: 'Algorithms exam', initialDeadlineAt: DateTime(2026, 7, 30, 10), currentTime: now));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Limits'));
    final limits = find.byKey(const ValueKey('exam-settings-Limits'));
    final cap = find.byKey(const ValueKey('deadline-daily-cap'));
    final limitsHeader = find.descendant(of: limits, matching: find.byType(ListTile)).first;
    // Keep room for the label that floats above the field's outline.
    expect(tester.getTopLeft(cap).dy - tester.getBottomLeft(limitsHeader).dy,
        greaterThanOrEqualTo(8));
    final heading = find.byKey(const ValueKey('deadline-editor-heading'));
    final close = find.byKey(const ValueKey('deadline-editor-close'));
    final headingTop = tester.getTopLeft(heading);
    final body = find.ancestor(
      of: find.byKey(const ValueKey('exam-settings-Limits')),
      matching: find.byType(SingleChildScrollView)).first;
    await tester.drag(body, const Offset(0, -450));
    await tester.pumpAndSettle();
    final scrollable = find.descendant(of: body, matching: find.byType(Scrollable)).first;
    expect(tester.state<ScrollableState>(scrollable).position.pixels, greaterThan(0));
    expect(tester.getTopLeft(heading), headingTop);
    expect(heading.hitTestable(), findsOneWidget);
    expect(close.hitTestable(), findsOneWidget);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('deadline-editor-footer')), findsNothing);
    expect(repository.proposalDrafts, isEmpty);
    expect(repository.confirmCalls, 0);
    expect(tester.takeException(), isNull);
  });

  if (captureUiCatalog) {
    testWidgets('catalog exam screenshots', (tester) async {
      await loadCatalogFonts();
      for (final wide in [false, true]) {
        await _pumpPage(
          tester,
          repository: _FakeDeadlinePlanRepository(proposalResults: [_twoHourExamPreview()]),
          size: wide ? const Size(1280, 1000) : const Size(390, 1000),
          page: DeadlinePlansPage(
            initialKind: DeadlinePlanKind.exam,
            initialTitle: 'Algorithms exam',
            initialDeadlineAt: DateTime(2026, 7, 30, 10),
            currentTime: DateTime(2026, 7, 18, 9),
          ),
        );
        await _tap(tester, find.text('Continue'));
        await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
        await captureCatalog(tester, 'exam-basics-${wide ? 'desktop' : 'mobile'}');
        await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
        await captureCatalog(tester, 'exam-settings-${wide ? 'desktop' : 'mobile'}');
        await _tap(tester, find.text('Study rhythm'));
        await _tap(tester, find.byKey(const ValueKey('preparation-session-custom')));
        await tester.enterText(find.byKey(const ValueKey('preparation-session-minutes')), '40');
        FocusManager.instance.primaryFocus?.unfocus();
        await _tap(tester, find.text('Limits'));
        await tester.ensureVisible(find.byKey(const ValueKey('deadline-daily-cap')));
        await tester.pumpAndSettle();
        await captureCatalog(tester, 'exam-settings-custom-${wide ? 'desktop' : 'mobile'}');
        await _tap(tester, find.text('Create preview'));
        expect(find.byKey(const ValueKey('deadline-review-sheet')), findsOneWidget);
        await tester.pumpAndSettle();
        await captureCatalog(tester, 'exam-preview-${wide ? 'desktop' : 'mobile'}');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
  for (final closeWithBack in [false, true]) {
    testWidgets('Exam review ${closeWithBack ? 'Back' : 'Close'} keeps staged preview and reopens without writes', (tester) async {
      final repository = _FakeDeadlinePlanRepository(proposalResults: [_twoHourExamPreview()]);
      await _pumpPage(tester, repository: repository,
        page: DeadlinePlansPage(initialKind: DeadlinePlanKind.exam,
          initialTitle: 'Algorithms exam', initialDeadlineAt: DateTime(2026, 7, 30, 10), currentTime: now));
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
      await _tap(tester, find.text('Create preview'));
      expect(find.byKey(const ValueKey('deadline-review-sheet')), findsOneWidget);
      expect(find.text('Review study plan'), findsOneWidget);
      expect(find.byKey(const ValueKey('deadline-plan-$deadlinePlanId')), findsOneWidget);
      expect(find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')).hitTestable(), findsNothing);
      expect(repository.proposalDrafts, hasLength(1));
      if (closeWithBack) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      } else {
        await _tap(tester, find.byKey(const ValueKey('deadline-review-close')));
      }
      expect(find.byKey(const ValueKey('deadline-review-sheet')), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
      expect(find.byKey(const ValueKey('deadline-review-sheet')), findsOneWidget);
      expect(_inExamReview(find.text('Algorithms exam')), findsOneWidget);
      expect(repository.proposalDrafts, hasLength(1));
      expect(repository.confirmCalls, 0);
      expect(repository.cancelCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Exam review Edit opens exact saved preview without a write', (tester) async {
    final repository = _FakeDeadlinePlanRepository(feeds: [DeadlinePlanFeed(plans: [_twoHourExamPreview()])]);
    await _pumpPage(tester, repository: repository, page: DeadlinePlansPage(initialPlanId: deadlinePlanId, currentTime: now));
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    await _tap(tester, _inExamReview(find.text('Edit plan')));
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsNothing);
    expect(find.byKey(const ValueKey('deadline-editor-footer')), findsOneWidget);
    expect(tester.widget<TextField>(find.byKey(const ValueKey('deadline-plan-title'))).controller!.text, 'Algorithms exam');
    await _tap(tester, find.text('Continue'));
    expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('deadline-estimate-2h'))).selected, isTrue);
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Study rhythm'));
    expect(tester.widget<TextFormField>(find.byKey(const ValueKey('preparation-session-minutes'))).initialValue, '40');
    await _tap(tester, find.text('Limits'));
    expect(tester.widget<TextField>(find.byKey(const ValueKey('deadline-daily-cap'))).controller!.text, '120');
    await _tap(tester, find.byKey(const ValueKey('deadline-editor-close')));
    expect(repository.proposalDrafts, isEmpty);
    expect(repository.confirmCalls, 0);
    expect(repository.cancelCalls, 0);
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsOneWidget);
  });

  testWidgets('Exam review Discard requires explicit second confirmation', (tester) async {
    final repository = _FakeDeadlinePlanRepository(feeds: [DeadlinePlanFeed(plans: [_twoHourExamPreview()])]);
    await _pumpPage(tester, repository: repository, page: DeadlinePlansPage(initialPlanId: deadlinePlanId, currentTime: now));
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    await _tap(tester, _inExamReview(find.text('Discard preview')));
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsNothing);
    expect(find.text('Discard preparation preview?'), findsOneWidget);
    expect(repository.cancelCalls, 0);
    await _tap(tester, find.descendant(of: find.byType(AppConfirmationDialog), matching: find.text('Keep plan')));
    expect(repository.cancelCalls, 0);
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    await _tap(tester, _inExamReview(find.text('Discard preview')));
    await _tap(tester, find.descendant(of: find.byType(AppConfirmationDialog), matching: find.text('Discard preview')));
    expect(repository.cancelCalls, 1);
    expect(repository.cancelRevisions, [1]);
    expect(repository.confirmCalls, 0);
    expect(repository.proposalDrafts, isEmpty);
    expect(find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')), findsNothing);
  });

  testWidgets('Exam review confirmation failure returns to accessible page recovery', (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [DeadlinePlanFeed(plans: [_twoHourExamPreview()])],
      confirmError: StateError('response lost'));
    await _pumpPage(tester, repository: repository, page: DeadlinePlansPage(initialPlanId: deadlinePlanId, currentTime: now));
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    await _tap(tester, _inExamReview(find.text('Confirm reservations')));
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsNothing);
    expect(repository.confirmCalls, 0);
    await _tap(tester, find.descendant(of: find.byType(AppConfirmationDialog), matching: find.text('Keep as preview')));
    expect(repository.confirmCalls, 0);
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    await _tap(tester, _inExamReview(find.text('Confirm reservations')));
    await _tap(tester, find.descendant(of: find.byType(AppConfirmationDialog), matching: find.text('Confirm reservations')));
    expect(repository.confirmCalls, 1);
    expect(repository.confirmRevisions, [1]);
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsNothing);
    expect(find.byType(AppConfirmationDialog), findsNothing);
    await tester.ensureVisible(find.text('Retry unchanged'));
    await tester.pumpAndSettle();
    expect(find.text('Retry unchanged').hitTestable(), findsOneWidget);
    expect(repository.cancelCalls, 0);
    expect(repository.proposalDrafts, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final sample in [(320.0, 2.0), (390.0, 1.0)]) {
    testWidgets('Exam review modal actions and details fit ${sample.$1}/${sample.$2}', (tester) async {
      final repository = _FakeDeadlinePlanRepository(feeds: [DeadlinePlanFeed(plans: [_twoHourExamPreview()])]);
      await _pumpPage(tester, repository: repository, size: Size(sample.$1, 844),
        textScaler: TextScaler.linear(sample.$2),
        page: DeadlinePlansPage(initialPlanId: deadlinePlanId, currentTime: now));
      final review = find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId'));
      // The long, expanded three-block card is lazily built below the header.
      await tester.scrollUntilVisible(review, 300, scrollable: _pageScrollable());
      await tester.pumpAndSettle();
      expect(review.hitTestable(), findsOneWidget);
      await _tap(tester, review);
      expect(find.byKey(const ValueKey('deadline-review-close')).hitTestable(), findsOneWidget);
      expect(_inExamReview(find.text('To plan')), findsOneWidget);
      expect(_inExamReview(find.text('Proposed')), findsOneWidget);
      expect(_inExamReview(find.text('Unplaced')), findsOneWidget);
      for (final label in ['Confirm reservations', 'Edit plan', 'Discard preview']) {
        final action = _inExamReview(find.text(label));
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
        expect(tester.getRect(action).right, lessThanOrEqualTo(sample.$1));
      }
      await _tap(tester, _inExamReview(find.byKey(const ValueKey('deadline-preview-details-$deadlinePlanId-1'))));
      expect(_inExamReview(find.text('Proposed estimate')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('deadline-review-close')));
      expect(repository.proposalDrafts, isEmpty);
      expect(repository.confirmCalls, 0);
      expect(repository.cancelCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('active replacement review never labels active cancellation as draft discard', (tester) async {
    final repository = _FakeDeadlinePlanRepository(feeds: [DeadlinePlanFeed(plans: [_plan(pending: true)])]);
    await _pumpPage(tester, repository: repository, page: DeadlinePlansPage(initialPlanId: deadlinePlanId, currentTime: now));
    await _tap(tester, find.byKey(const ValueKey('deadline-open-review-$deadlinePlanId')));
    expect(_inExamReview(find.text('Currently reserved until you confirm')), findsOneWidget);
    expect(_inExamReview(find.text('Discard preview')), findsNothing);
    expect(_inExamReview(find.byTooltip('Remove plan from calendar')), findsOneWidget);
    expect(repository.confirmCalls, 0);
    expect(repository.cancelCalls, 0);
  });
  testWidgets('Plan again creates a separate preview without restoring reservations', (tester) async {
    final repository = _FakeDeadlinePlanRepository(useProposedIdentity: true, feeds: [DeadlinePlanFeed(plans: [_plan(status: 'cancelled')])]);
    await _pumpPage(tester, repository: repository, page: DeadlinePlansPage(currentTime: DateTime(2026, 7, 18, 9)));
    await _tap(tester, find.text('History'));
    await _tapPlanAction(tester, 'Plan again');
    expect(repository.proposalDrafts, isEmpty);
    expect(repository.confirmCalls, 0);
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-5h')));
    await _tap(tester, find.text('Create preview'));
    final draft = repository.proposalDrafts.single;
    expect(draft.planId, isNot(deadlinePlanId));
    expect(draft.baseRevision, 0);
    expect(draft.creditedPriorMinutes, 0);
    expect(draft.sourceCalendarEventId, isNull);
    expect(repository.confirmCalls, 0);
  });
  testWidgets('Series retry stays visible while the plan feed loads or fails',
      (tester) async {
    final series = AssignmentSeriesResponse.fromJson(assignmentSeriesEnvelope()).series;
    final seriesRepository = _FakeAssignmentSeriesRepository(
      series: [series],
      confirmResults: [
        StateError('response lost'),
        AssignmentSeriesResponse.fromJson(assignmentSeriesEnvelope(status: 'active')).series,
      ],
    );
    final plans = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: plans,
      assignmentSeriesRepository: seriesRepository,
      page: DeadlinePlansPage(currentTime: now),
    );
    await _tap(tester, find.text(series.title));
    await _tap(tester, find.text('Confirm whole series'));
    await _tap(tester, find.byKey(const ValueKey('assignment-series-confirm')));
    expect(find.text('Retry unchanged'), findsOneWidget);
    final reload = Completer<DeadlinePlanFeed>();
    plans.nextFeed = reload.future;
    await tester.ensureVisible(find.byTooltip('Reload preparation plans'));
    await tester.tap(find.byTooltip('Reload preparation plans'));
    await tester.pump();
    expect(find.text('Retry unchanged'), findsOneWidget);
    expect(find.byKey(ValueKey('assignment-series-${series.id}')), findsNothing);
    reload.completeError(StateError('plan feed unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Retry unchanged'), findsOneWidget);
    expect(find.byKey(ValueKey('assignment-series-${series.id}')), findsNothing);
    await _tap(tester, find.text('Retry unchanged'));
    expect(seriesRepository.confirmRequestIds, hasLength(2));
    expect(seriesRepository.confirmRequestIds.toSet(), hasLength(1));
    expect(find.text('Could not confirm the series save'), findsNothing);
  });

  for (final ambiguous in [false, true]) {
    testWidgets('new Series exposes ${ambiguous ? 'unchanged retry' : 'the open-plan limit'}',
        (tester) async {
      if (captureUiCatalog) await loadCatalogFonts();
      final seriesRepository = _FakeAssignmentSeriesRepository(
        proposalErrors: [
          AppException('Failed request', cause: ApiFailure(
            kind: ApiFailureKind.response,
            statusCode: ambiguous ? 503 : 409,
            responseData: const {'detail': 'You already have 50 open deadline plans.'},
          )),
        ],
        proposalBuilder: (draft) {
          final raw = assignmentSeriesEnvelope();
          raw['assignment_series']['series']['id'] = draft.seriesId;
          raw['assignment_series']['pending_revision']['series_id'] = draft.seriesId;
          return AssignmentSeriesResponse.fromJson(raw).series;
        },
      );
      await _pumpPage(
        tester,
        repository: _FakeDeadlinePlanRepository(),
        assignmentSeriesRepository: seriesRepository,
        page: DeadlinePlansPage(initialKind: DeadlinePlanKind.assignment, currentTime: now),
        size: const Size(320, 900),
        textScaler: const TextScaler.linear(2),
      );
      await tester.enterText(
        find.byKey(const ValueKey('assignment-series-title')), 'Weekly algorithms sheet',
      );
      await _tap(tester, find.byKey(const ValueKey('assignment-series-next-deadline')));
      expect(tester.takeException(), isNull, reason: 'Series date picker');
      expect(find.text('OK').hitTestable(), findsOneWidget);
      await _tap(tester, find.text('OK'));
      expect(tester.takeException(), isNull, reason: 'Series time picker');
      expect(find.text('OK').hitTestable(), findsOneWidget);
      await _tap(tester, find.text('OK'));
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.byKey(const ValueKey('assignment-series-estimate-1h')));
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.text('Create series preview'));
      final submitted = seriesRepository.proposalDrafts.single;
      if (ambiguous) {
        expect(find.text('Could not confirm the series save'), findsOneWidget);
        expect(find.text('Review series values'), findsNothing);
        expect(find.text('Dismiss'), findsNothing);
        final reads = seriesRepository.reads;
        await _tap(tester, find.byTooltip('Reload preparation plans'));
        expect(seriesRepository.reads, reads);
        expect(find.text('Retry unchanged'), findsOneWidget);
        for (final type in ['exam', 'assignment']) {
          final create = find.byKey(ValueKey('preparation-kind-$type'));
          await tester.scrollUntilVisible(create, 200, scrollable: _pageScrollable());
          expect(tester.widget<ListTile>(create).onTap, isNull);
        }
        tester.state<ScrollableState>(_pageScrollable()).position.jumpTo(0);
        await tester.pumpAndSettle();
        await _tap(tester, find.text('Retry unchanged'));
        expect(seriesRepository.proposalRequestIds.toSet(), hasLength(1));
        expect(seriesRepository.proposalDrafts, [submitted, submitted]);
        expect(find.text('Could not confirm the series save'), findsNothing);
        expect(find.text('Entered series values kept'), findsNothing);
      } else {
        expect(find.text('Could not update the series'), findsOneWidget);
        expect(find.text('Close or cancel one open preparation plan before creating another.'), findsOneWidget);
        expect(find.text('Retry unchanged'), findsNothing);
        await _tap(tester, find.text('Review series values'));
        expect(tester.widget<TextField>(
          find.byKey(const ValueKey('assignment-series-title')),
        ).controller!.text, submitted.title);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Exam balance requires explicit target and promises no auto move',
      (tester) async {
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [_plan()]),
        ],
      ),
      multiExamPlanRepository: _FakeMultiExamPlanRepository(),
      healthLoader: () async => _healthProjection(),
      page: DeadlinePlansPage(currentTime: now),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('multi-exam-balance-cta')),
      500,
      scrollable: _pageScrollable(),
    );
    await tester.pumpAndSettle();

    expect(find.text('Redistribute study time'), findsOneWidget);
    expect(
      find.textContaining('Nothing moves until you confirm'),
      findsOneWidget,
    );
    expect(
      find.textContaining('external calendars stay unchanged'),
      findsOneWidget,
    );
    final preview = tester.widget<FilledButton>(
      find.byKey(const ValueKey('multi-exam-preview-button')),
    );
    expect(preview.onPressed, isNull);

    await _tap(
      tester,
      find.byKey(const ValueKey('multi-exam-target-picker')),
    );
    await _tap(
      tester,
      find.textContaining('Algorithms exam · healthy capacity').last,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('multi-exam-preview-button')),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('balance deep link loads detail and child confirm fails closed',
      (tester) async {
    final childPlan = DeadlinePlanResponse.fromJson(
      deadlinePlanEnvelope(pending: true),
    ).plan;
    final balance = MultiExamPlanBatchResponse.fromJson(
      multiExamBatchEnvelope(),
    ).balance;
    final multiRepository = _FakeMultiExamPlanRepository(
      feed: MultiExamPlanFeed(
        balances: [MultiExamPlanBatchSummary.fromBatch(balance)],
      ),
      balance: balance,
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [childPlan]),
        ],
      ),
      multiExamPlanRepository: multiRepository,
      healthLoader: () async => _healthProjection(),
      page: DeadlinePlansPage(
        initialBalanceId: multiExamBalanceId,
        currentTime: now,
      ),
    );

    expect(multiRepository.detailIds, contains(multiExamBalanceId));
    expect(find.text('Part of an Exam balance preview'), findsOneWidget);
    final singleConfirm = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Confirm reservations'),
    );
    expect(singleConfirm.onPressed, isNull);
    expect(
      find.byKey(ValueKey('deadline-review-balance-${childPlan.id}')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('multi-exam-detail-$multiExamBalanceId')),
      500,
      scrollable: _pageScrollable(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Review Exam balance'), findsWidgets);
    expect(find.text('Confirm all'), findsOneWidget);
  });

  testWidgets(
      'targeted Exam balance remains visible when legacy plan feed exceeds cap',
      (tester) async {
    final balance = MultiExamPlanBatchResponse.fromJson(
      multiExamBatchEnvelope(),
    ).balance;
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feedError: const DeadlinePlanContractException(
          'Deadline plan feed exceeds its V1 bound.',
        ),
      ),
      multiExamPlanRepository: _FakeMultiExamPlanRepository(balance: balance),
      page: DeadlinePlansPage(
        initialBalanceId: balance.id,
        currentTime: now,
      ),
    );

    expect(find.text('Preparation plans unavailable'), findsOneWidget);
    expect(
      find.byKey(ValueKey('multi-exam-detail-${balance.id}')),
      findsOneWidget,
    );
    expect(find.text('Review Exam balance'), findsOneWidget);
  });

  testWidgets(
      'late list success preserves targeted error and its exact retry authority',
      (tester) async {
    final listed = MultiExamPlanBatchResponse.fromJson(
      multiExamBatchEnvelope(),
    ).balance;
    const targetedId = '92000000-0000-4000-8000-000000000009';
    final multiRepository = _RacingMultiExamPlanRepository(
      feed: MultiExamPlanFeed(
        balances: [MultiExamPlanBatchSummary.fromBatch(listed)],
      ),
    );
    final multiController = MultiExamPlanController(
      repository: multiRepository,
      mutationGate: PreparationMutationGate(),
      adoptSinglePlan: (_) {},
      projectionRefresh: () async {},
      autoLoad: false,
    );

    final listRead = multiController.load();
    await tester.pump();
    final targetedRead = multiController.loadBalance(targetedId);
    multiRepository.completeError(
      targetedId,
      StateError('targeted balance unavailable'),
    );
    await targetedRead;
    multiRepository.complete(listed.id, listed);
    await listRead;

    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [_plan()]),
        ],
      ),
      multiExamPlanController: multiController,
      settle: false,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('Requested Exam balance unavailable'), findsOneWidget);
    expect(find.text('Exam balance details unavailable'), findsNothing);
    expect(find.text('Retry preview'), findsOneWidget);
    expect(
      multiRepository.requestedDetailIds.where((id) => id == targetedId),
      hasLength(1),
    );

    await tester.tap(find.text('Retry preview'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      multiRepository.requestedDetailIds.where((id) => id == targetedId),
      hasLength(2),
    );
  });

  testWidgets('late list error does not retarget a successful selected balance',
      (tester) async {
    final listed = MultiExamPlanBatchResponse.fromJson(
      multiExamBatchEnvelope(),
    ).balance;
    final targetedJson = multiExamBatchEnvelope();
    final targetedBalance = targetedJson['balance'] as Map<String, dynamic>;
    const targetedId = '92000000-0000-4000-8000-000000000009';
    targetedBalance['id'] = targetedId;
    for (final link in targetedBalance['child_links'] as List) {
      (link as Map<String, dynamic>)['balance_id'] = targetedId;
    }
    final targeted = MultiExamPlanBatchResponse.fromJson(
      targetedJson,
    ).balance;
    final multiRepository = _RacingMultiExamPlanRepository(
      feed: MultiExamPlanFeed(
        balances: [MultiExamPlanBatchSummary.fromBatch(listed)],
      ),
    );
    final multiController = MultiExamPlanController(
      repository: multiRepository,
      mutationGate: PreparationMutationGate(),
      adoptSinglePlan: (_) {},
      projectionRefresh: () async {},
      autoLoad: false,
    );

    final listRead = multiController.load();
    await tester.pump();
    final targetedRead = multiController.loadBalance(targetedId);
    multiRepository.complete(targetedId, targeted);
    await targetedRead;
    multiRepository.completeError(
      listed.id,
      StateError('listed balance unavailable'),
    );
    await listRead;

    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [_plan()]),
        ],
      ),
      multiExamPlanController: multiController,
      settle: false,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('Exam balance details unavailable'), findsOneWidget);
    expect(find.text('Retry Exam balances'), findsOneWidget);
    expect(find.text('Requested Exam balance unavailable'), findsNothing);
    expect(find.text('Retry preview'), findsNothing);
    expect(
      find.byKey(ValueKey('multi-exam-detail-${targeted.id}')),
      findsOneWidget,
    );
  });

  for (final timezoneName in <String?>[null, 'Not/A_Timezone']) {
    testWidgets(
        'Exam balance confirm fails closed for ${timezoneName ?? 'missing'} profile timezone',
        (tester) async {
      final balance = MultiExamPlanBatchResponse.fromJson(
        multiExamBatchEnvelope(),
      ).balance;
      final profileDateSource = timezoneName == null
          ? const SessionProfileLocalDateSource(session: null)
          : SessionProfileLocalDateSource(
              session: AppSession.authenticated(
                _berlinProfile.copyWith(timezone: timezoneName),
              ),
            );
      await _pumpPage(
        tester,
        repository: _FakeDeadlinePlanRepository(
          feeds: [
            DeadlinePlanFeed(plans: [_plan()]),
          ],
        ),
        multiExamPlanRepository: _FakeMultiExamPlanRepository(
          feed: MultiExamPlanFeed(
            balances: [MultiExamPlanBatchSummary.fromBatch(balance)],
          ),
          balance: balance,
        ),
        profileDateSource: profileDateSource,
        page: DeadlinePlansPage(
          initialBalanceId: balance.id,
          currentTime: now,
        ),
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('multi-exam-confirm-all')),
        500,
        scrollable: _pageScrollable(),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Current profile timezone unavailable'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('multi-exam-confirm-all')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const ValueKey('multi-exam-discard')),
            )
            .onPressed,
        isNotNull,
      );
    });
  }

  testWidgets(
      'populated Exam balance review survives 320px and 200 percent text',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final balance = MultiExamPlanBatchResponse.fromJson(
      multiExamBatchEnvelope(),
    ).balance;
    await _pumpPage(
      tester,
      size: const Size(320, 1200),
      textScaler: const TextScaler.linear(2),
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [_plan()]),
        ],
      ),
      multiExamPlanRepository: _FakeMultiExamPlanRepository(
        feed: MultiExamPlanFeed(
          balances: [MultiExamPlanBatchSummary.fromBatch(balance)],
        ),
        balance: balance,
      ),
      healthLoader: () async => _healthProjection(),
      page: DeadlinePlansPage(
        initialBalanceId: balance.id,
        currentTime: now,
      ),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('multi-exam-confirm-all')),
      500,
      scrollable: _pageScrollable(),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final confirm = find.byKey(const ValueKey('multi-exam-confirm-all'));
    final discard = find.byKey(const ValueKey('multi-exam-discard'));
    expect(find.text('Confirm all'), findsOneWidget);
    expect(find.text('Discard'), findsOneWidget);
    expect(find.bySemanticsLabel('Confirm all'), findsOneWidget);
    expect(find.bySemanticsLabel('Discard'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(confirm).onPressed,
      isNotNull,
    );
    final primary = tester.getRect(confirm);
    final secondary = tester.getRect(discard);
    expect(primary.right, closeTo(secondary.right, 0.1));
    expect(primary.bottom, lessThan(secondary.top));
    for (final rect in [primary, secondary]) {
      expect(rect.shortestSide, greaterThanOrEqualTo(44));
    }
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets(
      'saved Exam Health is immediate in compact and full editor until values change',
      (tester) async {
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [_plan()]),
        ],
      ),
      healthLoader: () async => _healthProjection(),
      page: DeadlinePlansPage(currentTime: now),
    );

    await tester.scrollUntilVisible(
      find.byKey(
        const ValueKey(
          'saved-exam-health-compact-11111111-1111-4111-8111-111111111111',
        ),
      ),
      500,
      scrollable: _pageScrollable(),
    );
    expect(find.textContaining('latest safe'), findsWidgets);

    await _tapPlanAction(tester, 'Edit plan');
    expect(find.text('Saved Exam status'), findsOneWidget);
    expect(find.textContaining('Recommended start:'), findsWidgets);

    await _tap(tester, find.text('Change values'));
    expect(
      find.byKey(const ValueKey('saved-exam-health-editor')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deadline-plan-title')),
      'Updated exam',
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('saved-exam-health-editor')),
      findsNothing,
    );
  });

  testWidgets('Planner Assignment opens a finite series without type choice',
      (tester) async {
    final seriesRepository = _FakeAssignmentSeriesRepository(
      proposalResult: AssignmentSeriesResponse.fromJson(
        assignmentSeriesEnvelope(),
      ).series,
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      assignmentSeriesRepository: seriesRepository,
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.assignment,
        currentTime: now,
      ),
    );

    expect(find.text('Add weekly assignments'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('assignment-series-locked-kind')),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('assignment-series-title')),
      'Weekly algorithms sheet',
    );
    await _tap(
      tester,
      find.byKey(const ValueKey('assignment-series-next-deadline')),
    );
    await _tap(tester, find.text('OK'));
    await _tap(tester, find.text('OK'));
    await _tap(tester, find.text('Continue'));

    final count = tester.widget<TextField>(
      find.byKey(const ValueKey('assignment-series-count')),
    );
    expect(count.controller!.text, '12');
    final lastDue = find.byKey(const ValueKey('assignment-series-end-summary'));
    final countField = find.byKey(const ValueKey('assignment-series-count'));
    final originalDate = tester.widget<Text>(lastDue).data;
    for (final invalid in ['1', '21', '999999999999999999']) {
      await tester.enterText(countField, invalid);
      await tester.pump();
      expect(lastDue, findsNothing);
    }
    await tester.enterText(countField, '2');
    await tester.pump();
    expect(tester.widget<Text>(lastDue).data, isNot(originalDate));
    await tester.enterText(countField, '12');
    await tester.pump();
    expect(tester.widget<Text>(lastDue).data, originalDate);
    expect(
      find.text('Study time per assignment'),
      findsOneWidget,
    );
    expect(find.textContaining('prior work'), findsNothing);
    expect(find.textContaining('prior-work'), findsNothing);

    await _tap(
      tester,
      find.byKey(const ValueKey('assignment-series-estimate-1h')),
    );
    await _tap(tester, find.text('Continue'));
    expect(find.byKey(const ValueKey('assignment-series-daily-cap')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('series-limits')));
    final dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('assignment-series-daily-cap')),
    );
    expect(dailyCap.controller!.text, '360');
    await _tap(tester, find.text('Create series preview'));
    expect(seriesRepository.proposalDrafts.single.maxDailyMinutes, 360);
  });

  testWidgets('Planner Exam keeps the selected kind without type choice',
      (tester) async {
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam,
        currentTime: now,
      ),
    );

    expect(find.text('New exam'), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-locked-kind')), findsOneWidget);
    expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('1 / 3'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Back'), findsNothing);
    expect(find.byKey(const ValueKey('deadline-study-settings')), findsNothing);
    expect(find.byKey(const ValueKey('deadline-daily-cap')), findsNothing);
    expect(find.byKey(const ValueKey('deadline-estimate-2h')), findsNothing);
  });

  testWidgets('new Exam keeps the 120 minute daily default', (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam,
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 25, 17),
        currentTime: now,
      ),
    );

    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));

    await _tap(tester, find.text('Limits'));
    final dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('deadline-daily-cap')),
    );
    expect(dailyCap.controller!.text, '120');
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts.single.maxDailyMinutes, 120);
    expect(repository.proposalDrafts.single.kind, DeadlinePlanKind.exam);
  });

  testWidgets('two-step Exam validates title estimate and date before proposing',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(tester, repository: repository,
      page: DeadlinePlansPage(initialKind: DeadlinePlanKind.exam, currentTime: now));
    final next = find.widgetWithText(FilledButton, 'Continue');
    await _tap(tester, next);
    expect(find.text('Enter an exam title.'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);
    await tester.enterText(find.byKey(const ValueKey('deadline-plan-title')), 'Algorithms exam');
    await _tap(tester, next);
    expect(find.text('Choose the exam date and time.'), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-total-hours')), findsNothing);
    expect(find.text('Create preview'), findsNothing);
    expect(repository.proposalDrafts, isEmpty);
    await _tap(tester, find.widgetWithIcon(OutlinedButton, AppIcons.eventOutlined));
    Navigator.of(tester.element(find.byType(DatePickerDialog))).pop(DateTime(2026, 7, 25));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(TimePickerDialog))).pop(const TimeOfDay(hour: 14, minute: 45));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Continue'));
    final create = find.widgetWithText(FilledButton, 'Create preview');
    await _tap(tester, create);
    expect(find.text('Enter 30 minutes to 500 hours of total preparation.'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);
    for (final hours in [2, 5, 10, 20, 30]) {
      expect(tester.widget<ChoiceChip>(find.byKey(ValueKey('deadline-estimate-${hours}h'))).selected, isFalse);
    }
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
    await _tap(tester, create);
    final draft = repository.proposalDrafts.single;
    expect(draft.title, 'Algorithms exam');
    expect(draft.estimatedTotalMinutes, 120);
    expect(draft.creditedPriorMinutes, 0);
    expect(draft.deadlineAt.toUtc(), DateTime.utc(2026, 7, 25, 12, 45));
    expect(repository.confirmCalls, 0);
  });

  testWidgets('expired Exam cannot open an inverted planning range', (
    tester,
  ) async {
    final plan = _planWithDeadline('2026-07-30T08:00:00Z');
    final repository = _FakeDeadlinePlanRepository(
      feeds: [DeadlinePlanFeed(plans: [plan])],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: DateTime(2026, 8, 2, 10)),
    );
    await _tapPlanAction(tester, 'Edit plan');
    await _tap(tester, find.text('Change values'));
    await _tap(tester, find.text('Continue'));
    expect(find.byKey(const ValueKey('deadline-study-settings')), findsNothing);
    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(find.text('The finish-by time must be in the future.'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);
  });

  testWidgets('full Exam edit keeps exact saved custom settings through collapse',
      (tester) async {
    final json = deadlinePlanEnvelope();
    final values = json['active_revision'] as Map<String, dynamic>;
    values['preferred_session_minutes'] = 65;
    values['max_daily_minutes'] = 175;
    values['buffer_days'] = 2;
    final plan = DeadlinePlanResponse.fromJson(json).plan;
    final revision = plan.activeRevision!;
    final repository = _FakeDeadlinePlanRepository(feeds: [DeadlinePlanFeed(plans: [plan])]);
    await _pumpPage(tester, repository: repository, page: DeadlinePlansPage(currentTime: now));
    await _tapPlanAction(tester, 'Edit plan');
    await _tap(tester, find.text('Change values'));
    expect(find.byKey(const ValueKey('deadline-daily-cap')), findsNothing);
    await _tap(tester, find.text('Continue'));
    final settings = find.byKey(const ValueKey('deadline-study-settings'));
    await _tap(tester, settings);
    await _tap(tester, find.text('Limits'));
    expect(tester.widget<TextField>(find.byKey(const ValueKey('deadline-daily-cap'))).controller!.text, '175');
    final custom = find.byKey(const ValueKey('preparation-session-minutes'));
    await _tap(tester, find.text('Study rhythm'));
    expect(tester.widget<TextFormField>(custom).initialValue, '65');
    expect(find.textContaining('2 clear days'), findsWidgets);
    await _tap(tester, find.text('Back'));
    expect(custom, findsNothing);
    await _tap(tester, settings);
    await _tap(tester, find.text('Study rhythm'));
    expect(tester.widget<TextFormField>(custom).initialValue, '65');
    await _tap(tester, find.text('Create preview'));
    final draft = repository.proposalDrafts.single;
    expect(draft.planId, plan.id);
    expect(draft.baseRevision, plan.latestRevision);
    expect(draft.kind, revision.kind);
    expect(draft.title, revision.title);
    expect(draft.deadlineAt, revision.deadlineAt);
    expect(draft.estimatedTotalMinutes, revision.estimatedTotalMinutes);
    expect(draft.creditedPriorMinutes, revision.creditedPriorMinutes);
    expect(draft.preferredSessionMinutes, revision.preferredSessionMinutes);
    expect(draft.maxDailyMinutes, revision.maxDailyMinutes);
    expect(draft.bufferDays, revision.bufferDays);
    expect(draft.planningStartOn, revision.planningStartOn);
    expect(draft.sourceKind, revision.sourceKind);
    expect(draft.sourceCalendarEventId, revision.sourceCalendarEventId);
    expect(draft.sourceCalendarEventFingerprint, revision.sourceCalendarEventFingerprint);
    expect(draft.useCalendarAvailability, revision.useCalendarAvailability);
    expect(repository.confirmCalls, 0);
  });

  testWidgets('cancel Exam after editing expanded settings writes no proposal',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(tester, repository: repository,
      page: DeadlinePlansPage(initialKind: DeadlinePlanKind.exam,
        initialTitle: 'Unsaved exam', initialDeadlineAt: DateTime(2026, 7, 25, 17),
        currentTime: now));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-10h')));
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Limits'));
    await tester.enterText(find.byKey(const ValueKey('deadline-daily-cap')), '175');
    await _tap(tester, find.text('Study rhythm'));
    await _tap(tester, find.byKey(const ValueKey('preparation-session-custom')));
    await tester.enterText(find.byKey(const ValueKey('preparation-session-minutes')), '65');
    await _tap(tester, find.byKey(const ValueKey('deadline-editor-close')));
    expect(find.byKey(const ValueKey('deadline-editor-footer')), findsNothing);
    expect(repository.proposalDrafts, isEmpty);
    expect(repository.confirmCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Preparation renders all Health states and numbers',
      (tester) async {
    final health = _healthProjection();
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      healthLoader: () async => health,
      page: DeadlinePlansPage(currentTime: now),
      size: const Size(320, 2200),
      textScaler: const TextScaler.linear(2),
    );

    expect(find.text('Healthy capacity'), findsOneWidget);
    expect(find.text('Plan soon'), findsOneWidget);
    expect(find.text('Capacity shortfall'), findsOneWidget);
    expect(find.text('Availability unknown'), findsOneWidget);
    expect(find.text('6'), findsWidgets);
    expect(find.text('5 h'), findsWidgets);
    expect(find.textContaining('Latest safe start:'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Preparation transport failure is not Unknown capacity',
      (tester) async {
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      healthLoader: () => Future.error(StateError('offline')),
      page: DeadlinePlansPage(currentTime: now),
    );
    expect(
      find.textContaining('Could not load the study-time check'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Preparation refresh error and retry loading replace prior warnings',
      (tester) async {
    var reads = 0;
    final retry = Completer<ExamPlanHealth?>();
    Future<ExamPlanHealth?> loadHealth() {
      reads += 1;
      if (reads == 1) return Future.value(_healthProjection());
      if (reads == 2) return Future.error(StateError('offline'));
      return retry.future;
    }

    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      healthLoader: loadHealth,
      page: DeadlinePlansPage(currentTime: now),
    );
    expect(find.text('Plan soon'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(DeadlinePlansPage)),
    );
    container.invalidate(examPlanHealthProvider);
    await tester.pumpAndSettle();
    expect(find.text('Retry study-time check'), findsOneWidget);
    expect(find.text('Plan soon'), findsNothing);

    await tester.tap(find.text('Retry study-time check'));
    await tester.pump();
    expect(find.text('Checking study time…'), findsOneWidget);
    expect(find.text('Retry study-time check'), findsNothing);
    expect(find.text('Plan soon'), findsNothing);

    retry.complete(null);
    await tester.pumpAndSettle();
  });

  for (final width in [390.0, 1100.0]) {
  testWidgets('empty plans start with one choice and no unusable tools at $width',
      (tester) async {
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      size: Size(width, 1200),
      healthLoader: () async => ExamPlanHealth(
        generatedAt: DateTime.utc(2026, 7, 18, 8),
        timezone: 'UTC',
        localDate: '2026-07-18',
        exams: const [],
      ),
      page: DeadlinePlansPage(currentTime: now),
    );
    expect(find.text('What are you preparing for?'), findsOneWidget);
    expect(find.byKey(const ValueKey('preparation-exam-plan-health')), findsNothing);
    expect(find.byKey(const ValueKey('multi-exam-target-picker')), findsNothing);
    expect(find.byKey(const ValueKey('multi-exam-preview-button')), findsNothing);
    final exam = find.byKey(const ValueKey('preparation-kind-exam'));
    final series = find.byKey(const ValueKey('preparation-kind-assignment'));
    expect(exam.hitTestable(), findsOneWidget);
    expect(series.hitTestable(), findsOneWidget);
    expect(tester.getSize(exam).width, closeTo(tester.getSize(series).width, 0.01));
    await _tap(tester, series);
    expect(find.byKey(const ValueKey('assignment-series-title')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  }

  testWidgets('Exam system back preserves an invalid draft and reveals its field on retry', (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      size: const Size(390, 844),
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam,
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 25, 17),
        currentTime: now,
      ),
    );
    final estimate = find.byKey(const ValueKey('deadline-estimate-5h'));
    final settings = find.byKey(const ValueKey('deadline-study-settings'));
    final minutes = find.byKey(const ValueKey('preparation-session-minutes'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, estimate);
    await _tap(tester, settings);
    await _tap(tester, find.text('Study rhythm'));
    await _tap(tester, find.byKey(const ValueKey('preparation-session-custom')));
    await tester.enterText(minutes, '19');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(settings, findsOneWidget);
    expect(minutes, findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Algorithms exam'), findsOneWidget);
    expect(estimate, findsNothing);
    await _tap(tester, find.text('Continue'));
    expect(tester.widget<ChoiceChip>(estimate).selected, isTrue);
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts, isEmpty);
    expect(tester.state<FormFieldState<String>>(minutes).value, '19');
    await tester.enterText(minutes, '65');
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts.single.estimatedTotalMinutes, 300);
    expect(repository.proposalDrafts.single.preferredSessionMinutes, 65);
    expect(repository.confirmCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Exam presets and custom focus minutes retain exact draft values',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam,
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 25, 17),
        currentTime: now,
      ),
      size: const Size(390, 844),
    );
    await _tap(tester, find.text('Continue'));
    for (final hours in [20, 30]) {
      final preset = find.byKey(ValueKey('deadline-estimate-${hours}h'));
      await _tap(tester, preset);
      expect(tester.widget<ChoiceChip>(preset).selected, isTrue);
    }
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Study rhythm'));
    await _tap(tester, find.byKey(const ValueKey('preparation-session-custom')));
    final minutes = find.byKey(const ValueKey('preparation-session-minutes'));
    for (final invalid in ['24', '181', '']) {
      await tester.enterText(minutes, invalid);
      await _tap(tester, find.text('Create preview'));
      expect(repository.proposalDrafts, isEmpty);
      expect(find.text('Enter 25–180 minutes.'), findsOneWidget);
    }
    await tester.enterText(minutes, '65');
    await _tap(tester, find.text('Back'));
    expect(minutes, findsNothing);
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Study rhythm'));
    final input = find.descendant(of: minutes, matching: find.byType(EditableText));
    expect(tester.widget<EditableText>(input).controller.text, '65');
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts.single.estimatedTotalMinutes, 1800);
    expect(repository.proposalDrafts.single.preferredSessionMinutes, 65);
    expect(repository.proposalDrafts.single.maxDailyMinutes, 120);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Health stays visible when the legacy plan feed exceeds its cap',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      targetedPlan: _plan(),
      feedError: const DeadlinePlanContractException(
        'Deadline plan feed exceeds its V1 bound.',
      ),
    );
    await _pumpPage(
      tester,
      repository: repository,
      healthLoader: () async => _healthProjection(),
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('Preparation plans unavailable'), findsOneWidget);
    expect(find.text('Enough study time?'), findsOneWidget);
    expect(find.text('Plan soon'), findsOneWidget);

    await _tap(tester, find.text('Review preparation plan').first);
    expect(repository.getPlanCalls, 1);
    expect(find.text('Algorithms exam'), findsOneWidget);
  });

  testWidgets('feed-error deep link performs one independent targeted read',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      targetedPlan: _plan(),
      feedError: const DeadlinePlanContractException(
        'Deadline plan feed exceeds its V1 bound.',
      ),
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: const DeadlinePlansPage(initialPlanId: deadlinePlanId),
    );

    expect(repository.getPlanCalls, 1);
    expect(find.text('Preparation plans unavailable'), findsOneWidget);
    expect(find.text('Algorithms exam'), findsOneWidget);
  });

  testWidgets('edited Exam invalidates an in-flight Health preview',
      (tester) async {
    final previewCompleter = Completer<ExamPlanHealthPreview>();
    final healthRepository = _FakeExamPlanHealthRepository(
      previewResult: previewCompleter.future,
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      examHealthRepository: healthRepository,
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.exam,
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 25, 17),
        currentTime: now,
      ),
    );

    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Limits'));
    final check = find.byKey(const ValueKey('exam-plan-health-preview'));
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pump();
    expect(healthRepository.previewDrafts, hasLength(1));
    expect(healthRepository.previewDrafts.single.title, 'Algorithms exam');
    expect(
      healthRepository.previewDrafts.single.sourceKind,
      DeadlinePlanSourceKind.manual,
    );

    await tester.enterText(
      find.byKey(const ValueKey('deadline-daily-cap')),
      '180',
    );
    previewCompleter.complete(_healthPreview());
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('exam-plan-health-preview-result')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('exam-plan-health-preview')),
      findsOneWidget,
    );
  });

  testWidgets('saved draft Health omits identity while active replan binds it',
      (tester) async {
    Future<ExamPlanHealthPreviewDraft> previewFor(DeadlinePlan plan) async {
      final healthRepository = _FakeExamPlanHealthRepository(
        previewResult: Future.value(_healthPreview()),
      );
      await _pumpPage(
        tester,
        repository: _FakeDeadlinePlanRepository(
          feeds: [
            DeadlinePlanFeed(plans: [plan]),
          ],
        ),
        examHealthRepository: healthRepository,
        page: DeadlinePlansPage(currentTime: now),
      );
      if (find.text('Edit plan').evaluate().isEmpty) {
        await _tap(tester, find.text('Algorithms exam'));
      }
      await _tap(tester, find.text('Edit plan'));
      if (find.text('Change values').evaluate().isNotEmpty) {
        await _tap(tester, find.text('Change values'));
      }
      await _tap(tester, find.text('Continue'));
      await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
      await _tap(
        tester,
        find.byKey(const ValueKey('exam-plan-health-preview')),
      );
      final preview = healthRepository.previewDrafts.single;
      await _tap(tester, find.byKey(const ValueKey('deadline-editor-close')));
      return preview;
    }

    final draftPreview = await previewFor(_plan(status: 'draft'));
    expect(draftPreview.planId, isNull);
    expect(draftPreview.baseRevision, isNull);

    final activePreview = await previewFor(_plan());
    expect(activePreview.planId, deadlinePlanId);
    expect(activePreview.baseRevision, 1);
  });

  testWidgets('new calendar Assignment submits the 360 minute daily default',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    final prefill = _FakeCalendarPrefillDataSource(
      result: DeadlineCalendarPrefill.current(
        eventId: deadlineCalendarEventId,
        title: 'Imported coursework',
        sourceFingerprint: deadlineFingerprint,
        kind: DeadlineCalendarEventKind.timed,
        startsAt: DateTime.parse('2026-07-25T15:00:00Z'),
        startsOn: null,
      ),
    );
    await _pumpPage(
      tester,
      repository: repository,
      prefillDataSource: prefill,
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
        currentTime: now,
      ),
    );

    await _tap(tester, find.text('Assignment'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
    expect(find.byKey(const ValueKey('deadline-daily-cap')), findsNothing);
    final dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('deadline-daily-cap'), skipOffstage: false),
    );
    expect(dailyCap.controller!.text, '360');
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts.single.maxDailyMinutes, 360);
    expect(repository.proposalDrafts.single.kind, DeadlinePlanKind.assignment);
    expect(repository.confirmCalls, 0);
  });

  testWidgets('manual daily cap survives kind changes and is submitted',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    final prefill = _FakeCalendarPrefillDataSource(
      result: DeadlineCalendarPrefill.current(
        eventId: deadlineCalendarEventId,
        title: 'Imported coursework',
        sourceFingerprint: deadlineFingerprint,
        kind: DeadlineCalendarEventKind.timed,
        startsAt: DateTime.parse('2026-07-25T15:00:00Z'),
        startsOn: null,
      ),
    );
    await _pumpPage(
      tester,
      repository: repository,
      prefillDataSource: prefill,
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
        currentTime: now,
      ),
    );

    await _tap(tester, find.text('Assignment'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-2h')));
    await _tap(tester, find.text('Adjust plan'));

    await tester.enterText(
      find.byKey(const ValueKey('deadline-daily-cap')),
      '275',
    );
    await _tap(tester, find.text('Back'));
    await _tap(tester, find.text('Exam'));
    await _tap(tester, find.text('Assignment'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.text('Adjust plan'));
    final dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('deadline-daily-cap')),
    );
    expect(dailyCap.controller!.text, '275');
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts.single.maxDailyMinutes, 275);
    expect(repository.proposalDrafts.single.kind, DeadlinePlanKind.assignment);
  });

  testWidgets('existing and retained Assignment Series keep their custom cap',
      (tester) async {
    final series = AssignmentSeriesResponse.fromJson(
      assignmentSeriesEnvelope(status: 'active'),
    ).series;
    final seriesRepository = _FakeAssignmentSeriesRepository(
      series: [series],
      proposalErrors: [
        AppException(
          'Invalid request',
          cause: const ApiFailure(
            kind: ApiFailureKind.response,
            statusCode: 400,
          ),
        ),
      ],
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      assignmentSeriesRepository: seriesRepository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _tap(tester, find.text(series.title));
    await _tap(tester, find.text('Edit all future'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.text('Continue'));
    expect(find.byKey(const ValueKey('assignment-series-daily-cap')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('series-limits')));
    var dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('assignment-series-daily-cap')),
    );
    expect(dailyCap.controller!.text, '60');

    await tester.enterText(
      find.byKey(const ValueKey('assignment-series-daily-cap')),
      '275',
    );
    await _tap(tester, find.text('Create series preview'));
    expect(seriesRepository.proposalDrafts.single.maxDailyMinutes, 275);
    await _tap(tester, find.text('Dismiss'));
    await _tap(tester, find.text('Review series values'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.text('Continue'));
    expect(find.byKey(const ValueKey('assignment-series-daily-cap')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('series-limits')));
    dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('assignment-series-daily-cap')),
    );
    expect(dailyCap.controller!.text, '275');
  });

  testWidgets('Assignment Series Edit one keeps the occurrence kind locked',
      (tester) async {
    final series = AssignmentSeriesResponse.fromJson(
      assignmentSeriesEnvelope(status: 'active'),
    ).series;
    final occurrencePlan = _planWithIdentity(
      id: '40000000-0000-4000-8000-000000000001',
      title: 'Weekly algorithms sheet · 1',
      kind: DeadlinePlanKind.assignment,
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [occurrencePlan]),
        ],
      ),
      assignmentSeriesRepository: _FakeAssignmentSeriesRepository(
        series: [series],
      ),
      page: DeadlinePlansPage(currentTime: now),
    );

    await _tap(
      tester,
      find.descendant(
        of: find.byKey(ValueKey('assignment-series-${series.id}')),
        matching: find.text(series.title),
      ),
    );
    await _tap(tester, find.text('Edit one'));
    await _tap(tester, find.text('Change values'));

    final locked = find.byKey(const ValueKey('deadline-locked-kind'));
    expect(locked, findsOneWidget);
    expect(
      find.descendant(of: locked, matching: find.text('Assignment')),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);
  });

  testWidgets(
      'general preparation action offers Exam and weekly Assignment after a direct entry',
      (tester) async {
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      page: DeadlinePlansPage(
        initialKind: DeadlinePlanKind.assignment,
        currentTime: now,
      ),
    );

    expect(find.text('Add weekly assignments'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(find.byKey(const ValueKey('preparation-kind-dialog')), findsNothing);
    expect(
      find.byKey(const ValueKey('preparation-kind-exam')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('preparation-kind-assignment')),
      findsOneWidget,
    );

    await _tap(
      tester,
      find.byKey(const ValueKey('preparation-kind-exam')),
    );
    expect(find.byKey(const ValueKey('deadline-locked-kind')), findsOneWidget);
    expect(find.text('One preparation plan with one deadline.'), findsNothing);
    expect(find.text('New exam'), findsOneWidget);
    expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);

    await _tap(tester, find.text('Cancel'));
    await _tap(
      tester,
      find.byKey(const ValueKey('preparation-kind-assignment')),
    );
    expect(find.text('Add weekly assignments'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('assignment-series-locked-kind')),
      findsOneWidget,
    );
  });

  testWidgets('two-step Exam requires an explicit estimate without prior-work choice',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 18, 18),
        currentTime: now,
      ),
    );

    await _tap(tester, find.text('Exam'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.text('Create preview'));
    expect(
      find.text('Enter 30 minutes to 500 hours of total preparation.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));

    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-5h')));
    expect(find.textContaining('cannot estimate this for you'), findsNothing);
    await _tap(tester,
        find.byTooltip('Show information about Study time'));
    expect(find.textContaining('cannot estimate this for you'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Limits'));
    expect(find.text('3 / 3'), findsNothing);
    expect(find.textContaining('prior work'), findsNothing);
    expect(
      find.text('This exam · per day'),
      findsOneWidget,
    );
    expect(find.textContaining('Re-import after calendar changes'), findsNothing);
    await _tap(tester,
        find.byKey(const ValueKey('deadline-planning-details')));
    expect(find.textContaining('Re-import after calendar changes'), findsOneWidget);
  });

  testWidgets('hides seven-day load but keeps its budget in the editor',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 18, 18),
        currentTime: now,
      ),
    );

    expect(find.text('Your next 7 days'), findsNothing);
    expect(
      find.text('2h total preparation per day across confirmed plans.'),
      findsNothing,
    );
    expect(find.textContaining('50 min reserved'), findsNothing);

    await _tap(tester, find.text('Exam'));
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-estimate-5h')));
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
await _tap(tester, find.text('Limits'));

    expect(
      find.text('All plans · 2h/day'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('edit-preparation-budget')), findsOneWidget);
    expect(find.textContaining('Daily budget is shared'), findsNothing);
    await _tap(tester,
        find.byKey(const ValueKey('deadline-planning-details')));
    expect(find.textContaining('Daily budget is shared'), findsOneWidget);
  });

  for (final sample in [(320.0, 2.0), (390.0, 1.0)]) {
    testWidgets('pending Exam preview keeps metrics and details at ${sample.$1}/${sample.$2}',
        (tester) async {
      final plan = _plan(status: 'draft');
      final repository = _FakeDeadlinePlanRepository(feeds: [DeadlinePlanFeed(plans: [plan])]);
      await _pumpPage(tester, repository: repository,
        size: Size(sample.$1, 844), textScaler: TextScaler.linear(sample.$2),
        page: DeadlinePlansPage(initialPlanId: deadlinePlanId, currentTime: now));
      await tester.scrollUntilVisible(find.text('To plan'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      for (final metric in [('To plan', '4 h 5 min'), ('Proposed', '50 min'), ('Unplaced', '3 h 15 min')]) {
        final label = find.text(metric.$1);
        expect(label, findsOneWidget);
        final group = find.ancestor(of: label, matching: find.byType(Column)).first;
        expect(find.descendant(of: group, matching: find.text(metric.$2)), findsOneWidget);
      }
      expect(find.text('Proposed estimate'), findsNothing);
      expect(find.text('Tracked focus'), findsNothing);
      final details = find.byKey(const ValueKey('deadline-preview-details-$deadlinePlanId-1'));
      await _tap(tester, details);
      expect(find.text('Proposed estimate'), findsOneWidget);
      expect(find.text('Tracked focus'), findsOneWidget);
      await _tap(tester, details);
      expect(find.text('Proposed estimate'), findsNothing);
      final confirm = find.text('Confirm reservations');
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      expect(confirm.hitTestable(), findsOneWidget);
      expect(repository.proposalDrafts, isEmpty);
      expect(repository.confirmCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('single-page same-day preview needs explicit confirmation',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      proposalResults: [_plan(status: 'draft')],
      confirmResult: _plan(),
    );
    final snapshotRefresh = _RecordingSnapshotRefresh();
    await _pumpPage(
      tester,
      repository: repository,
      snapshotRefresh: snapshotRefresh,
      profileDateSource: SessionProfileLocalDateSource(
        session: const AppSession.authenticated(_berlinProfile),
        currentInstant: () => DateTime(2026, 7, 18, 10),
      ),
      page: DeadlinePlansPage(
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 18, 18),
        currentTime: now,
      ),
    );

    await _completeNewWizard(tester);

    expect(repository.proposalDrafts, hasLength(1));
    expect(repository.proposalDrafts.single.bufferDays, 0);
    expect(repository.confirmCalls, 0);
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsOneWidget);
    expect(_inExamReview(find.text('Confirm reservations')), findsOneWidget);

    await _tap(tester, _inExamReview(find.text('Confirm reservations')));
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsNothing);
    expect(find.text('Reserve these focus blocks?'), findsOneWidget);
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AppConfirmationDialog),
        matching: find.text('Confirm reservations'),
      ),
    );

    expect(repository.confirmCalls, 1);
    expect(snapshotRefresh.taskTargetDates, ['2026-07-18']);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Preview'), findsNothing);
  });

  testWidgets('unavailable calendar source can detach to a manual proposal',
      (tester) async {
    final sourcePlan = _calendarPlan(DeadlinePlanSourceStatus.unavailable);
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [sourcePlan]),
      ],
      proposalResults: [sourcePlan],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _tapPlanAction(tester, 'Edit plan');
    expect(
      find.textContaining('Imported source changed or unavailable'),
      findsOneWidget,
    );
    final quickPreview = tester.widget<FilledButton>(
      find.byKey(const ValueKey('deadline-create-preview-existing')),
    );
    expect(quickPreview.onPressed, isNull);
    expect(repository.proposalDrafts, isEmpty);
    await _tap(tester, find.text('Change values'));
    expect(
      find.textContaining('Turn this off to keep your reviewed title'),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.byKey(const ValueKey('deadline-keep-calendar-source')),
    );
    expect(
      find.textContaining('will no longer depend on the imported event'),
      findsOneWidget,
    );
    expect(
      find.textContaining('before this plan was first activated'),
      findsNothing,
    );
    await _tap(tester, find.text('Continue'));
    expect(find.textContaining('25 min linked Focus'), findsOneWidget);
    await _tap(tester, find.text('Create preview'));

    final draft = repository.proposalDrafts.single;
    expect(draft.sourceKind, DeadlinePlanSourceKind.manual);
    expect(draft.sourceCalendarEventId, isNull);
    expect(draft.sourceCalendarEventFingerprint, isNull);
    expect(draft.useCalendarAvailability, isFalse);
  });

  testWidgets('active blocks stay visible and startable under staged replan',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(
          plans: [_plan(pending: true)],
        ),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('Revised algorithms exam'), findsOneWidget);
    expect(find.text('Currently reserved until you confirm'), findsOneWidget);
    expect(find.text('Algorithms exam'), findsOneWidget);
    expect(
      find.byTooltip('Start plan focus with this remaining duration'),
      findsOneWidget,
    );

    await _tap(tester, find.text('Edit plan'));
    expect(find.text('1 / 3'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-study-settings')), findsNothing);
    expect(find.text('Create preview with these values'), findsNothing);
    expect(repository.proposalDrafts, isEmpty);
  });

  testWidgets('preparation preview explains learned timing evidence',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_learnedPendingPlan()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _expandPlan(tester);
    expect(
      find.byKey(const Key('deadline-learned-timing-applied')),
      findsOneWidget,
    );
    expect(
      find.text('Learned timing applied · 24 rated sessions'),
      findsOneWidget,
    );
  });

  testWidgets('preparation preview labels an actual Setup timing fallback',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_learnedPendingPlan(fellBackToSetup: true)]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(
      find.text(
        'Learned timing considered · Setup fallback · 24 rated sessions',
      ),
      findsOneWidget,
    );
  });

  testWidgets('active missed warning remains visible under staged replan',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_pendingPlanWithMissedActiveBlock()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('Plan needs attention'), findsOneWidget);
    expect(
      find.text('Current reservations still need attention until you confirm the replacement.'),
      findsOneWidget,
    );
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('plan actions share one mobile row at text scale $scale',
        (tester) async {
      await _pumpPage(
        tester,
        repository: _FakeDeadlinePlanRepository(
          feeds: [DeadlinePlanFeed(plans: [_plan()])],
        ),
        page: DeadlinePlansPage(currentTime: now),
        size: const Size(320, 700),
        textScaler: TextScaler.linear(scale),
      );
      await _expandPlan(tester);
      await tester.ensureVisible(find.text('Edit plan'));
      await tester.pumpAndSettle();
      final buttons = ['Edit plan', 'Complete', 'Remove'].map((label) =>
          find.ancestor(of: find.text(label), matching: find.byType(OutlinedButton)));
      final rects = buttons.map(tester.getRect).toList();
      for (final rect in rects) {
        expect(rect.top, closeTo(rects.first.top, 0.1));
        expect(rect.width, greaterThanOrEqualTo(44));
        expect(rect.height, greaterThanOrEqualTo(44));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
      }
      expect(rects[0].right, lessThan(rects[1].left));
      expect(rects[1].right, lessThan(rects[2].left));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('active plan exposes deterministic planning and credit rules',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _expandPlan(tester);
    expect(
      find.textContaining('Rule-based windows: prefers 08:00–13:00'),
      findsNothing,
    );
    expect(find.text('Start a block to focus on its remaining time.'), findsOneWidget);
    expect(find.textContaining('Linked Focus completed after this plan'), findsNothing);
    await tester.tap(
      find.byKey(
        const ValueKey(
          'deadline-plan-info-control-How new previews place time',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Rule-based windows: prefers 08:00–13:00'),
      findsOneWidget,
    );
    expect(
      find.textContaining('A new or replanned Exam preview spreads'),
      findsOneWidget,
    );
    expect(find.text('Entered prior credit'), findsNothing);
    expect(
      find.textContaining('Linked Focus completed after this plan'),
      findsOneWidget,
    );
  });

  testWidgets('active Assignment describes only the next preview allocation',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(
          plans: [
            _planWithKind(
              DeadlinePlanKind.assignment,
              maxDailyMinutes: 275,
            ),
          ],
        ),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _expandPlan(tester);
    await tester.tap(
      find.byKey(
        const ValueKey(
          'deadline-plan-info-control-How new previews place time',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('A new or replanned Assignment preview fills'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Assignment preparation fills'),
      findsNothing,
    );
  });

  testWidgets('missed preparation blocks offer deliberate recovery replanning',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_missedPlan()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _expandPlan(tester);
    expect(find.text('Plan needs attention'), findsOneWidget);
    expect(find.textContaining('50 min still uncredited'), findsOneWidget);

    await _tap(
      tester,
      find.byKey(
        const ValueKey(
          'deadline-replan-missed-11111111-1111-4111-8111-111111111111',
        ),
      ),
    );

    expect(find.text('Replan remaining preparation'), findsOneWidget);
    expect(
      find.textContaining('Missed preparation remains'),
      findsOneWidget,
    );
    expect(
      find.text('Create preview with these values'),
      findsOneWidget,
    );
    expect(find.text('Algorithms exam'), findsWidgets);
    expect(repository.proposalDrafts, isEmpty);
  });

  testWidgets('compact replan keeps saved values and normalizes past start',
      (tester) async {
    final sourcePlan = _plan();
    final revision = sourcePlan.activeRevision!;
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [sourcePlan]),
      ],
      proposalResults: [_plan(pending: true)],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: DateTime(2026, 7, 22, 10)),
    );

    await _tapPlanAction(tester, 'Edit plan');
    expect(find.text('Replan remaining preparation'), findsOneWidget);
    expect(find.textContaining('Plan from Jul 22, 2026'), findsOneWidget);
    expect(find.text('Preferred blocks'), findsOneWidget);
    expect(find.text('Daily maximum'), findsOneWidget);
    expect(find.text(revision.bufferDays == 1 ? 'Clear day' : 'Clear days'), findsOneWidget);
    expect(find.textContaining('Current reservations stay active until you confirm'), findsOneWidget);
    expect(find.textContaining('fixed planning rules'), findsNothing);
    await tester.tap(
      find.byKey(
        const ValueKey(
          'deadline-plan-info-control-How the preview is calculated',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('fixed planning rules'),
      findsOneWidget,
    );
    expect(repository.proposalDrafts, isEmpty);
    await _tap(tester, find.text('Create preview with these values'));

    final draft = repository.proposalDrafts.single;
    expect(draft.planId, sourcePlan.id);
    expect(draft.baseRevision, sourcePlan.latestRevision);
    expect(draft.kind, revision.kind);
    expect(draft.title, revision.title);
    expect(draft.deadlineAt, revision.deadlineAt);
    expect(draft.estimatedTotalMinutes, revision.estimatedTotalMinutes);
    expect(draft.creditedPriorMinutes, revision.creditedPriorMinutes);
    expect(draft.preferredSessionMinutes, revision.preferredSessionMinutes);
    expect(draft.maxDailyMinutes, revision.maxDailyMinutes);
    expect(draft.planningStartOn, '2026-07-22');
    expect(draft.bufferDays, revision.bufferDays);
    expect(draft.sourceKind, revision.sourceKind);
    expect(draft.sourceCalendarEventId, revision.sourceCalendarEventId);
    expect(
      draft.sourceCalendarEventFingerprint,
      revision.sourceCalendarEventFingerprint,
    );
    expect(
      draft.useCalendarAvailability,
      revision.useCalendarAvailability,
    );
    expect(repository.confirmCalls, 0);
    expect(_inExamReview(find.text('Confirm reservations')), findsOneWidget);
    expect(_inExamReview(find.text('Currently reserved until you confirm')), findsOneWidget);
  });

  testWidgets('compact replan blocks a saved finish-by time in the past',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(
          plans: [_planWithDeadline('2026-07-18T07:00:00Z')],
        ),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _tapPlanAction(tester, 'Edit plan');
    expect(
      find.textContaining('Finish-by time has passed'),
      findsOneWidget,
    );
    final quickPreview = tester.widget<FilledButton>(
      find.byKey(const ValueKey('deadline-create-preview-existing')),
    );
    expect(quickPreview.onPressed, isNull);
    expect(repository.proposalDrafts, isEmpty);

    await _tap(tester, find.text('Change values'));
    expect(find.text('1 / 3'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-study-settings')), findsNothing);
  });

  testWidgets('large active plan initially renders only six block rows',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_planWithEightBlocks()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _expandPlan(tester);
    expect(
      find.byKey(
        const ValueKey(
          'deadline-block-00000006-0000-4000-8000-000000000006',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(
        const ValueKey(
          'deadline-block-00000007-0000-4000-8000-000000000007',
        ),
      ),
      findsNothing,
    );
    await tester.drag(_pageScrollable(), const Offset(0, -240));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Show all 8 blocks'));
    expect(
      find.byKey(
        const ValueKey(
          'deadline-block-00000008-0000-4000-8000-000000000008',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Show fewer blocks'), findsOneWidget);
  });

  testWidgets('terminal history is collapsed until explicitly expanded',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan(status: 'completed')]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('History'), findsOneWidget);
    expect(find.text('10:00–10:50'), findsNothing);
    await _expandPlan(tester);
    expect(find.text('Jul 20, 2026'), findsOneWidget);
    expect(find.text('10:00–10:50'), findsOneWidget);
    expect(find.text('Study blocks · Europe/Berlin'), findsOneWidget);
  });

  testWidgets('open plans and history keep exactly one accordion expanded',
      (tester) async {
    const secondId = '55555555-5555-4555-8555-555555555555';
    const historyId = '66666666-6666-4666-8666-666666666666';
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(
          plans: [
            _plan(),
            _planWithIdentity(
              id: secondId,
              title: 'History assignment',
            ),
            _planWithIdentity(
              id: historyId,
              title: 'Completed statistics exam',
              status: 'completed',
            ),
          ],
        ),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    expect(find.text('Open plans'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.textContaining('Finish by'), findsNothing);

    await _tap(
      tester,
      find.byKey(const ValueKey('deadline-toggle-plan-$secondId')),
    );
    expect(find.textContaining('Finish by'), findsOneWidget);
    await _tap(
      tester,
      find.byKey(const ValueKey('deadline-toggle-plan-$deadlinePlanId')),
    );
    expect(find.textContaining('Finish by'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('deadline-block-$deadlineBlockId')),
      findsOneWidget,
    );
  });

  testWidgets('status and type pills use their semantic tones', (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(
          plans: [
            _plan(pending: true),
            _planWithIdentity(
              id: '55555555-5555-4555-8555-555555555555',
              title: 'Completed assignment',
              status: 'completed',
            ),
            _planWithIdentity(
              id: '66666666-6666-4666-8666-666666666666',
              title: 'Cancelled exam',
              status: 'cancelled',
            ),
          ],
        ),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    AppStatusTone tone(String label) => tester
        .widget<AppStatusPill>(
          find
              .byWidgetPredicate(
                (widget) => widget is AppStatusPill && widget.label == label,
              )
              .first,
        )
        .tone;
    expect(tone('Preview'), AppStatusTone.attention);
    expect(tone('Completed'), AppStatusTone.success);
    expect(tone('Cancelled'), AppStatusTone.danger);
    expect(tone('Exam'), AppStatusTone.info);
  });

  testWidgets('completing a long scrolled plan leaves a visible history card',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_planWithEightBlocks()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
      size: const Size(1200, 650),
    );
    await _expandPlan(tester);
    await _tap(tester, find.text('Complete'));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AppConfirmationDialog),
        matching: find.text('Mark complete'),
      ),
    );

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Algorithms exam').hitTestable(), findsOneWidget);
    expect(
      find.byKey(const ValueKey('deadline-plan-inline-error')),
      findsNothing,
    );
  });

  testWidgets('failed completion preserves the active card and inline error',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
      completeError: StateError('offline'),
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );
    await _expandPlan(tester);
    await _tap(tester, find.text('Complete'));
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AppConfirmationDialog),
        matching: find.text('Mark complete'),
      ),
    );

    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Complete'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('deadline-plan-inline-error')),
      findsOneWidget,
    );
  });

  testWidgets('409 reload retains values and rebases against latest revision',
      (tester) async {
    final conflict = _conflict(
      'Deadline plan changed. Reload before replanning.',
    );
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
        DeadlinePlanFeed(plans: [_plan(pending: true)]),
      ],
      proposalErrors: [conflict],
      proposalResults: [_plan(pending: true)],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(currentTime: now),
    );

    await _submitExistingWizard(tester);
    expect(repository.proposalDrafts.single.baseRevision, 1);
    expect(
      find.textContaining('Load the latest saved plan before reviewing'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Load latest plan'));
    await tester.scrollUntilVisible(
      find.text('Entered plan values kept'),
      400,
      scrollable: _pageScrollable(),
    );
    expect(find.text('Entered plan values kept'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Review entered values'),
      find.byType(CustomScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    final reviewValues = find.text('Review entered values').hitTestable();
    expect(reviewValues, findsOneWidget);
    await tester.tap(reviewValues);
    await tester.pumpAndSettle();
    final locked = find.byKey(const ValueKey('deadline-locked-kind'));
    expect(locked, findsOneWidget);
    expect(
      find.descendant(of: locked, matching: find.text('Exam')),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);
    await _tap(tester, find.text('Continue'));
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Limits'));
    final dailyCap = tester.widget<TextField>(
      find.byKey(const ValueKey('deadline-daily-cap')),
    );
    expect(dailyCap.controller!.text, '120');
    await _tap(tester, find.text('Create preview'));

    expect(repository.proposalDrafts, hasLength(2));
    expect(repository.proposalDrafts.last.baseRevision, 2);
    expect(repository.proposalDrafts.last.kind, DeadlinePlanKind.exam);
    expect(repository.proposalRequestIds.toSet(), hasLength(2));
  });

  for (final width in [390.0, 1100.0, 320.0]) {
    testWidgets('calendar page focuses event and preserves other tools at $width',
        (tester) async {
      const otherId = '40000000-0000-4000-8000-000000000001';
      final repository = _FakeDeadlinePlanRepository(feeds: [
        DeadlinePlanFeed(plans: [
          _calendarPlan(DeadlinePlanSourceStatus.current),
          _planWithIdentity(id: otherId, title: 'Another exam'),
        ]),
      ]);
      await _pumpPage(
        tester,
        repository: repository,
        prefillDataSource: _FakeCalendarPrefillDataSource(
          result: DeadlineCalendarPrefill.current(
            eventId: deadlineCalendarEventId,
            title: 'Selected calendar event',
            sourceFingerprint: deadlineFingerprint,
            kind: DeadlineCalendarEventKind.timed,
            startsAt: DateTime.parse('2026-07-25T15:00:00Z'),
            startsOn: null,
          ),
        ),
        size: Size(width, width == 320 ? 1800 : 1000),
        textScaler: width == 320 ? const TextScaler.linear(2) : TextScaler.noScaling,
        page: DeadlinePlansPage(
          sourceCalendarEventId: deadlineCalendarEventId,
          currentTime: now,
        ),
      );
      await _tap(tester, find.widgetWithText(TextButton, 'Cancel'));
      expect(find.text('Selected calendar event'), findsOneWidget);
      expect(find.byKey(const ValueKey('deadline-plan-$deadlinePlanId')), findsOneWidget);
      expect(find.byKey(const ValueKey('deadline-plan-$otherId')), findsNothing);
      expect(find.text('Your estimate leads the plan'), findsNothing);
      expect(find.text('No preparation plan yet'), findsNothing);
      await tester.scrollUntilVisible(find.text('All plans'), 400,
          scrollable: _pageScrollable());
      await tester.pumpAndSettle();
      expect(find.text('Plan preparation'), findsOneWidget);
      expect(find.text('More planning options'), findsNothing);
      await _tap(tester, find.text('Plan preparation'));
      expect(find.text('What are you preparing for?'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(find.byKey(const ValueKey('deadline-plan-$otherId')), findsNothing);
      await _tap(tester, find.text('Saved plans'));
      expect(find.byKey(const ValueKey('deadline-plan-$otherId')), findsOneWidget);
      expect(find.text('Plan preparation'), findsOneWidget);
      await _tap(tester, find.text('Saved plans'));
      await tester.scrollUntilVisible(find.text('Redistribute study time'), 400,
          scrollable: _pageScrollable());
      await tester.pumpAndSettle();
      expect(find.text('Redistribute study time'), findsOneWidget);
      expect(repository.proposalDrafts, isEmpty);
      expect(repository.confirmCalls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('current calendar prefill is loaded outside the URL',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    final source = _FakeCalendarPrefillDataSource(
      result: DeadlineCalendarPrefill.current(
        eventId: deadlineCalendarEventId,
        title: 'Private algorithms exam',
        sourceFingerprint: deadlineFingerprint,
        kind: DeadlineCalendarEventKind.timed,
        startsAt: DateTime.parse('2026-07-25T15:00:00Z'),
        startsOn: null,
      ),
    );
    await _pumpPage(
      tester,
      repository: repository,
      prefillDataSource: source,
      profileDateSource: SessionProfileLocalDateSource(
        session: AppSession.authenticated(_berlinProfile),
      ),
      size: const Size(390, 844),
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
        currentTime: now,
      ),
    );

    expect(source.calls, 1);
    expect(find.byKey(const ValueKey('deadline-plan-title')), findsNothing);
    expect(find.text('Private algorithms exam'), findsNWidgets(2));
    await _tap(tester, find.text('Edit event details'));
    final title = tester.widget<TextField>(
      find.byKey(const ValueKey('deadline-plan-title')),
    );
    expect(title.controller!.text, 'Private algorithms exam');
    expect(
      find.textContaining('Europe/Berlin'),
      findsNWidgets(2),
    );
    expect(
      find.byKey(const ValueKey('deadline-keep-calendar-source')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('deadline-locked-kind')), findsNothing);
    expect(
      find.byType(SegmentedButton<DeadlinePlanKind>),
      findsOneWidget,
    );
    await _tap(tester, find.text('Edit event details'));
    await _tap(tester, find.text('Exam'));
    expect(find.text('New exam'), findsOneWidget);
    await _tap(tester, find.text('Continue'));
    expect(find.textContaining('Try topics'), findsNothing);
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts, isEmpty);
    expect(find.textContaining('Enter 30 minutes'), findsOneWidget);
    await _tap(tester, find.text('2 h'));
    expect(find.byKey(const ValueKey('deadline-daily-cap')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
    await _tap(tester, find.text('Limits'));
    expect(find.byKey(const ValueKey('deadline-daily-cap')), findsOneWidget);
    expect(find.textContaining('Clear days have no study blocks'), findsNothing);
    await _tap(tester,
        find.byKey(const ValueKey('deadline-planning-details')));
    expect(find.textContaining('Clear days have no study blocks'), findsOneWidget);
    await _tap(tester, find.text('Back'));
    await _tap(tester, find.text('Create preview'));
    expect(repository.proposalDrafts.single.sourceCalendarEventId, deadlineCalendarEventId);
    expect(repository.proposalDrafts.single.estimatedTotalMinutes, 120);
    expect(find.byKey(const ValueKey('deadline-review-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-review-plan-$deadlinePlanId')), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('deadline-review-close')));
    expect(find.byKey(const ValueKey('deadline-plan-$deadlinePlanId')), findsOneWidget);
    expect(repository.confirmCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all-day calendar entry exposes missing time at narrow large text',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      prefillDataSource: _FakeCalendarPrefillDataSource(
        result: DeadlineCalendarPrefill.current(
          eventId: deadlineCalendarEventId,
          title: 'Coursework due',
          sourceFingerprint: deadlineFingerprint,
          kind: DeadlineCalendarEventKind.allDay,
          startsAt: null,
          startsOn: '2026-07-25',
        ),
      ),
      size: const Size(320, 844),
      textScaler: const TextScaler.linear(2),
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
        currentTime: now,
      ),
    );
    expect(find.byKey(const ValueKey('deadline-plan-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-keep-calendar-source')), findsOneWidget);
    await _tap(tester, find.text('Assignment'));
    await _tap(tester, find.text('Continue'));
    expect(find.text('Choose a type, title, and future finish-by time.'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('prefill error retries, while guest mode remains zero-call',
      (tester) async {
    final source = _FakeCalendarPrefillDataSource(
      result: DeadlineCalendarPrefill.current(
        eventId: deadlineCalendarEventId,
        title: 'Private algorithms exam',
        sourceFingerprint: deadlineFingerprint,
        kind: DeadlineCalendarEventKind.timed,
        startsAt: DateTime.parse('2026-07-25T15:00:00Z'),
        startsOn: null,
      ),
      errorsRemaining: 1,
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      prefillDataSource: source,
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
        currentTime: now,
      ),
    );
    expect(find.text('Imported event unavailable'), findsOneWidget);
    expect(find.text('Retry event'), findsNothing);
    await _tap(tester, find.byTooltip('Retry event'));
    expect(source.calls, 2);
    expect(
      find.byKey(const ValueKey('deadline-plan-title')),
      findsNothing,
    );

    final guestSource = _FakeCalendarPrefillDataSource(result: source.result);
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      prefillDataSource: guestSource,
      capabilities: const AppSurfaceCapabilities(
        isLocalDemo: true,
        canUseSyncedHabits: false,
      ),
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
      ),
    );
    expect(guestSource.calls, 0);
  });

  testWidgets('loading prefill disables generic CTA and opens one editor',
      (tester) async {
    final completer = Completer<DeadlineCalendarPrefill>();
    final result = DeadlineCalendarPrefill.current(
      eventId: deadlineCalendarEventId,
      title: 'Private algorithms exam',
      sourceFingerprint: deadlineFingerprint,
      kind: DeadlineCalendarEventKind.timed,
      startsAt: DateTime.parse('2026-07-25T15:00:00Z'),
      startsOn: null,
    );
    final source = _FakeCalendarPrefillDataSource(
      result: result,
      completer: completer,
    );
    await _pumpPage(
      tester,
      repository: _FakeDeadlinePlanRepository(),
      prefillDataSource: source,
      page: DeadlinePlansPage(
        sourceCalendarEventId: deadlineCalendarEventId,
        currentTime: now,
      ),
      settle: false,
    );

    final genericCta = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Plan preparation', skipOffstage: false),
    );
    expect(genericCta.onPressed, isNull);
    completer.complete(result);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('deadline-plan-title')),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Step 1 of 2'), findsOneWidget);
  });

  testWidgets('missing deep-linked terminal plan gets one targeted read',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      targetedPlan: _plan(status: 'completed'),
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: const DeadlinePlansPage(initialPlanId: deadlinePlanId),
    );

    expect(repository.getPlanCalls, 1);
    expect(find.text('Algorithms exam'), findsOneWidget);
    expect(find.text('Jul 20, 2026'), findsOneWidget);
    expect(find.text('10:00–10:50'), findsOneWidget);
  });

  testWidgets('deep-linked plan is immediately visible before supporting load',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: const DeadlinePlansPage(initialPlanId: deadlinePlanId),
      size: const Size(1200, 700),
    );

    expect(find.text('Algorithms exam').hitTestable(), findsOneWidget);
  });

  testWidgets('deep-linked replan opens review without changing reservations',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: const DeadlinePlansPage(
        initialPlanId: deadlinePlanId,
        openInitialReplan: true,
      ),
    );

    expect(find.text('Replan remaining preparation'), findsOneWidget);
    expect(
      find.text('Create preview with these values'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('deadline-plan-title')), findsNothing);
    expect(repository.proposalDrafts, isEmpty);

    await _tap(tester, find.text('Change values'));
    expect(find.text('1 / 3'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-study-settings')), findsNothing);
    expect(find.byKey(const ValueKey('deadline-plan-title')), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);
  });

  for (final kind in DeadlinePlanKind.values) {
    final label = kind == DeadlinePlanKind.exam ? 'Exam' : 'Assignment';
    final expectedDailyCap = kind == DeadlinePlanKind.exam ? 120 : 275;
    testWidgets(
        'existing $label stays root-kind locked in edit and deep-link replan',
        (tester) async {
      final plan = _planWithKind(kind, maxDailyMinutes: expectedDailyCap);
      final repository = _FakeDeadlinePlanRepository(
        feeds: [
          DeadlinePlanFeed(plans: [plan]),
        ],
      );
      await _pumpPage(
        tester,
        repository: repository,
        page: DeadlinePlansPage(currentTime: now),
      );

      await _tapPlanAction(tester, 'Edit plan');
      await _tap(tester, find.text('Change values'));
      var locked = find.byKey(const ValueKey('deadline-locked-kind'));
      expect(locked, findsOneWidget);
      expect(
        find.descendant(of: locked, matching: find.text(label)),
        findsOneWidget,
      );
      expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);

      if (kind == DeadlinePlanKind.exam) {
        await _tap(tester, find.text('Continue'));
        await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
      await _tap(tester, find.text('Limits'));
      } else {
        await _tap(tester, find.text('Continue'));
        await _tap(tester, find.text('Continue'));
      }
      final dailyCap = tester.widget<TextField>(
        find.byKey(const ValueKey('deadline-daily-cap')),
      );
      expect(dailyCap.controller!.text, '$expectedDailyCap');
      await _tap(tester, find.text('Create preview'));
      expect(repository.proposalDrafts.single.kind, kind);
      if (kind == DeadlinePlanKind.exam) {
        await _tap(tester, find.byKey(const ValueKey('deadline-review-close')));
      }

      await _pumpPage(
        tester,
        repository: _FakeDeadlinePlanRepository(
          feeds: [
            DeadlinePlanFeed(plans: [plan]),
          ],
        ),
        page: DeadlinePlansPage(
          initialPlanId: deadlinePlanId,
          openInitialReplan: true,
          currentTime: now,
        ),
      );
      await _tap(tester, find.text('Change values'));
      locked = find.byKey(const ValueKey('deadline-locked-kind'));
      expect(locked, findsOneWidget);
      expect(
        find.descendant(of: locked, matching: find.text(label)),
        findsOneWidget,
      );
      expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);
    });
  }

  testWidgets('focused replan isolates one plan and keeps preview staged',
      (tester) async {
    const otherPlanId = '55555555-5555-4555-8555-555555555555';
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(
          plans: [
            _plan(),
            _planWithIdentity(
              id: otherPlanId,
              title: 'Hidden history assignment',
            ),
          ],
        ),
      ],
      proposalResults: [_plan(pending: true)],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: DeadlinePlansPage(
        initialPlanId: deadlinePlanId,
        openInitialReplan: true,
        focusedReplan: true,
        currentTime: now,
      ),
    );

    expect(find.text('Replan preparation'), findsOneWidget);
    expect(find.text('Hidden history assignment'), findsNothing);
    expect(find.text('Plan preparation'), findsNothing);
    expect(find.text('Replan remaining preparation'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);

    await _tap(tester, find.text('Create preview with these values'));
    expect(repository.proposalDrafts, hasLength(1));
    expect(repository.confirmCalls, 0);
    expect(
      _inExamReview(find.text('Currently reserved until you confirm')),
      findsOneWidget,
    );
    expect(
      _inExamReview(find.text('Confirm reservations and return to Planner')),
      findsOneWidget,
    );
  });

  testWidgets('focused replan gives terminal plans an inline return path',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan(status: 'completed')]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: const DeadlinePlansPage(
        initialPlanId: deadlinePlanId,
        openInitialReplan: true,
        focusedReplan: true,
      ),
    );

    expect(find.text('This plan can no longer be replanned'), findsOneWidget);
    expect(find.text('Return to Planner'), findsOneWidget);
    expect(find.text('Replan remaining preparation'), findsNothing);
  });

  testWidgets('focused confirmation returns to Planner after explicit confirm',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
      proposalResults: [_plan(pending: true)],
      confirmResult: _plan(),
    );
    final router = GoRouter(
      initialLocation: AppRoutes.planner,
      routes: [
        GoRoute(
          path: AppRoutes.planner,
          builder: (context, state) => Scaffold(
            body: FilledButton(
              onPressed: () => context.push(
                '${AppRoutes.plannerReplan}?plan_id=$deadlinePlanId',
              ),
              child: const Text('Begin focused replan'),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.plannerReplan,
          builder: (context, state) => DeadlinePlansPage(
            initialPlanId: state.uri.queryParameters['plan_id'],
            openInitialReplan: true,
            focusedReplan: true,
            currentTime: now,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((_) => AuthController(null)),
          appSurfaceCapabilitiesProvider.overrideWithValue(
            const AppSurfaceCapabilities(
              isLocalDemo: false,
              canUseSyncedHabits: true,
              canUseSyncedExecution: true,
              canUseDeadlinePlanner: true,
            ),
          ),
          profileLocalDateSourceProvider.overrideWithValue(
            const SessionProfileLocalDateSource(
              session: AppSession.authenticated(_berlinProfile),
            ),
          ),
          deadlinePlanRepositoryProvider.overrideWithValue(repository),
          multiExamPlanRepositoryProvider.overrideWithValue(
            _FakeMultiExamPlanRepository(),
          ),
          assignmentSeriesRepositoryProvider.overrideWithValue(
            _FakeAssignmentSeriesRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Begin focused replan'));
    await _tap(tester, find.text('Create preview with these values'));
    await _tap(
      tester,
      _inExamReview(find.text('Confirm reservations and return to Planner')),
    );
    await _tap(
      tester,
      find.descendant(
        of: find.byType(AppConfirmationDialog),
        matching: find.text('Confirm reservations and return to Planner'),
      ),
    );

    expect(repository.proposalDrafts, hasLength(1));
    expect(repository.confirmCalls, 1);
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.planner,
    );
    expect(find.text('Begin focused replan'), findsOneWidget);
  });

  testWidgets('replan editor blocks shell navigation and cancel stays on page',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
    );
    final router = GoRouter(
      initialLocation: '/insights',
      routes: [
        ShellRoute(
          builder: (context, state, child) => Scaffold(
            body: child,
            bottomNavigationBar: TextButton(
              onPressed: () => context.go('/insights'),
              child: const Text('Shell Insights'),
            ),
          ),
          routes: [
            GoRoute(
              path: '/insights',
              builder: (context, state) => const Text('Insights route'),
            ),
            GoRoute(
              path: '/preparation-plans',
              builder: (context, state) => DeadlinePlansPage(
                currentTime: now,
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((_) => AuthController(null)),
          appSurfaceCapabilitiesProvider.overrideWithValue(
            const AppSurfaceCapabilities(
              isLocalDemo: false,
              canUseSyncedHabits: true,
              canUseSyncedExecution: true,
              canUseDeadlinePlanner: true,
            ),
          ),
          profileLocalDateSourceProvider.overrideWithValue(
            const SessionProfileLocalDateSource(
              session: AppSession.authenticated(_berlinProfile),
            ),
          ),
          deadlinePlanRepositoryProvider.overrideWithValue(repository),
          multiExamPlanRepositoryProvider.overrideWithValue(
            _FakeMultiExamPlanRepository(),
          ),
          assignmentSeriesRepositoryProvider.overrideWithValue(
            _FakeAssignmentSeriesRepository(),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    router.go('/preparation-plans');
    await tester.pumpAndSettle();
    await _tapPlanAction(tester, 'Edit plan');
    expect(find.text('Replan remaining preparation'), findsOneWidget);

    await tester.tap(find.text('Shell Insights'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      '/preparation-plans',
    );
    expect(find.text('Preparation plans'), findsOneWidget);
    expect(find.text('Replan remaining preparation'), findsOneWidget);

    await _tap(tester, find.text('Change values'));
    expect(tester.widget<Text>(find.byKey(
        const ValueKey('deadline-editor-heading'))).data, 'Edit plan');

    await _tap(tester, find.widgetWithText(TextButton, 'Cancel'));
    expect(
      router.routeInformationProvider.value.uri.path,
      '/preparation-plans',
    );
    expect(find.text('Preparation plans'), findsOneWidget);
  });

  testWidgets('failed targeted plan read stays account-scoped and retryable',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      targetedError: StateError('other owner'),
    );
    await _pumpPage(
      tester,
      repository: repository,
      page: const DeadlinePlansPage(initialPlanId: deadlinePlanId),
    );

    expect(
      find.text('Requested preparation plan unavailable'),
      findsOneWidget,
    );
    expect(
      find.textContaining('may not belong to the signed-in user'),
      findsOneWidget,
    );
    expect(find.text('Retry requested plan'), findsOneWidget);
  });

  testWidgets('narrow high-text-scale Exam form does not overflow',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository();
    await _pumpPage(
      tester,
      repository: repository,
      size: const Size(320, 700),
      textScaler: const TextScaler.linear(2),
      page: DeadlinePlansPage(
        initialTitle: 'Algorithms exam',
        initialDeadlineAt: DateTime(2026, 7, 18, 18),
        currentTime: now,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('preparation-kind-dialog')), findsNothing);
    await _tap(
      tester,
      find.byKey(const ValueKey('preparation-kind-exam')),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('1 / 3'), findsNothing);
    expect(find.text('New exam'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byKey(const ValueKey('deadline-study-settings')), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Continue').hitTestable(), findsOneWidget);
  });

  testWidgets('narrow high-text-scale replan summary does not overflow',
      (tester) async {
    final repository = _FakeDeadlinePlanRepository(
      feeds: [
        DeadlinePlanFeed(plans: [_plan()]),
      ],
    );
    await _pumpPage(
      tester,
      repository: repository,
      size: const Size(320, 700),
      textScaler: const TextScaler.linear(2),
      page: DeadlinePlansPage(currentTime: now),
    );
    await _tapPlanAction(tester, 'Edit plan');

    expect(tester.takeException(), isNull);
    expect(find.text('Replan remaining preparation'), findsOneWidget);
    expect(repository.proposalDrafts, isEmpty);

    await _tap(tester, find.text('Change values'));
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('deadline-locked-kind')),
      findsOneWidget,
    );
    expect(find.byType(SegmentedButton<DeadlinePlanKind>), findsNothing);
  });
}

const deadlineCalendarEventId = '88888888-8888-4888-8888-888888888888';

Future<void> _completeNewWizard(WidgetTester tester) async {
  if (find.text('Plan preparation').evaluate().isNotEmpty) {
    await _tap(tester, find.text('Plan preparation'));
  }
  await _tap(tester, find.text('Exam'));
  await _tap(tester, find.text('Continue'));
  await _tap(tester, find.byKey(const ValueKey('deadline-estimate-5h')));
  await _tap(tester, find.byKey(const ValueKey('deadline-study-settings')));
  await _tap(tester, find.text('Limits'));
  expect(find.text('0 clear days'), findsWidgets);
  await _tap(tester, find.text('Create preview'));
}

Future<void> _submitExistingWizard(WidgetTester tester) async {
  await _tapPlanAction(tester, 'Edit plan');
  await _tap(tester, find.text('Create preview with these values'));
}

Future<void> _expandPlan(WidgetTester tester) async {
  if (find.textContaining('Finish by').evaluate().isNotEmpty) {
    return;
  }
  final toggle = find.byKey(
    const ValueKey('deadline-toggle-plan-$deadlinePlanId'),
  );
  if (toggle.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      toggle,
      500,
      scrollable: _pageScrollable(),
    );
    await tester.pumpAndSettle();
  }
  if (toggle.evaluate().isNotEmpty) {
    await _tap(tester, toggle);
  }
}

Future<void> _tapPlanAction(WidgetTester tester, String label) async {
  final action = find.text(label);
  if (action.evaluate().isEmpty) {
    await _expandPlan(tester);
  }
  await _tap(tester, action);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  // An expanded tile's center is in its body, not its toggle header.
  final target = tester.widget(finder.first) is ExpansionTile
      ? find.descendant(of: finder.first, matching: find.byType(ListTile)).first
      : finder.first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _inExamReview(Finder finder) => find.descendant(
  of: find.byKey(const ValueKey('deadline-review-sheet')),
  matching: finder,
);

Finder _pageScrollable() => find
    .descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _pumpPage(
  WidgetTester tester, {
  required _FakeDeadlinePlanRepository repository,
  required DeadlinePlansPage page,
  DeadlineCalendarPrefillDataSource? prefillDataSource,
  AppSurfaceCapabilities capabilities = const AppSurfaceCapabilities(
    isLocalDemo: false,
    canUseSyncedHabits: true,
    canUseSyncedExecution: true,
    canUseDeadlinePlanner: true,
  ),
  Size size = const Size(1200, 1800),
  ThemeData? theme,
  TextScaler textScaler = TextScaler.noScaling,
  bool settle = true,
  ProfileLocalDateSource profileDateSource =
      const SessionProfileLocalDateSource(
    session: AppSession.authenticated(_berlinProfile),
  ),
  SnapshotRefreshService? snapshotRefresh,
  AssignmentSeriesRepository? assignmentSeriesRepository,
  Future<ExamPlanHealth?> Function()? healthLoader,
  ExamPlanHealthRepository? examHealthRepository,
  MultiExamPlanRepository? multiExamPlanRepository,
  MultiExamPlanController? multiExamPlanController,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith((_) => AuthController(null)),
        appSurfaceCapabilitiesProvider.overrideWithValue(capabilities),
        profileLocalDateSourceProvider.overrideWithValue(profileDateSource),
        deadlinePlanRepositoryProvider.overrideWithValue(repository),
        multiExamPlanRepositoryProvider.overrideWithValue(
          multiExamPlanRepository ?? _FakeMultiExamPlanRepository(),
        ),
        if (multiExamPlanController != null)
          multiExamPlanControllerProvider.overrideWith(
            (_) => multiExamPlanController,
          ),
        examPlanHealthProvider.overrideWith(
          (ref) => (healthLoader ?? () async => null)(),
        ),
        if (examHealthRepository != null)
          examPlanHealthRepositoryProvider.overrideWithValue(
            examHealthRepository,
          ),
        assignmentSeriesRepositoryProvider.overrideWithValue(
          assignmentSeriesRepository ?? _FakeAssignmentSeriesRepository(),
        ),
        if (snapshotRefresh != null)
          snapshotRefreshServiceProvider.overrideWithValue(snapshotRefresh),
        if (prefillDataSource != null)
          deadlineCalendarPrefillDataSourceProvider.overrideWithValue(
            prefillDataSource,
          ),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        home: Scaffold(body: page),
        theme: theme ?? (captureUiCatalog ? AppTheme.liquidGlass : null),
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
}

ExamPlanHealth _healthProjection() => ExamPlanHealth(
      generatedAt: DateTime.utc(2026, 7, 18, 8),
      timezone: 'UTC',
      localDate: '2026-07-18',
      exams: [
        _healthItem(
          id: '11111111-1111-4111-8111-111111111111',
          title: 'Healthy Exam',
          deadline: DateTime.utc(2026, 7, 30, 18),
          status: ExamPlanHealthStatus.green,
          capacity: 600,
          reasons: const [],
        ),
        _healthItem(
          id: '22222222-2222-4222-8222-222222222222',
          title: 'Plan soon Exam',
          deadline: DateTime.utc(2026, 8, 1, 18),
          status: ExamPlanHealthStatus.yellow,
          capacity: 390,
          reasons: const ['low_session_reserve'],
        ),
        _healthItem(
          id: '33333333-3333-4333-8333-333333333333',
          title: 'Shortfall Exam',
          deadline: DateTime.utc(2026, 8, 2, 18),
          status: ExamPlanHealthStatus.red,
          capacity: 299,
          reasons: const ['capacity_deficit'],
        ),
        ExamPlanHealthItem(
          planId: '44444444-4444-4444-8444-444444444444',
          title: 'Unknown Exam',
          deadlineAt: DateTime.utc(2026, 8, 3, 18),
          localDeadlineDate: '2026-08-03',
          status: ExamPlanHealthStatus.unknown,
          remainingMinutes: 300,
          preferredSessionMinutes: 50,
          sessionsNeeded: 6,
          futureReservedMinutes: 0,
          minutesToSchedule: 300,
          availableReplanCapacityMinutes: null,
          reserveMinutes: null,
          reserveFullSessions: null,
          latestSafeStartOn: null,
          recommendedStartOn: null,
          recommendedStartReason: 'Calendar import is unavailable.',
          reasons: const ['calendar_import_unavailable'],
          missingSources: const ['calendar_import'],
        ),
      ],
    );

ExamPlanHealthItem _healthItem({
  required String id,
  required String title,
  required DateTime deadline,
  required ExamPlanHealthStatus status,
  required int capacity,
  required List<String> reasons,
}) =>
    ExamPlanHealthItem(
      planId: id,
      title: title,
      deadlineAt: deadline,
      localDeadlineDate: deadline.toIso8601String().substring(0, 10),
      status: status,
      remainingMinutes: 300,
      preferredSessionMinutes: 50,
      sessionsNeeded: 6,
      futureReservedMinutes: 0,
      minutesToSchedule: 300,
      availableReplanCapacityMinutes: capacity,
      reserveMinutes: capacity - 300,
      reserveFullSessions: (capacity - 300).clamp(0, 200000) ~/ 50,
      latestSafeStartOn:
          status == ExamPlanHealthStatus.red ? null : '2026-07-27',
      recommendedStartOn:
          status == ExamPlanHealthStatus.red ? null : '2026-07-19',
      recommendedStartReason:
          status == ExamPlanHealthStatus.red ? 'No safe start remains.' : null,
      reasons: reasons,
      missingSources: const [],
    );

ExamPlanHealthPreview _healthPreview() => ExamPlanHealthPreview(
      generatedAt: DateTime.utc(2026, 7, 18, 8),
      timezone: 'UTC',
      localDate: '2026-07-18',
      exam: _healthItem(
        id: '11111111-1111-4111-8111-111111111111',
        title: 'Algorithms exam',
        deadline: DateTime.utc(2026, 7, 25, 15),
        status: ExamPlanHealthStatus.yellow,
        capacity: 390,
        reasons: const ['low_session_reserve'],
      ),
    );

class _FakeExamPlanHealthRepository implements ExamPlanHealthRepository {
  _FakeExamPlanHealthRepository({required this.previewResult});

  final Future<ExamPlanHealthPreview> previewResult;
  final List<ExamPlanHealthPreviewDraft> previewDrafts = [];

  @override
  Future<ExamPlanHealth> getHealth() async => _healthProjection();

  @override
  Future<ExamPlanHealthPreview> preview(
    ExamPlanHealthPreviewDraft draft,
  ) {
    previewDrafts.add(draft);
    return previewResult;
  }
}

class _FakeAssignmentSeriesRepository implements AssignmentSeriesRepository {
  _FakeAssignmentSeriesRepository({
    this.series = const [],
    this.proposalResult,
    this.proposalBuilder,
    List<Object>? proposalErrors,
    List<Object>? confirmResults,
  }) : proposalErrors = [...?proposalErrors],
       confirmResults = [...?confirmResults];

  final List<AssignmentSeries> series;
  final AssignmentSeries? proposalResult;
  final AssignmentSeries Function(AssignmentSeriesProposalDraft)? proposalBuilder;
  final List<Object> proposalErrors;
  final List<Object> confirmResults;
  final List<AssignmentSeriesProposalDraft> proposalDrafts = [];
  final List<String> proposalRequestIds = [];
  final List<String> confirmRequestIds = [];
  int reads = 0;

  @override
  Future<AssignmentSeriesFeed> getSeries() async {
    reads += 1;
    return AssignmentSeriesFeed(series);
  }

  @override
  Future<AssignmentSeries> propose({
    required String requestId,
    required AssignmentSeriesProposalDraft draft,
  }) async {
    proposalDrafts.add(draft);
    proposalRequestIds.add(requestId);
    if (proposalErrors.isNotEmpty) throw proposalErrors.removeAt(0);
    if (proposalBuilder case final build?) return build(draft);
    if (proposalResult case final result?) return result;
    if (series.isNotEmpty) return series.first;
    throw StateError('Missing assignment series proposal result');
  }

  @override
  Future<AssignmentSeries> confirm({
    required String seriesId,
    required String requestId,
    required int expectedRevision,
  }) async {
    confirmRequestIds.add(requestId);
    if (confirmResults.isEmpty) throw UnimplementedError();
    final result = confirmResults.removeAt(0);
    if (result is AssignmentSeries) return result;
    throw result;
  }

  @override
  Future<AssignmentSeries> cancelFuture({
    required String seriesId,
    required String requestId,
    required int expectedRevision,
  }) =>
      throw UnimplementedError();
}

class _RecordingSnapshotRefresh implements SnapshotRefreshService {
  final List<String> taskTargetDates = [];

  @override
  Future<void> refreshDailyAfterUserSignal({String? targetDate}) async {
    if (targetDate != null) taskTargetDates.add(targetDate);
  }
}

DeadlinePlan _plan({String status = 'active', bool pending = false}) =>
    DeadlinePlanResponse.fromJson(
      deadlinePlanEnvelope(status: status, pending: pending),
    ).plan;

DeadlinePlan _twoHourExamPreview() {
  final json = deadlinePlanEnvelope(status: 'draft', pendingTitle: 'Algorithms exam');
  final plan = json['plan'] as Map<String, dynamic>;
  plan['original_estimated_total_minutes'] = 120;
  plan['original_credited_prior_minutes'] = 0;
  json['progress'] = {
    'estimated_total_minutes': 120,
    'credited_prior_minutes': 0,
    'tracked_focus_minutes': 0,
    'accounted_minutes': 0,
    'remaining_minutes': 120,
    'completion_suggested': false,
  };
  final revision = deadlineRevision(
    title: 'Algorithms exam', state: 'proposed', estimatedTotalMinutes: 120,
    creditedPriorMinutes: 0, trackedFocusMinutes: 0, plannedMinutes: 120,
    unscheduledMinutes: 0,
    blocks: [
      for (var index = 0; index < 3; index++)
        {
          ...deadlineBlock(
            id: '22222222-2222-4222-8222-22222222222${index + 2}',
            sequence: index + 1, plannedMinutes: 40),
          'starts_at': '2026-07-${20 + index}T08:00:00Z',
          'ends_at': '2026-07-${20 + index}T08:40:00Z',
          'reserved_ends_at': '2026-07-${20 + index}T08:40:00Z',
          'local_date': '2026-07-${20 + index}',
          'local_end_time': '10:40:00',
        },
    ],
  );
  revision['deadline_at'] = '2026-07-30T08:00:00Z';
  revision['preferred_session_minutes'] = 40;
  revision['buffer_days'] = 0;
  revision['use_calendar_availability'] = false;
  revision.remove('availability_connection_id');
  revision.remove('availability_import_id');
  json['pending_revision'] = revision;
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _planWithKind(
  DeadlinePlanKind kind, {
  int maxDailyMinutes = 120,
}) {
  final json = deadlinePlanEnvelope();
  (json['plan'] as Map<String, dynamic>)['kind'] = kind.code;
  for (final key in ['active_revision', 'pending_revision']) {
    final revision = json[key];
    if (revision is Map<String, dynamic>) {
      revision
        ..['kind'] = kind.code
        ..['max_daily_minutes'] = maxDailyMinutes;
    }
  }
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _planWithIdentity({
  required String id,
  required String title,
  String status = 'active',
  DeadlinePlanKind kind = DeadlinePlanKind.exam,
}) {
  final json = deadlinePlanEnvelope(status: status, activeTitle: title);
  final record = json['plan'] as Map<String, dynamic>;
  record
    ..['id'] = id
    ..['kind'] = kind.code;
  if (record.containsKey('managed_task_id')) {
    record['managed_task_id'] = id;
  }
  for (final key in ['active_revision', 'pending_revision']) {
    final revision = json[key];
    if (revision is Map<String, dynamic>) {
      revision
        ..['plan_id'] = id
        ..['kind'] = kind.code;
    }
  }
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _planWithDeadline(String deadlineAt) {
  final json = deadlinePlanEnvelope();
  final revision = json['active_revision'] as Map<String, dynamic>;
  revision['deadline_at'] = deadlineAt;
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _missedPlan() {
  final json = deadlinePlanEnvelope();
  final revision = json['active_revision'] as Map<String, dynamic>;
  revision['blocks'] = [deadlineBlock(state: 'missed')];
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _pendingPlanWithMissedActiveBlock() {
  final json = deadlinePlanEnvelope(pending: true);
  final revision = json['active_revision'] as Map<String, dynamic>;
  revision['blocks'] = [deadlineBlock(state: 'missed')];
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _learnedPendingPlan({bool fellBackToSetup = false}) {
  final json = deadlinePlanEnvelope(pending: true);
  final revision = json['pending_revision'] as Map<String, dynamic>;
  revision['timing_preference'] = {
    'source': 'learned_personal_pattern',
    'window': '09-13',
    'evidence_count': 24,
    'evidence_starts_on': '2026-06-01',
    'evidence_ends_on': '2026-07-20',
    'evidence_fingerprint': List.filled(64, 'b').join(),
    'fell_back_to_setup': fellBackToSetup,
    'warning': null,
  };
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _planWithEightBlocks() {
  final json = deadlinePlanEnvelope();
  final plan = json['plan'] as Map<String, dynamic>;
  plan
    ..['original_estimated_total_minutes'] = 500
    ..['original_credited_prior_minutes'] = 50;
  final revision = json['active_revision'] as Map<String, dynamic>;
  revision
    ..['estimated_total_minutes'] = 500
    ..['credited_prior_minutes'] = 50
    ..['tracked_focus_minutes_at_proposal'] = 50
    ..['remaining_minutes_at_proposal'] = 400
    ..['planned_minutes'] = 400
    ..['unscheduled_minutes'] = 0
    ..['blocks'] = [
      for (var sequence = 1; sequence <= 8; sequence++)
        deadlineBlock(
          id: '${sequence.toString().padLeft(8, '0')}-0000-4000-8000-${sequence.toString().padLeft(12, '0')}',
          sequence: sequence,
        ),
    ];
  final progress = json['progress'] as Map<String, dynamic>;
  progress
    ..['estimated_total_minutes'] = 500
    ..['credited_prior_minutes'] = 50
    ..['tracked_focus_minutes'] = 50
    ..['accounted_minutes'] = 100
    ..['remaining_minutes'] = 400;
  return DeadlinePlanResponse.fromJson(json).plan;
}

DeadlinePlan _calendarPlan(DeadlinePlanSourceStatus status) {
  final json = deadlinePlanEnvelope();
  final revision = json['active_revision'] as Map<String, dynamic>;
  revision
    ..['source_kind'] = 'calendar_event'
    ..['source_calendar_event_id'] = deadlineCalendarEventId
    ..['source_calendar_event_fingerprint'] = deadlineFingerprint
    ..['source_status'] = status.code;
  return DeadlinePlanResponse.fromJson(json).plan;
}

AppException _conflict(String detail) {
  return AppException(
    'Network request failed',
    cause: ApiFailure(
      kind: ApiFailureKind.response,
      statusCode: 409,
      responseData: {'detail': detail},
    ),
  );
}

class _FakeDeadlinePlanRepository implements DeadlinePlanRepository {
  _FakeDeadlinePlanRepository({
    this.useProposedIdentity = false,
    List<DeadlinePlanFeed>? feeds,
    List<DeadlinePlan>? proposalResults,
    List<Object>? proposalErrors,
    this.confirmResult,
    this.confirmError,
    this.completeError,
    this.targetedPlan,
    this.targetedError,
    this.feedError,
  })  : feeds = feeds ?? [DeadlinePlanFeed(plans: const [])],
        proposalResults = [...?proposalResults],
        proposalErrors = [...?proposalErrors];

  final List<DeadlinePlanFeed> feeds;
  final bool useProposedIdentity;
  final List<DeadlinePlan> proposalResults;
  final List<Object> proposalErrors;
  final DeadlinePlan? confirmResult;
  final Object? confirmError;
  final Object? completeError;
  final DeadlinePlan? targetedPlan;
  final Object? targetedError;
  final Object? feedError;
  Future<DeadlinePlanFeed>? nextFeed;
  final List<DeadlinePlanProposalDraft> proposalDrafts = [];
  final List<String> proposalRequestIds = [];
  int feedCalls = 0;
  int confirmCalls = 0;
  int cancelCalls = 0;
  final List<int> confirmRevisions = [];
  final List<int> cancelRevisions = [];
  int getPlanCalls = 0;

  @override
  Future<PreparationWorkload> getWorkload() async => _workload();

  @override
  Future<PreparationWorkloadDetail> getWorkloadDetail(String localDate) async {
    return PreparationWorkloadDetail.fromJson(
      preparationWorkloadDetailEnvelope(),
    );
  }

  @override
  Future<DeadlinePlanFeed> getPlans() async {
    if (nextFeed case final pending?) {
      nextFeed = null;
      return pending;
    }
    if (feedError case final error?) throw error;
    final index = feedCalls.clamp(0, feeds.length - 1);
    feedCalls++;
    return feeds[index];
  }

  @override
  Future<DeadlinePlan> getPlan(String planId) async {
    getPlanCalls++;
    if (targetedError case final error?) throw error;
    return targetedPlan ?? (throw StateError('Missing targeted plan'));
  }

  @override
  Future<DeadlinePlan> propose({
    required String requestId,
    required DeadlinePlanProposalDraft draft,
  }) async {
    proposalRequestIds.add(requestId);
    proposalDrafts.add(draft);
    if (proposalErrors.isNotEmpty) throw proposalErrors.removeAt(0);
    if (proposalResults.isNotEmpty) return proposalResults.removeAt(0);
    if (useProposedIdentity) return _planWithIdentity(id: draft.planId, title: draft.title, status: 'draft');
    return _plan(status: 'draft');
  }

  @override
  Future<DeadlinePlan> confirm({
    required String planId,
    required String requestId,
    required int expectedRevision,
  }) async {
    confirmCalls++;
    confirmRevisions.add(expectedRevision);
    if (confirmError case final error?) throw error;
    return confirmResult ?? _plan();
  }

  @override
  Future<DeadlinePlan> complete({
    required String planId,
    required String requestId,
    required int expectedRevision,
  }) async {
    if (completeError case final error?) throw error;
    return _plan(status: 'completed');
  }

  @override
  Future<DeadlinePlan> cancel({
    required String planId,
    required String requestId,
    required int expectedRevision,
  }) async {
    cancelCalls++;
    cancelRevisions.add(expectedRevision);
    return _plan(status: 'cancelled');
  }
}

PreparationWorkload _workload({int? budget = 120}) => PreparationWorkload(
      generatedAt: DateTime.parse('2026-07-18T08:00:00Z'),
      timezone: 'Europe/Berlin',
      dailyPreparationBudgetMinutes: budget,
      days: [
        for (var day = 0; day < 7; day++)
          PreparationWorkloadDay(
            localDate: DateTime(2026, 7, 18 + day),
            reservedPreparationMinutes: day == 0 ? 50 : 0,
            remainingBudgetMinutes:
                budget == null ? null : budget - (day == 0 ? 50 : 0),
            overBudgetMinutes: 0,
            activePlanCount: day == 0 ? 1 : 0,
            fixedCommitmentMinutes: day == 0 ? 90 : 0,
          ),
      ],
    );

class _FakeMultiExamPlanRepository implements MultiExamPlanRepository {
  _FakeMultiExamPlanRepository({this.feed, this.balance});

  final MultiExamPlanFeed? feed;
  final MultiExamPlanBatch? balance;
  final List<String> detailIds = [];

  @override
  Future<MultiExamPlanFeed> getBalances() async =>
      feed ?? MultiExamPlanFeed(balances: const []);

  @override
  Future<MultiExamPlanBatch> getBalance(String balanceId) async {
    detailIds.add(balanceId);
    return balance ?? (throw StateError('Missing Exam balance'));
  }

  @override
  Future<MultiExamPlanProposalResult> propose({
    required String requestId,
    required MultiExamPlanProposalDraft draft,
  }) async =>
      MultiExamPlanNoChange(targetPlanId: draft.targetPlanId);

  @override
  Future<MultiExamPlanBatch> confirm({
    required String balanceId,
    required String requestId,
    required int expectedRevision,
  }) async =>
      balance ?? (throw StateError('Missing Exam balance'));

  @override
  Future<MultiExamPlanBatch> cancel({
    required String balanceId,
    required String requestId,
    required int expectedRevision,
  }) async =>
      balance ?? (throw StateError('Missing Exam balance'));
}

class _RacingMultiExamPlanRepository implements MultiExamPlanRepository {
  _RacingMultiExamPlanRepository({required this.feed});

  final MultiExamPlanFeed feed;
  final Map<String, Completer<MultiExamPlanBatch>> _details = {};
  final List<String> requestedDetailIds = [];

  void complete(String id, MultiExamPlanBatch balance) {
    (_details[id] ??= Completer<MultiExamPlanBatch>()).complete(balance);
  }

  void completeError(String id, Object error) {
    (_details[id] ??= Completer<MultiExamPlanBatch>()).completeError(error);
  }

  @override
  Future<MultiExamPlanFeed> getBalances() async => feed;

  @override
  Future<MultiExamPlanBatch> getBalance(String balanceId) {
    requestedDetailIds.add(balanceId);
    return (_details[balanceId] ??= Completer<MultiExamPlanBatch>()).future;
  }

  @override
  Future<MultiExamPlanProposalResult> propose({
    required String requestId,
    required MultiExamPlanProposalDraft draft,
  }) =>
      throw UnimplementedError();

  @override
  Future<MultiExamPlanBatch> confirm({
    required String balanceId,
    required String requestId,
    required int expectedRevision,
  }) =>
      throw UnimplementedError();

  @override
  Future<MultiExamPlanBatch> cancel({
    required String balanceId,
    required String requestId,
    required int expectedRevision,
  }) =>
      throw UnimplementedError();
}

class _FakeCalendarPrefillDataSource
    implements DeadlineCalendarPrefillDataSource {
  _FakeCalendarPrefillDataSource({
    required this.result,
    this.errorsRemaining = 0,
    this.completer,
  });

  final DeadlineCalendarPrefill result;
  int errorsRemaining;
  final Completer<DeadlineCalendarPrefill>? completer;
  int calls = 0;

  @override
  Future<DeadlineCalendarPrefill> getEvent(String eventId) async {
    calls++;
    if (errorsRemaining > 0) {
      errorsRemaining--;
      throw StateError('prefill unavailable');
    }
    return completer?.future ?? result;
  }
}
