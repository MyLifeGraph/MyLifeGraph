import 'windows_blocking_stub.dart'
    if (dart.library.io) 'windows_blocking_native.dart'
    as host;

const _desktop = bool.fromEnvironment('MYLIFEGRAPH_WINDOWS');
bool get windowsBlockingAvailable => _desktop && host.available;

/// Resume previously confirmed device rules independently of account startup.
Future<void> initializeWindowsBlocking({bool smoke = false}) async {
  if (windowsBlockingAvailable) await host.initialize(smoke: smoke);
}

Future<Map> windowsBlockingCommand(String command, [Map? args]) {
  if (!windowsBlockingAvailable) throw StateError('Windows app required.');
  return host.command(command, args);
}
