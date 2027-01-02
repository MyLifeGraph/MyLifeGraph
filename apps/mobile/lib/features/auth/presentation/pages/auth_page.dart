import 'package:flutter/material.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/tab_preview.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/widgets/app_brand_mark.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../application/desktop_auth_links.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_captcha.dart';
import '../captcha/auth_captcha_challenge.dart';
import 'package:my_life_graph/composition/auth_providers.dart';

import 'journey.dart';
import 'journey_feedback.dart';

enum _Access { welcome, signIn, register, inbox }

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  _Access _access = _Access.welcome;
  bool get _registrationMode => _access == _Access.register;
  void _open(_Access next) {
    if (!(_access == _Access.signIn && next == _Access.register ||
        _access == _Access.register && next == _Access.signIn)) {
      FocusScope.of(context).unfocus();
    }
    setState(() {
      _access = next;
      _accountHelpMessage = null;
    });
  }

  bool _submitting = false;
  bool _initialRead = true;
  String? _accountHelpMessage;
  bool _accountHelpFailed = false;
  bool _adultPilotConfirmed = false;
  DesktopAuthLinks? _links;

  @override
  void dispose() {
    _links?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    if (!authState.isLoading && authState.asData?.value == null) {
      _initialRead = false;
    }
    if (_initialRead) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBrandMark(size: 64),
              SizedBox(height: AppSpacing.md),
              SizedBox(width: 96, child: TabProgress()),
            ],
          ),
        ),
      );
    }
    final config = ref.watch(appConfigProvider);
    final authNotice = ref.watch(authNoticeProvider);
    _links = ref.watch(authRepositoryProvider)?.desktopLinks;
    final isBusy = _submitting || authState.isLoading;
    final profileUnavailable =
        authState.error is MissingProfileInvariantException;
    final authErrorMessage = switch (authState.error) {
      AuthConfigurationException() =>
        config.isHostedEnvironment
            ? 'Synced sign-in is unavailable right now. Try again later.'
            : 'Synced sign-in is unavailable right now. Continue as guest or try again later.',
      MissingProfileInvariantException() =>
        'Your sign-in succeeded, but this synced account could not be opened. No account data was changed. Sign out, then try again. If it continues, the account needs repair.',
      _ =>
        'Authentication failed. Check your details and connection, then try again.',
    };

    final welcome = _access == _Access.welcome;
    final inbox = _access == _Access.inbox;
    void back() => _open(inbox ? _Access.register : _Access.welcome);
    final showEmail = !welcome && !inbox;
    final help = _accountHelpMessage;
    final form = PopScope(
      canPop: welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isBusy && !welcome) back();
      },
      child: Scaffold(
        body: JourneyFrame(
          key: ValueKey(
            welcome
                ? 'welcome'
                : inbox
                ? 'inbox'
                : 'email',
          ),
          back: welcome || isBusy ? null : back,
          title: switch (_access) {
            _Access.welcome => 'Welcome to\nMyLifeGraph',
            _Access.signIn => 'Welcome\nback',
            _Access.register => 'Create your\naccount',
            _Access.inbox => 'Check your inbox',
          },
          alternateTitle: showEmail
              ? (_registrationMode ? 'Welcome\nback' : 'Create your\naccount')
              : null,
          compact: showEmail,
          phase: welcome
              ? .23
              : inbox
              ? .36
              : .31,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (authNotice != null) ...[
                const SizedBox(height: AppSpacing.md),
                JourneyNotice(
                  message: authNotice.message,
                  isError: authNotice.isError,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () =>
                        ref.read(authNoticeProvider.notifier).state = null,
                    child: const Text('Dismiss'),
                  ),
                ),
              ],

              if (authNotice != null) const SizedBox(height: 12),
              if (showEmail) ...[
                _ModeTabs(
                  registrationMode: _registrationMode,
                  onChanged: isBusy
                      ? null
                      : (v) => _open(v ? _Access.register : _Access.signIn),
                ),
                const SizedBox(height: 24),
              ],
              if (config.requiresPilotParticipation && !inbox) ...[
                _PilotPreSignupNotice(
                  contactEmail: config.pilotContactEmail,
                  confirmed: _adultPilotConfirmed,
                  onChanged: isBusy
                      ? null
                      : (value) {
                          setState(() => _adultPilotConfirmed = value ?? false);
                        },
                  onOpenNotice: isBusy
                      ? null
                      : () => context.push(AppRoutes.pilotPrivacyNotice),
                ),
              ],

              if (config.requiresPilotParticipation && !inbox)
                const SizedBox(height: 16),
              if (welcome &&
                  const bool.fromEnvironment('MYLIFEGRAPH_WINDOWS') &&
                  config.useMockData) ...[
                _GuestAction(onTap: isBusy ? null : _continueAsGuest),
              ] else if (welcome) ...[
                JourneyButton(
                  'Continue with Google',
                  leading: CustomPaint(
                    size: const Size(21, 21),
                    painter: _GoogleLogoPainter(),
                  ),
                  onPressed: isBusy ? null : _signInWithGoogle,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: AppLiquidGlass.violetOf(context)
                      ? ButtonStyle(
                          shape: const WidgetStatePropertyAll(StadiumBorder()),
                          side: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.focused)
                                ? null
                                : BorderSide.none,
                          ),
                          backgroundBuilder: AppLiquidGlass.control,
                        )
                      : null,
                  onPressed: isBusy ? null : () => _open(_Access.register),
                  icon: const Icon(AppIcons.markEmailUnreadOutlined, size: 19),
                  label: const Text(
                    'Continue with email',
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Already have an account?',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    TextButton(
                      onPressed: isBusy ? null : () => _open(_Access.signIn),
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
                if (!config.isHostedEnvironment) ...[
                  const Divider(height: 24, indent: 24, endIndent: 24),
                  _GuestAction(onTap: isBusy ? null : _continueAsGuest),
                ],
              ] else if (inbox) ...[
                Text(
                  'Check your email to confirm registration. Open the link sent to ${_emailController.text.trim()} and sign in.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                JourneyButton(
                  'Sign in',
                  onPressed: isBusy ? null : () => _open(_Access.signIn),
                ),
              ] else ...[
                _AuthForm(
                  enabled: !isBusy,
                  registrationMode: _registrationMode,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  onSubmit: isBusy ? null : _submitEmail,
                ),
              ],
              if (authState.hasError) ...[
                const SizedBox(height: AppSpacing.md),
                JourneyNotice(message: authErrorMessage),
                if (profileUnavailable)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: isBusy ? null : _signOutUnavailableAccount,
                      child: const Text('Sign out'),
                    ),
                  ),
              ],

              if (!welcome) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: isBusy
                      ? null
                      : _registrationMode || inbox
                      ? _resendSignupConfirmation
                      : _requestPasswordReset,
                  child: JourneyLabel(
                    alternate: _registrationMode || inbox
                        ? 'Forgot password?'
                        : 'Resend confirmation email',
                    label: _registrationMode || inbox
                        ? 'Resend confirmation email'
                        : 'Forgot password?',
                  ),
                ),
              ],
              if (help != null) ...[
                const SizedBox(height: 8),
                JourneyNotice(message: help, isError: _accountHelpFailed),
              ],
              if (config.isHostedEnvironment &&
                  !config.requiresPilotParticipation &&
                  !inbox) ...[
                const Divider(height: 28),
                TextButton(
                  onPressed: isBusy
                      ? null
                      : () => context.push(AppRoutes.pilotPrivacyNotice),
                  child: const Text('Read pilot privacy notice'),
                ),
              ],
              if (isBusy) ...[
                const SizedBox(height: AppSpacing.lg),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
    final links = _links;
    if (links == null) return form;
    return ValueListenableBuilder<DesktopAuthStep?>(
      valueListenable: links,
      child: form,
      builder: (_, step, child) => step == null
          ? child!
          : _DesktopSignIn(step: step, cancel: links.cancel),
    );
  }

  Future<void> _submitEmail() async {
    _clearAuthNotice();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (_submitting) return;
    if (email.isEmpty || password.length < 6) {
      _showMessage('Enter an email and a password with at least 6 characters.');
      return;
    }
    if (_registrationMode &&
        ref.read(appConfigProvider).requiresPilotParticipation &&
        !_adultPilotConfirmed) {
      _showMessage(
        'Confirm that you are 18 or older before creating an account.',
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final captchaToken = await ref
          .read(authCaptchaChallengeProvider)
          .acquire(
            context,
            action: _registrationMode
                ? AuthCaptchaAction.signUp
                : AuthCaptchaAction.signIn,
          );
      if (!mounted) return;
      if (_registrationMode) {
        final created = await ref
            .read(authControllerProvider.notifier)
            .registerWithEmail(
              email: email,
              password: password,
              confirmed18OrOlder: _adultPilotConfirmed,
              captchaToken: captchaToken,
            );
        if (!created && mounted) {
          final registrationState = ref.read(authControllerProvider);
          if (registrationState.hasError) {
            return;
          }
          _open(_Access.inbox);
        }
      } else {
        await ref
            .read(authControllerProvider.notifier)
            .signInWithEmail(
              email: email,
              password: password,
              captchaToken: captchaToken,
            );
      }
    } on AuthCaptchaException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _signOutUnavailableAccount() async {
    setState(() => _submitting = true);
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _accountHelpFailed = true;
        _accountHelpMessage =
            'Sign-out could not be confirmed. Close and reopen the app before trying again.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _continueAsGuest() async {
    _clearAuthNotice();
    await ref.read(authControllerProvider.notifier).continueAsGuest();
  }

  Future<void> _signInWithGoogle() async {
    _clearAuthNotice();
    if (ref.read(appConfigProvider).requiresPilotParticipation &&
        !_adultPilotConfirmed) {
      _showMessage(
        'Confirm that you are 18 or older before continuing with Google.',
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signInWithGoogle(confirmed18OrOlder: _adultPilotConfirmed);
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Google sign-in could not start. Check your connection and try again, or use email sign-in.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _requestPasswordReset() async {
    _clearAuthNotice();
    final email = _emailController.text.trim();
    if (!_looksLikeEmail(email)) {
      setState(() {
        _accountHelpFailed = true;
        _accountHelpMessage = 'Enter your account email first.';
      });
      return;
    }
    await _runAccountHelp(
      () async {
        final captchaToken = await ref
            .read(authCaptchaChallengeProvider)
            .acquire(context, action: AuthCaptchaAction.passwordReset);
        if (!mounted) return;
        await ref
            .read(authControllerProvider.notifier)
            .requestPasswordReset(email: email, captchaToken: captchaToken);
      },
      success:
          'If that account exists, a password-reset link has been sent. Open it on this device to choose a new password.',
      failure:
          'The password-reset email could not be requested. Check your connection and try again.',
    );
  }

  Future<void> _resendSignupConfirmation() async {
    _clearAuthNotice();
    final email = _emailController.text.trim();
    if (!_looksLikeEmail(email)) {
      setState(() {
        _accountHelpFailed = true;
        _accountHelpMessage = 'Enter the registration email first.';
      });
      return;
    }
    await _runAccountHelp(
      () async {
        final captchaToken = await ref
            .read(authCaptchaChallengeProvider)
            .acquire(context, action: AuthCaptchaAction.signupResend);
        if (!mounted) return;
        await ref
            .read(authControllerProvider.notifier)
            .resendSignupConfirmation(email: email, captchaToken: captchaToken);
      },
      success: 'If confirmation is still pending, a new email has been sent.',
      failure:
          'The confirmation email could not be resent. Check your connection and try again.',
    );
  }

  Future<void> _runAccountHelp(
    Future<void> Function() operation, {
    required String success,
    required String failure,
  }) async {
    setState(() {
      _submitting = true;
      _accountHelpMessage = null;
    });
    try {
      await operation();
      if (mounted) {
        setState(() {
          _accountHelpFailed = false;
          _accountHelpMessage = success;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _accountHelpFailed = true;
          _accountHelpMessage = failure;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  bool _looksLikeEmail(String value) {
    final at = value.indexOf('@');
    return at > 0 && at < value.length - 1;
  }

  void _clearAuthNotice() {
    ref.read(authNoticeProvider.notifier).state = null;
  }

  void _showMessage(String message) {
    showJourneyMessage(context, message);
  }
}

class _DesktopSignIn extends StatelessWidget {
  const _DesktopSignIn({required this.step, required this.cancel});

  final DesktopAuthStep step;
  final VoidCallback cancel;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (step) {
      DesktopAuthStep.browser => (
        'Continue in your browser',
        'Finish signing in with Google, then return to MyLifeGraph.',
      ),
      DesktopAuthStep.confirmation => (
        'Check your inbox',
        'Keep this window open and open the confirmation link on this PC within 3 minutes.',
      ),
      DesktopAuthStep.recovery => (
        'Check your inbox',
        'If your account exists, open the reset link on this PC within 3 minutes. Keep this window open.',
      ),
      DesktopAuthStep.exchanging => (
        'Finishing sign-in',
        'Keep this window open while we check your account.',
      ),
      DesktopAuthStep.expired => (
        'Sign-in timed out',
        'Start again to get a new link.',
      ),
      DesktopAuthStep.failed => (
        'Sign-in failed',
        'Check your connection and start again.',
      ),
    };
    final failed =
        step == DesktopAuthStep.expired || step == DesktopAuthStep.failed;
    return Scaffold(
      body: JourneyFrame(
        title: title,
        phase: .36,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            JourneyNotice(message: message, isError: failed),
            const SizedBox(height: AppSpacing.lg),
            if (step == DesktopAuthStep.exchanging)
              const LinearProgressIndicator()
            else
              OutlinedButton(
                onPressed: cancel,
                child: Text(failed ? 'Back' : 'Cancel sign-in'),
              ),
          ],
        ),
      ),
    );
  }
}

class _PilotPreSignupNotice extends StatelessWidget {
  const _PilotPreSignupNotice({
    required this.contactEmail,
    required this.confirmed,
    required this.onChanged,
    required this.onOpenNotice,
  });

  final String contactEmail;
  final bool confirmed;
  final ValueChanged<bool?>? onChanged;
  final VoidCallback? onOpenNotice;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      key: const ValueKey('pilot-pre-signup-notice'),
      variant: AppSurfaceVariant.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Adult pilot and privacy notice',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'This evaluation is for adults. A synced account may store real mood, sleep, stress, study, planning, calendar, reflection, and Coach data. Project and incident contact: $contactEmail.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onOpenNotice,
              child: const Text('Read pilot privacy notice'),
            ),
          ),
          CheckboxListTile(
            value: confirmed,
            onChanged: onChanged,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('I confirm that I am 18 or older'),
            subtitle: const Text(
              'Saves notice version and acceptance time after sign-in, not your birth date.',
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.registrationMode, required this.onChanged});

  final bool registrationMode;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AppLiquidGlass.binaryPicker(
      context,
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('Sign in')),
          ButtonSegment(value: true, label: Text('Create account')),
        ],
        selected: {registrationMode},
        onSelectionChanged: onChanged == null
            ? null
            : (selection) => onChanged!(selection.first),
      ),
    );
  }
}

class _AuthForm extends StatelessWidget {
  final bool enabled;
  const _AuthForm({
    required this.enabled,
    required this.registrationMode,
    required this.emailController,
    required this.passwordController,
    required this.onSubmit,
  });

  final bool registrationMode;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          readOnly: !enabled,
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          readOnly: !enabled,
          controller: passwordController,
          obscureText: true,
          onSubmitted: (_) => onSubmit?.call(),
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        const SizedBox(height: AppSpacing.lg),
        JourneyButton(
          registrationMode ? 'Create account' : 'Sign in',
          alternate: registrationMode ? 'Sign in' : 'Create account',
          onPressed: onSubmit,
        ),
      ],
    );
  }
}

class _GuestAction extends StatelessWidget {
  const _GuestAction({required this.onTap});

  static const title = 'Continue as guest';
  static const subtitle = bool.fromEnvironment('MYLIFEGRAPH_WINDOWS')
      ? 'Local demo. Your data stays separate from your account.'
      : 'Local demo. Setup stays here; check-ins may transfer on sign-in.';
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: title,
      hint: subtitle,
      onTap: onTap,
      child: ExcludeSemantics(
        child: TextButton(
          onPressed: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(AppIcons.personOutlineRounded, size: 18),
                  SizedBox(width: AppSpacing.sm),
                  Flexible(child: Text(title, textAlign: TextAlign.center)),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 268),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.16;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect.deflate(stroke / 2), -0.1, 1.35, false, paint);
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect.deflate(stroke / 2), 1.35, 1.05, false, paint);
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect.deflate(stroke / 2), 2.4, 1.05, false, paint);
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect.deflate(stroke / 2), 3.45, 1.45, false, paint);

    final centerY = size.height * 0.52;
    paint.color = const Color(0xFF4285F4);
    canvas.drawLine(
      Offset(size.width * 0.52, centerY),
      Offset(size.width * 0.92, centerY),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.92, centerY),
      Offset(size.width * 0.82, size.height * 0.75),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
