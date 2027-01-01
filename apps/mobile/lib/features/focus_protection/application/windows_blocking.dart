import 'windows_blocking_stub.dart'
    if (dart.library.js_interop) 'windows_blocking_web.dart'
    as host;

const _desktop = bool.fromEnvironment('MYLIFEGRAPH_WINDOWS');
bool get windowsBlockingAvailable => _desktop && host.available;

Future<Map> windowsBlockingCommand(String command, [Map? args]) {
  if (!windowsBlockingAvailable) throw StateError('Windows app required.');
  return host.command(command, args);
}
