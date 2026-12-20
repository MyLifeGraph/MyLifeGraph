enum AuthCaptchaAction {
  signIn('signin'),
  signUp('signup'),
  passwordReset('password_reset'),
  signupResend('signup_resend');

  const AuthCaptchaAction(this.wireValue);

  final String wireValue;
}

class AuthCaptchaException implements Exception {
  const AuthCaptchaException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Keep the challenge on the current origin only for the two pilot aliases.
/// Other environments retain the configured URL and the web origin check.
Uri webCaptchaUrl(Uri configured, String browserOrigin) {
  const team = 'https://my-life-graph-my-life-graph-s-projects.vercel.app';
  const short = 'https://my-life-graph.vercel.app';
  if (configured.origin == team && browserOrigin == short) {
    return configured.replace(host: Uri.parse(short).host);
  }
  return configured;
}

String? validateAuthCaptchaToken({
  required bool requiredForEnvironment,
  String? token,
}) {
  if (!requiredForEnvironment && token == null) return null;
  if (token == null ||
      token.isEmpty ||
      token.length > 2048 ||
      token.trim() != token ||
      token.contains(RegExp(r'[\u0000-\u001f\u007f]'))) {
    throw const AuthCaptchaException(
      'A fresh CAPTCHA verification is required for this request.',
    );
  }
  return token;
}
