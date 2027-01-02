import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

FlutterAuthClientOptions windowsAuthOptions(
  Uri project, {
  bool isolated = false,
}) {
  return FlutterAuthClientOptions(
    // Only the active loopback listener may hand a code to the SDK.
    detectSessionInUri: false,
    authFlowType: AuthFlowType.pkce,
    localStorage: isolated
        ? const EmptyLocalStorage()
        : _SessionStorage('mylifegraph.account.${project.host}'),
    pkceAsyncStorage: _InMemoryVerifier(),
  );
}

// Windows secure storage protects the session for the current Windows user.
// The SDK does not await its persistence callbacks. Keep their order so an
// older refresh cannot finish writing after a subsequent sign-out.
class _SessionStorage extends LocalStorage {
  _SessionStorage(this._key);

  final String _key;
  final _storage = const FlutterSecureStorage();
  Future<void> _tail = Future.value();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  @override
  Future<String?> accessToken() async {
    await _tail;
    return _storage.read(key: _key);
  }

  @override
  Future<void> removePersistedSession() => _update(null);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _update(persistSessionString);

  Future<void> _update(String? session) {
    final writing = _tail.then(
      (_) => _storage.write(key: _key, value: session),
    );
    _tail = writing.catchError((_) {});
    return writing;
  }
}

// A verifier cannot outlive this process's temporary browser callback.
class _InMemoryVerifier extends GotrueAsyncStorage {
  final _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _values.remove(key);
  }
}
