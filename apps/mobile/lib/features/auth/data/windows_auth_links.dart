import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../application/desktop_auth_links.dart';

DesktopAuthLinks? createDesktopAuthLinks(SupabaseClient client) =>
    defaultTargetPlatform == TargetPlatform.windows
    ? WindowsAuthLinks(client)
    : null;

class WindowsAuthLinks extends DesktopAuthLinks {
  WindowsAuthLinks(
    this._client, {
    Future<bool> Function(Uri)? launch,
    this.port = 7357,
    this.timeout = const Duration(minutes: 3),
  }) : _launch = launch ?? _openBrowser;

  final SupabaseClient _client;
  final Future<bool> Function(Uri) _launch;
  final int port;
  final Duration timeout;
  HttpServer? _server;
  Timer? _timer;
  bool _opening = false;
  bool _cancelled = false;
  Future<void> _released = Future.value();

  static Future<bool> _openBrowser(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  @override
  Future<bool> openGoogle() =>
      _start(DesktopAuthStep.browser, (redirect) async {
        final request = await _client.auth.getOAuthSignInUrl(
          provider: OAuthProvider.google,
          redirectTo: redirect,
        );
        final url = Uri.parse(request.url);
        final query = url.queryParameters;
        if (_cancelled ||
            url.scheme != 'https' ||
            url.userInfo.isNotEmpty ||
            url.path != '/auth/v1/authorize' ||
            url.hasFragment ||
            query['provider'] != 'google' ||
            query['redirect_to'] != redirect ||
            query['flow_type'] != 'pkce' ||
            query['code_challenge_method'] != 's256' ||
            !RegExp(
              r'^[A-Za-z0-9_-]{43}$',
            ).hasMatch(query['code_challenge'] ?? '')) {
          return false;
        }
        return _launch(url);
      });

  @override
  Future<T> sendEmail<T>(
    Future<T> Function(String redirectTo) send, {
    bool recovery = false,
  }) => _start(
    recovery ? DesktopAuthStep.recovery : DesktopAuthStep.confirmation,
    send,
  );

  Future<T> _start<T>(
    DesktopAuthStep step,
    Future<T> Function(String redirectTo) send,
  ) async {
    if (_opening || value != null) {
      throw StateError('A sign-in is already in progress.');
    }
    _opening = true;
    _cancelled = false;
    try {
      await _released;
      if (_cancelled) throw StateError('Sign-in was cancelled.');
      // Bind first. Never send a PKCE challenge to an unavailable port.
      final server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        port,
        shared: false,
      );
      _server = server;
      if (_cancelled) throw StateError('Sign-in was cancelled.');
      server.idleTimeout = const Duration(seconds: 3);
      final random = Random.secure();
      final nonce = base64Url.encode(
        List.generate(24, (_) => random.nextInt(256)),
      );
      final redirect = Uri(
        scheme: 'http',
        host: InternetAddress.loopbackIPv4.address,
        port: server.port,
        path: '/windows/$nonce/',
      );
      final result = await send(redirect.toString());
      if (_server != server) return result;
      if (result == false || _client.auth.currentSession != null) {
        await _close();
        return result;
      }
      _timer = Timer(timeout, () => _close(DesktopAuthStep.expired));
      server.listen(
        (request) => unawaited(_receive(server, redirect, request)),
        onError: (Object _) {
          if (_server == server) unawaited(_close(DesktopAuthStep.failed));
        },
      );
      value = step;
      return result;
    } catch (_) {
      await _close();
      rethrow;
    } finally {
      _opening = false;
    }
  }

  Future<void> _receive(
    HttpServer server,
    Uri redirect,
    HttpRequest request,
  ) async {
    final result = _parse(redirect, request);
    final accepted = _server == server && result != null;
    if (accepted) {
      // Claim the callback before awaiting any I/O. Ignore concurrent GETs.
      _timer?.cancel();
      _server = null;
      value = DesktopAuthStep.exchanging;
    }
    try {
      final response = request.response;
      response.statusCode = accepted ? HttpStatus.ok : HttpStatus.badRequest;
      response.persistentConnection = false;
      response.headers
        ..contentType = ContentType.text
        ..set('Cache-Control', 'no-store')
        ..set('Referrer-Policy', 'no-referrer')
        ..set(
          'Content-Security-Policy',
          "default-src 'none'; frame-ancestors 'none'",
        );
      response.write(
        !accepted
            ? 'Invalid request.'
            : result.isEmpty
            ? 'Sign-in cancelled. Return to MyLifeGraph.'
            : 'Return to MyLifeGraph to finish signing in. You can close this tab.',
      );
      await response.close().timeout(const Duration(seconds: 2));
    } catch (_) {
      // A browser close must not replay or abandon a valid one-time code.
    }
    if (!accepted) return;
    await (_released = server.close(force: true).then<void>((_) {}));
    if (result.isEmpty) {
      value = null;
      return;
    }
    try {
      await _client.auth.exchangeCodeForSession(result);
      value = null;
    } catch (_) {
      value = DesktopAuthStep.failed;
    }
  }

  static String? _parse(Uri redirect, HttpRequest request) {
    final uri = request.uri;
    final hosts = request.headers[HttpHeaders.hostHeader];
    if (request.method != 'GET' ||
        hosts == null ||
        hosts.length != 1 ||
        hosts.single != redirect.authority ||
        uri.hasAuthority ||
        uri.hasScheme ||
        uri.hasFragment ||
        uri.path != redirect.path) {
      return null;
    }
    final match = RegExp(
      r'^code=([A-Za-z0-9_-]{20,128})$',
    ).firstMatch(uri.query);
    if (match != null) return match[1];
    if (RegExp(
      r'^error=[a-zA-Z0-9_-]+(?:&error_(?:code|description)=[^&]*)*$',
    ).hasMatch(uri.query)) {
      return '';
    }
    return null;
  }

  @override
  void cancel() {
    _cancelled = true;
    if (value != DesktopAuthStep.exchanging) unawaited(_close());
  }

  Future<void> _close([DesktopAuthStep? next]) async {
    _timer?.cancel();
    final server = _server;
    _server = null;
    if (server != null) {
      _released = server.close(force: true).then<void>((_) {});
    }
    // A rapid retry must not bind while the previous socket is being freed.
    if (next == null) value = null;
    await _released;
    if (next != null && !_cancelled && _server == null) value = next;
  }
}
