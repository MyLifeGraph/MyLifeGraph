import 'dart:convert';
import 'dart:js_interop';

@JS('window.mlgWindows')
external JSFunction? get _bridge;

@JS('window.mlgWindows')
external JSPromise<JSString> _invoke(JSString name, JSString data);

bool get available =>
    Uri.base.origin == 'https://mylifegraph.local' && _bridge != null;

Future<Map> command(String name, Map? args) async {
  final reply = await _invoke(
    name.toJS,
    jsonEncode(args ?? {}).toJS,
  ).toDart.timeout(Duration(seconds: name == 'save' ? 125 : 10));
  final result = jsonDecode(reply.toDart) as Map;
  if (result['error'] != null) throw StateError(result['error'] as String);
  return result;
}
