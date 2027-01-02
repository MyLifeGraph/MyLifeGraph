import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_life_graph/features/focus_protection/application/windows_blocking.dart';
import 'package:my_life_graph/features/focus_protection/application/windows_blocking_native.dart';

class _Helper extends Fake implements Process {
  final _input = StreamController<List<int>>();
  final _output = StreamController<List<int>>();
  final _exit = Completer<int>();
  final _requests = StreamController<String>();
  late final _lines = StreamIterator(_requests.stream);

  _Helper() {
    _input.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(_requests.add, onDone: _requests.close);
  }

  @override
  late final stdin = IOSink(_input.sink);
  @override
  Stream<List<int>> get stdout => _output.stream;
  @override
  Stream<List<int>> get stderr => const Stream.empty();
  @override
  Future<int> get exitCode => _exit.future;

  Future<Map> read() async {
    expect(await _lines.moveNext(), isTrue);
    return jsonDecode(_lines.current) as Map;
  }

  void reply(int id, Map result) {
    final message = jsonEncode({'id': id, 'result': result});
    _output.add(utf8.encode('$message\r\n'));
  }

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    if (_exit.isCompleted) return false;
    _exit.complete(0);
    unawaited(_output.close());
    unawaited(_lines.cancel());
    unawaited(stdin.close());
    return true;
  }
}

void main() {
  test('native capability requires Windows and the desktop define', () {
    expect(
      windowsBlockingAvailable,
      Platform.isWindows && const bool.fromEnvironment('MYLIFEGRAPH_WINDOWS'),
    );
  });

  test('serializes saves and reads and preserves UTF-8 plan data', () async {
    final helper = _Helper();
    addTearDown(helper.kill);
    var starts = 0;
    final client = WindowsBlockingClient(() async {
      starts++;
      return helper;
    });
    final data = {
      'revision': 3,
      'enabled': true,
      'plans': [
        {'name': 'Übung 📚'},
      ],
    };
    final save = client.command('save', data);
    final read = client.command('status');
    final request = await helper.read();
    expect(request['name'], 'save');
    expect(jsonDecode(request['data'] as String), data);
    helper.reply(1, {'cancelled': true});
    expect(await save, {'cancelled': true});
    expect((await helper.read())['name'], 'status');
    helper.reply(2, data);
    expect(await read, data);
    expect(starts, 1);
  });

  test(
    'declines unknown commands and keeps a rejected save retryable',
    () async {
      final helper = _Helper();
      addTearDown(helper.kill);
      final client = WindowsBlockingClient(() async => helper);
      expect(() => client.command('unknown'), throwsUnsupportedError);
      final save = expectLater(client.command('save'), throwsStateError);
      expect((await helper.read())['name'], 'save');
      helper.reply(1, {'error': true});
      await save;
      final catalog = client.command('catalog');
      expect((await helper.read())['name'], 'catalog');
      helper.reply(2, {'apps': []});
      expect(await catalog, {'apps': []});
    },
  );

  test(
    'rejects a mismatched reply and never replays an uncertain save',
    () async {
      final first = _Helper();
      final second = _Helper();
      addTearDown(first.kill);
      addTearDown(second.kill);
      var starts = 0;
      final client = WindowsBlockingClient(
        () async => starts++ == 0 ? first : second,
      );
      final save = expectLater(client.command('save'), throwsStateError);
      expect((await first.read())['name'], 'save');
      first.reply(77, {'revision': 1});
      await save;
      expect(starts, 1);
      expect(await first.exitCode, 0);
      final read = client.command('status');
      expect((await second.read())['name'], 'status');
      second.reply(2, {'revision': 1});
      expect(await read, {'revision': 1});
      expect(starts, 2);
    },
  );

  const helperPath = String.fromEnvironment('WINDOWS_BLOCKING_TEST_HOST');
  if (Platform.isWindows && helperPath.isNotEmpty) {
    test(
      'real Windows helper runs read-only in isolation and exits at EOF',
      () async {
        final process = await Process.start(helperPath, [
          '--smoke-blocking',
          '$pid',
        ]);
        addTearDown(process.kill);
        final client = WindowsBlockingClient(() async => process);
        expect(await client.command('status'), {
          'enabled': false,
          'revision': 0,
          'plans': [],
        });
        expect(await client.command('catalog'), {'apps': []});
        await expectLater(client.command('save'), throwsStateError);
        await process.stdin.close();
        expect(await process.exitCode.timeout(const Duration(seconds: 5)), 0);
      },
    );
  }
}
