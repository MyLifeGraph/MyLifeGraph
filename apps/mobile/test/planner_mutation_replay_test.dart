import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/core/network/api_client.dart';
import 'package:my_life_graph/features/planner/application/planner_controller.dart';
import 'package:my_life_graph/features/planner/data/planner_api_data_source.dart';
import 'package:my_life_graph/features/planner/domain/planner.dart';

import 'support/planner_fixtures.dart';

void main() {
  final plan = plannerActionPlanFromResponse(plannerActionPlanEnvelope());
  final commitment = plannerCommitmentFromResponse(plannerCommitmentEnvelope());
  final draft = PlannerCommitmentDraft(
    title: 'Math',
    location: null,
    recurrence: 'one_off',
    startsAt: DateTime.utc(2026, 7, 22, 10),
    endsAt: DateTime.utc(2026, 7, 22, 11),
    weekday: null,
    localStartsAt: null,
    localEndsAt: null,
  );
  for (final (kind, operation, path, send)
      in <
        (
          PlannerPendingKind,
          PlannerOperation,
          String,
          Future<bool> Function(PlannerController),
        )
      >[
        (
          PlannerPendingKind.confirm,
          PlannerOperation.confirming,
          'POST action-plans/${plan.id}/confirm',
          (c) => c.confirm(plan),
        ),
        (
          PlannerPendingKind.cancel,
          PlannerOperation.cancelling,
          'POST action-plans/${plan.id}/cancel',
          (c) => c.cancelPlan(plan),
        ),
        (
          PlannerPendingKind.commitmentCreate,
          PlannerOperation.savingCommitment,
          'POST commitments',
          (c) => c.createCommitment(draft),
        ),
        (
          PlannerPendingKind.commitmentUpdate,
          PlannerOperation.savingCommitment,
          'PATCH commitments/${commitment.id}',
          (c) => c.updateCommitment(commitment, draft),
        ),
        (
          PlannerPendingKind.commitmentArchive,
          PlannerOperation.archiving,
          'POST commitments/${commitment.id}/archive',
          (c) => c.archiveCommitment(commitment),
        ),
        (
          PlannerPendingKind.preferences,
          PlannerOperation.savingPreferences,
          'PATCH preferences',
          (c) => c.updateCalendarPreference(true),
        ),
      ]) {
    test('${kind.name} retries the same write, then only reloads', () async {
      final writes = <(String, String)>[];
      var failReload = false;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (req, handler) {
            void unavailable() => handler.reject(
              DioException(
                requestOptions: req,
                type: DioExceptionType.badResponse,
                response: Response<void>(requestOptions: req, statusCode: 503),
              ),
            );
            if (req.path == '/v1/planner/overview') {
              if (failReload) return unavailable();
              return handler.resolve(
                Response(
                  requestOptions: req,
                  statusCode: 200,
                  data: plannerOverviewEnvelope(),
                ),
              );
            }
            writes.add((
              '${req.method} ${req.path.substring('/v1/planner/'.length)}',
              jsonEncode(req.data),
            ));
            if (writes.length == 1) return unavailable();
            final result = switch (kind) {
              PlannerPendingKind.confirm ||
              PlannerPendingKind.cancel => plannerActionPlanEnvelope(),
              PlannerPendingKind.preferences => plannerPreferencesEnvelope(),
              _ => plannerCommitmentEnvelope(),
            };
            handler.resolve(
              Response(requestOptions: req, statusCode: 200, data: result),
            );
          },
        ),
      );
      final controller = PlannerController(
        api: PlannerApiDataSource(ApiClient(dio)),
        accessTokenProvider: () => 'test',
        canUseSyncedPlanner: true,
        isBackendConfigured: true,
      );
      addTearDown(controller.dispose);
      await controller.load();
      final first = send(controller);
      expect(controller.state.operation, operation);
      expect(await first, isFalse);
      final pending = controller.state.pendingMutation!;
      expect(pending.kind, kind);
      expect(writes.single.$1, path);
      expect(jsonDecode(writes.single.$2)['request_id'], pending.requestId);
      expect(controller.state.canMutate, isFalse);
      failReload = true;
      expect((await controller.retryExact())!.succeeded, isTrue);
      expect(controller.state.mutationOutcome!.committed, isTrue);
      expect(
        controller.state.projectionStatus,
        PlannerProjectionStatus.staleAfterMutation,
      );
      expect(controller.state.requiresExactRetry, isFalse);
      expect(await controller.retryExact(), isNull);
      failReload = false;
      await controller.load();
      expect(controller.state.canMutate, isTrue);
      expect(writes, [writes.first, writes.first]);
    });
  }
}
