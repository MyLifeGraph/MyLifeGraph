import 'package:flutter/foundation.dart';

enum DesktopAuthStep {
  browser,
  confirmation,
  recovery,
  exchanging,
  expired,
  failed,
}

/// One pending link owns the SDK's PKCE verifier until it completes or is
/// cancelled. The UI sees progress only, never the redirect URL or code.
abstract class DesktopAuthLinks extends ValueNotifier<DesktopAuthStep?> {
  DesktopAuthLinks() : super(null);

  Future<bool> openGoogle();
  Future<T> sendEmail<T>(
    Future<T> Function(String redirectTo) send, {
    bool recovery = false,
  });
  void cancel();
}
