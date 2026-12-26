import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../../../core/widgets/app_menu_icon.dart';
import 'package:my_life_graph/composition/auth_providers.dart';
import 'journey_feedback.dart';

class PilotParticipationPage extends ConsumerStatefulWidget {
  const PilotParticipationPage({super.key});

  @override
  ConsumerState<PilotParticipationPage> createState() =>
      _PilotParticipationPageState();
}

class _PilotParticipationPageState
    extends ConsumerState<PilotParticipationPage> {
  bool _confirmed = false;
  bool _submitting = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final session = ref.watch(authControllerProvider).valueOrNull;
    final canSubmit = _confirmed &&
        !_submitting &&
        session != null &&
        !session.isGuestSession;
    return PopScope(
      canPop: !config.requiresPilotParticipation && !_submitting,
      child: Scaffold(
        body: AppPage(
          title: 'Pilot confirmation',
          compactHeader: true,
          subtitle: config.requiresPilotParticipation
              ? 'Required before Setup or synced product access.'
              : 'Optional. You can use the app without this confirmation.',
          showBackForFallback: !config.requiresPilotParticipation,
          backFallback: config.requiresPilotParticipation
              ? null
              : AppRoutes.dashboard,
          maxWidth: 560,
          children: [
            AppSurface(
              variant: AppSurfaceVariant.subtle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Adult-only evaluation',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Your account may store real mood, sleep, stress, study, planning, calendar, reflection, and Coach data.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Project and incident contact',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  SelectableText(config.pilotContactEmail),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    enabled: !_submitting,
                    onTap: _submitting
                        ? null
                        : () => context.push(AppRoutes.pilotPrivacyNotice),
                    contentPadding: EdgeInsets.zero,
                    leading: const AppMenuIcon(AppIcons.shieldCheck),
                    title: const Text('Read pilot privacy notice'),
                    trailing: const AppMenuIcon.end(),
                  ),
                  const Divider(height: AppSpacing.lg),
                  CheckboxListTile(
                    value: _confirmed,
                    onChanged: _submitting
                        ? null
                        : (value) {
                            setState(() {
                              _confirmed = value ?? false;
                              _error = null;
                            });
                          },
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('I confirm that I am 18 or older'),
                    subtitle: const Text(
                      'Only the current notice version and acceptance time are saved. No birth date is collected.',
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) JourneyNotice(message: _error!),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: canSubmit ? _accept : null,
                icon: _submitting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(AppIcons.check),
                label: Text(
                  config.requiresPilotParticipation
                      ? 'Continue to MyLifeGraph'
                      : 'Save confirmation',
                ),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: _submitting ? null : _signOut,
                icon: const Icon(AppIcons.logoutOutlined),
                label: const Text('Sign out'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _accept() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .acceptCurrentPilotParticipation();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = ref.read(appConfigProvider).requiresPilotParticipation
            ? 'Your confirmation could not be recorded. Your account remains blocked from Setup and saved product data. Try again unchanged or sign out.'
            : 'Your confirmation could not be recorded. You can keep using the app and try again later.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _signOut() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Sign-out could not be confirmed. Close and reopen the app.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
