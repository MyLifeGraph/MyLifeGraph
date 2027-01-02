import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../domain/auth_captcha.dart';
import 'auth_captcha_platform_contract.dart';

class WindowsAuthCaptchaPlatform implements AuthCaptchaPlatform {
  const WindowsAuthCaptchaPlatform();

  @override
  Future<String> acquire(
    BuildContext context, {
    required Uri challengeUrl,
    required String siteKey,
    required String action,
    required String nonce,
  }) async {
    final request = challengeUrl.replace(
      queryParameters: {
        'sitekey': siteKey,
        'action': action,
        'nonce': nonce,
        'client': 'native',
      },
    );
    final executable = File(
      Platform.resolvedExecutable,
    ).parent.uri.resolve('MyLifeGraph.Auth.exe');
    Process? helper;
    try {
      helper = await Process.start(executable.toFilePath(), const []);
      // Do not put challenge values on a command line or in the logs.
      unawaited(helper.stderr.drain<void>());
      final output = helper.stdout.transform(utf8.decoder).join();
      helper.stdin.writeln(request);
      await helper.stdin.close();
      final exitCode = await helper.exitCode.timeout(
        const Duration(seconds: 125),
      );
      final message = await output;
      if (exitCode == 2) throw _cancelled;
      if (exitCode == 3) throw _timedOut;
      if (exitCode != 0) throw _unavailable;
      return validateWindowsChallenge(message, action: action, nonce: nonce);
    } on TimeoutException {
      helper?.kill();
      throw _timedOut;
    } on AuthCaptchaException {
      rethrow;
    } catch (_) {
      helper?.kill();
      throw _unavailable;
    }
  }
}

const _cancelled = AuthCaptchaException('CAPTCHA verification was cancelled.');
const _timedOut = AuthCaptchaException(
  'CAPTCHA verification timed out. Try again.',
);
const _unavailable = AuthCaptchaException(
  'The security check could not open. Check your connection and try again.',
);

String validateWindowsChallenge(
  String message, {
  required String action,
  required String nonce,
}) {
  const failed = AuthCaptchaException('The security check failed. Try again.');
  try {
    final payload = jsonDecode(message);
    if (payload is! Map ||
        payload['kind'] != 'mylifegraph_turnstile' ||
        payload['action'] != action ||
        payload['nonce'] != nonce) {
      throw failed;
    }
    if (payload['error'] == 'cancelled') throw _cancelled;
    if (payload.containsKey('error')) throw failed;
    return validateAuthCaptchaToken(
      requiredForEnvironment: true,
      token: payload['token'] as String?,
    )!;
  } on AuthCaptchaException {
    rethrow;
  } catch (_) {
    throw failed;
  }
}
