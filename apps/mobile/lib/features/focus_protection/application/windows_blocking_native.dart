import 'dart:async';
import 'dart:convert';
import 'dart:io';

bool get available => Platform.isWindows;

WindowsBlockingClient? _client;

Future<void> initialize({required bool smoke}) async {
  if (!available) return;
  final client = _client ??= WindowsBlockingClient(() {
    final directory = File(Platform.resolvedExecutable).parent;
    return Process.start(
      directory.uri.resolve('MyLifeGraph.Blocking.exe').toFilePath(),
      [smoke ? '--smoke-blocking' : '--blocking', '$pid'],
      workingDirectory: directory.path,
      includeParentEnvironment: false,
      environment: {
        for (final key in [
          'SystemRoot',
          'WINDIR',
          'USERPROFILE',
          'LOCALAPPDATA',
          'TEMP',
          'TMP',
        ])
          if (Platform.environment[key] case final value?) key: value,
      },
    );
  });
  try {
    await client.command('status');
  } catch (_) {
    // Account startup is independent. Opening App blocking retries the read
    // and surfaces failures without replacing unreadable rules.
  }
}

Future<Map> command(String name, Map? args) {
  final client = _client;
  if (client == null) throw StateError('Windows blocking is unavailable.');
  return client.command(name, args);
}

/// One private pipe and one in-flight request per Flutter process. A failed
/// request is never replayed, since a save may already have reached the disk.
class WindowsBlockingClient {
  WindowsBlockingClient(this._start);

  final Future<Process> Function() _start;
  Future<void> _tail = Future.value();
  Process? _process;
  late StreamIterator<String> _replies;
  int _nextId = 0;

  Future<Map> command(String name, [Map? args]) {
    if (!const {'status', 'catalog', 'save'}.contains(name)) {
      throw UnsupportedError('Unknown blocking command.');
    }
    final request = _tail.then((_) => _send(name, args));
    _tail = request.then<void>((_) {}, onError: (Object _) {});
    return request;
  }

  Future<Process> _connect() async {
    final process = await _start();
    _process = process;
    final replies = _replies = StreamIterator(
      process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
    );
    process.stderr.drain<void>().ignore();
    process.stdin.done.ignore();
    unawaited(
      process.exitCode.then((_) {
        if (_process == process) _process = null;
        // StreamIterator pauses after every reply, including the final one.
        // Release the pipe even if there is no subsequent request.
        replies.cancel().ignore();
      }),
    );
    return process;
  }

  Future<Map> _send(String name, Map? args) async {
    final id = ++_nextId;
    final request = jsonEncode({
      'id': id,
      'name': name,
      'data': jsonEncode(args ?? {}),
    });
    if (request.length > 2000000) throw StateError('Plan data too large.');
    final process = _process ?? await _connect();
    final timeout = Duration(seconds: name == 'save' ? 125 : 10);
    final Map result;
    try {
      process.stdin.add(utf8.encode('$request\n'));
      await process.stdin.flush().timeout(timeout);
      if (!await _replies.moveNext().timeout(timeout)) {
        throw const FormatException();
      }
      final response = jsonDecode(_replies.current) as Map;
      if (response['id'] != id) throw const FormatException();
      result = response['result'] as Map;
    } catch (_) {
      _process = null;
      process.kill();
      throw StateError('Windows blocking is unavailable.');
    }
    if (result['error'] != null) {
      throw StateError('Windows blocking request failed.');
    }
    return result;
  }
}
