import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../composition/auth_providers.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_visual_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';

class AccountDeletionRecoveryPage extends ConsumerStatefulWidget {
  const AccountDeletionRecoveryPage({super.key});

  @override
  ConsumerState<AccountDeletionRecoveryPage> createState() =>
      _AccountDeletionRecoveryPageState();
}

class _AccountDeletionRecoveryPageState
    extends ConsumerState<AccountDeletionRecoveryPage> {
  bool _busy = false;
  String? _message;

  @override
  Widget build(BuildContext context) {
    final recovery =
        ref.watch(authControllerProvider).valueOrNull?.deletionRecovery;
    final durable = recovery?.journalDurable == true;
    final completed = recovery?.isCompleted == true;
    return Scaffold(
      body: AppPage(
        title: 'Account deletion',
        compactHeader: true,
        maxWidth: 560,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      completed
                          ? AppIcons.checkCircleOutline
                          : durable
                          ? AppIcons.hourglass
                          : AppIcons.warningAmberOutlined,
                      color: completed
                          ? context.visualTokens.success
                          : durable
                          ? context.visualTokens.brand
                          : context.visualTokens.attention,
                      size: 22,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          completed
                              ? 'Deletion completed'
                              : durable
                              ? 'Deletion safely recorded'
                              : 'Deletion needs another retry',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  completed
                      ? 'Your synced account data has been deleted. Finish signing out on this device.'
                      : durable
                      ? 'Your deletion request has been durably recorded. The server will keep retrying until the account is removed.'
                      : 'Retry the same request saved on this device while signed in. Do not start a second deletion request.',
                ),
                if (_message != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Semantics(liveRegion: true, child: Text(_message!)),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : durable
                      ? _finishSignOut
                      : _retry,
                  child: Text(
                    _busy
                        ? 'Working…'
                        : durable
                        ? 'Finish sign-out'
                        : 'Retry deletion',
                  ),
                ),
                if (!durable) ...[
                  const Divider(height: AppSpacing.xl),
                  Text(
                    'This device keeps the request. Sign in to the same account to retry later.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextButton(
                    onPressed: _busy ? null : _signOutForLater,
                    child: const Text(
                      'Sign out and retry later',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _retry() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final recovery = await ref
          .read(authControllerProvider.notifier)
          .retryAccountDeletion();
      if (!mounted) return;
      if (recovery?.journalDurable == true) {
        setState(() {
          _message = recovery?.isCompleted == true
              ? 'Deletion completed. Finish sign-out.'
              : 'Deletion is durably recorded. Finish sign-out while the server completes it.';
        });
      } else {
        setState(() {
          _message =
              'The recovery journal is not confirmed yet. The same request remains ready to retry.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _message =
              'Retry failed. The same request remains saved on this device.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishSignOut() async {
    setState(() => _busy = true);
    ref.read(authNoticeProvider.notifier).state = const AuthNotice(
      'Account deletion is safely recorded. The server will finish any remaining cleanup.',
    );
    try {
      await ref.read(authControllerProvider.notifier).finalizeDeletedAccount();
    } catch (_) {
      if (mounted) {
        setState(() {
          _message = 'Local sign-out could not be confirmed. Try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOutForLater() async {
    setState(() => _busy = true);
    ref.read(authNoticeProvider.notifier).state = const AuthNotice(
      'Deletion is not yet durably confirmed. Sign in to the same account to retry it.',
      isError: true,
    );
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not sign out. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
