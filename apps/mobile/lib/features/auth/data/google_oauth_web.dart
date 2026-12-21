import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

Future<bool> launchGoogleOAuth(
  SupabaseClient client,
  String redirectTo, {
  void Function(String)? navigate,
  Duration timeout = const Duration(seconds: 12),
}) async {
  // Keep the SDK's PKCE verifier and authorization URL. The generic web
  // launcher reports success even when window.open() has no effect.
  final request = await client.auth.getOAuthSignInUrl(
    provider: OAuthProvider.google,
    redirectTo: redirectTo,
  );
  final uri = Uri.parse(request.url);
  if (!uri.isScheme('https') && !uri.isScheme('http')) return false;

  // Keep the form busy until navigation starts so a second click cannot
  // replace the verifier. If the tab stays put, surface the existing error.
  final left = Completer<bool>();
  final subscription = web.EventStreamProviders.pageHideEvent
      .forTarget(web.window)
      .listen((_) {
        if (!left.isCompleted) left.complete(true);
      });
  try {
    if (navigate == null) {
      web.window.location.assign(request.url);
    } else {
      navigate(request.url);
    }
    return await left.future.timeout(timeout, onTimeout: () => false);
  } finally {
    await subscription.cancel();
  }
}
