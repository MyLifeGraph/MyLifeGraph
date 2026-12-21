import 'package:flutter/material.dart';

import 'package:my_life_graph/core/theme/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_radii.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/tab_preview.dart';
import '../../../../core/theme/app_liquid_glass.dart';
import '../../../../core/widgets/app_brand_mark.dart';
import '../../../../core/widgets/app_surface.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_captcha.dart';
import '../captcha/auth_captcha_challenge.dart';
import 'package:my_life_graph/composition/auth_providers.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _registrationMode = false;
  bool _submitting = false;
  bool _initialRead = true;
  String? _accountHelpMessage;
  bool _accountHelpFailed = false;
  bool _adultPilotConfirmed = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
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

    return Scaffold(
      body: ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 960;
              final horizontalPadding = wide ? 56.0 : AppSpacing.md;
              final verticalPadding = wide ? 48.0 : AppSpacing.md;
              final intro = _AuthIntro(
                compact: !wide,
                syncedOnly: config.isHostedEnvironment,
              );
              final access = _AuthPanel(
                child: _buildAccessPanel(
                  compact: constraints.maxWidth < 600,
                  authHasError: authState.hasError,
                  authNotice: authNotice,
                  authErrorMessage: authErrorMessage,
                  showUnavailableAccountAction: profileUnavailable,
                  isBusy: isBusy,
                  config: config,
                ),
              );

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: verticalPadding,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 1120,
                      minHeight: constraints.maxHeight - verticalPadding * 2,
                    ),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: intro),
                              const SizedBox(width: 72),
                              SizedBox(width: 440, child: access),
                            ],
                          )
                        : ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                intro,
                                const SizedBox(height: AppSpacing.md),
                                access,
                              ],
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAccessPanel({
    required bool compact,
    required bool authHasError,
    required AuthNotice? authNotice,
    required String authErrorMessage,
    required bool showUnavailableAccountAction,
    required bool isBusy,
    required AppConfig config,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _registrationMode ? 'Create your account' : 'Welcome back',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (authNotice != null) ...[
          const SizedBox(height: AppSpacing.md),
          _InlineStatus(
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
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: _ModeTabs(
            registrationMode: _registrationMode,
            onChanged: (value) {
              setState(() {
                _registrationMode = value;
                _accountHelpMessage = null;
              });
              _clearAuthNotice();
            },
          ),
        ),
        if (config.requiresPilotParticipation) ...[
          const SizedBox(height: AppSpacing.lg),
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
        if (config.isHostedEnvironment && !config.requiresPilotParticipation)
          TextButton(
            onPressed: isBusy
                ? null
                : () => context.push(AppRoutes.pilotPrivacyNotice),
            child: const Text('Read pilot privacy notice'),
          ),
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
        _AuthForm(
          compact: compact,
          registrationMode: _registrationMode,
          nameController: _nameController,
          emailController: _emailController,
          passwordController: _passwordController,
          onSubmit: isBusy ? null : _submitEmail,
        ),
        if (authHasError) ...[
          const SizedBox(height: AppSpacing.md),
          _InlineStatus(message: authErrorMessage, isError: true),
          if (showUnavailableAccountAction)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: isBusy ? null : _signOutUnavailableAccount,
                child: const Text('Sign out'),
              ),
            ),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: isBusy
                ? null
                : _registrationMode
                ? _resendSignupConfirmation
                : _requestPasswordReset,
            child: Text(
              _registrationMode
                  ? 'Resend confirmation email'
                  : 'Forgot password?',
            ),
          ),
        ),
        if (_accountHelpMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _InlineStatus(
            message: _accountHelpMessage!,
            isError: _accountHelpFailed,
          ),
        ],
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text('or', style: Theme.of(context).textTheme.labelMedium),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        if (!config.isHostedEnvironment) ...[
          _AuthActionTile(
            icon: AppIcons.personOutlineRounded,
            title: 'Continue as guest',
            subtitle:
                'Local demo. Setup stays here; check-ins may transfer on sign-in.',
            onTap: isBusy ? null : _continueAsGuest,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        _AuthActionTile(
          leading: const _GoogleLogo(),
          title: 'Sign in with Google',
          onTap: isBusy ? null : _signInWithGoogle,
        ),
        if (isBusy) ...[
          const SizedBox(height: AppSpacing.lg),
          const LinearProgressIndicator(),
        ],
      ],
    );
  }

  Future<void> _submitEmail() async {
    _clearAuthNotice();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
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
              name: _nameController.text.trim(),
              confirmed18OrOlder: _adultPilotConfirmed,
              captchaToken: captchaToken,
            );
        if (!created && mounted) {
          final registrationState = ref.read(authControllerProvider);
          if (registrationState.hasError) {
            return;
          }
          setState(() {
            _accountHelpFailed = false;
            _accountHelpMessage =
                'Check your email to confirm registration. You can resend the confirmation here if needed.';
          });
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class _AuthIntro extends StatelessWidget {
  const _AuthIntro({required this.compact, required this.syncedOnly});

  final bool compact;
  final bool syncedOnly;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconHero(compact: true),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'MyLifeGraph',
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Make room for a better day.', style: theme.textTheme.bodyLarge),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconHero(compact: compact),
        SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
        Text(
          'PERSONAL COACH',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 3.2,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Build your day-aware coach',
          style: compact
              ? theme.textTheme.headlineLarge
              : theme.textTheme.displaySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            syncedOnly
                ? 'Sign in to sync your personal data.'
                : 'Sign in to sync, or try a local demo.',
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _AuthPanel extends StatelessWidget {
  const _AuthPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      variant: AppSurfaceVariant.raised,
      radius: AppRadii.xl,
      padding: EdgeInsets.all(
        MediaQuery.sizeOf(context).width < 600 ? AppSpacing.md : AppSpacing.lg,
      ),
      child: child,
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

class _IconHero extends StatelessWidget {
  const _IconHero({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: compact ? 48 : 76,
      height: compact ? 48 : 76,
      decoration: BoxDecoration(
        color: AppLiquidGlass.violetOf(context)
            ? colors.surfaceContainerHigh
            : colors.primaryContainer,
        borderRadius: BorderRadius.circular(
          AppLiquidGlass.violetOf(context) ? AppRadii.lg : AppRadii.xl,
        ),
      ),
      alignment: Alignment.center,
      child: AppBrandMark(
        semanticLabel: 'MyLifeGraph',
        size: compact ? 28 : 40,
      ),
    );
  }
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs({required this.registrationMode, required this.onChanged});

  final bool registrationMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppLiquidGlass.binaryPicker(
      context,
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: false, label: Text('Sign in')),
          ButtonSegment(value: true, label: Text('Create account')),
        ],
        selected: {registrationMode},
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}

class _AuthForm extends StatelessWidget {
  const _AuthForm({
    required this.compact,
    required this.registrationMode,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.onSubmit,
  });

  final bool registrationMode;
  final bool compact;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (registrationMode) ...[
          TextField(
            controller: nameController,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Name optional',
              isDense: compact,
            ),
          ),
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        ],
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: 'Email', isDense: compact),
        ),
        SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
        TextField(
          controller: passwordController,
          obscureText: true,
          onSubmitted: (_) => onSubmit?.call(),
          decoration: InputDecoration(labelText: 'Password', isDense: compact),
        ),
        SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onSubmit,
            icon: Icon(
              registrationMode ? AppIcons.personAddAlt : AppIcons.login,
            ),
            label: Text(registrationMode ? 'Create account' : 'Sign in'),
          ),
        ),
      ],
    );
  }
}

class _AuthActionTile extends StatelessWidget {
  const _AuthActionTile({
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(AppRadii.lg);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: title,
      hint: subtitle,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: AppLiquidGlass.violetOf(context)
              ? colors.surfaceContainerHigh
              : colors.surfaceContainerLow,
          shape: AppLiquidGlass.violetOf(context)
              ? LiquidGlassBorder(borderRadius: borderRadius, controlEdge: true)
              : RoundedRectangleBorder(
                  borderRadius: borderRadius,
                  side: BorderSide(color: colors.outlineVariant),
                ),
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  leading ?? Icon(icon, color: colors.primary, size: 26),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            subtitle!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(AppIcons.chevronRightRounded, color: colors.outline),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: colors.outlineVariant),
      ),
      alignment: Alignment.center,
      child: CustomPaint(
        size: const Size(22, 22),
        painter: _GoogleLogoPainter(),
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

class _InlineStatus extends StatelessWidget {
  const _InlineStatus({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = isError
        ? colors.errorContainer
        : colors.primaryContainer;
    final foreground = isError
        ? colors.onErrorContainer
        : colors.onPrimaryContainer;
    return Semantics(
      liveRegion: true,
      container: true,
      label: isError ? 'Error. $message' : message,
      child: ExcludeSemantics(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}
