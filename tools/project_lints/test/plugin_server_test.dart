// The pinned plugin SDK exposes its in-memory server and registry under src.
// ignore_for_file: implementation_imports

import 'dart:async';

import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analysis_server_plugin/src/plugin_server.dart';
import 'package:analyzer/src/test_utilities/mock_sdk.dart';
import 'package:analyzer_plugin/channel/channel.dart';
import 'package:analyzer_plugin/protocol/protocol.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/protocol/protocol_generated.dart';
import 'package:analyzer_testing/resource_provider_mixin.dart';
import 'package:project_lints/main.dart';
import 'package:test/test.dart';

const _remove = 'project_lints.fix.removeUnnecessaryElse';
const _invert = 'project_lints.fix.invertNegatedCondition';
const _newline = 'project_lints.fix.insertNewlineBeforeReturn';
const _guard = 'project_lints.fix.convertToGuardClause';

void main() {
  late _Fixture fixture;
  setUp(() => fixture = _Fixture());
  tearDown(() {
    PluginServer.registries.clear();
    registeredFixGenerators.clearLintProducers();
    registeredFixGenerators.clearWarningProducers();
  });

  const original = '''
int f(bool ready) {
  if (!ready) {
    return 0;
  } else {
    return 1;
  }
}
''';

  test('both fixes are available on the condition and can be selected independently', () async {
    await fixture.start(original);
    final choices = await fixture.fixes('!ready');
    expect(choices.keys, unorderedEquals([_remove, _invert]));
    expect(fixture.labels[_invert], 'Invert condition and swap branches');
    final removed = choices[_remove]!;
    expect(removed, '''
int f(bool ready) {
  if (!ready) {
    return 0;
  }

  return 1;
}
''');
    final inverted = choices[_invert]!;
    expect(inverted, '''
int f(bool ready) {
  if (ready) {
    return 1;
  } else {
    return 0;
  }
}
''');
    await fixture.update(inverted);
    final remaining = await fixture.fixes('else');
    expect(remaining.keys, [_remove]);
    await fixture.update(remaining[_remove]!);
    expect(fixture.codes, isEmpty);
    await fixture.update(removed);
    expect(fixture.codes, isEmpty);
  });

  for (final invert in [true, false]) {
    test('only the enabled fix is offered with inversion set to $invert', () async {
      await fixture.start(original, invert: invert, remove: !invert);
      expect((await fixture.fixes('!ready')).keys, [invert ? _invert : _remove]);
    });
  }

  test('double negation explains that branch order is preserved', () async {
    await fixture.start(original.replaceFirst('!ready', '!!ready'));
    final fixed = (await fixture.fixes('!!ready'))[_invert];
    expect(fixed, original.replaceFirst('!ready', 'ready'));
    expect(fixture.labels[_invert], 'Simplify condition and keep branch order');
  });

  test('guard uses the configured width even with the SDK braces lint enabled', () async {
    const name = 'canMoveRightNowWithoutAnyObstaclesOnTheCurrentGameBoardPosition';
    await fixture.start('''
bool f(bool $name) {
  if ($name) {
    print(1);
    print(2);

    return true;
  }

  return false;
}
''');
    final fixed = (await fixture.fixes('if ('))[_guard]!;
    expect(fixed, contains('if (!$name) return false;'));
    await fixture.update(fixed);
    expect(fixture.codes, isEmpty);
  });

  test('fix all in a part file only edits matching diagnostics', () async {
    const source = """
part of 'main.dart';
int f(bool a) {
  if (!a) { print(1); return 0; } else { print(2); return 1; }
}
""";
    await fixture.start(source, part: true);
    final choices = await fixture.fixes('return');
    expect(choices[_newline], source.replaceFirst('; return', ';\n\n    return'));
    final all = choices['$_newline.multi']!;
    expect(all, source.replaceAll('; return', ';\n\n    return'));
    await fixture.update(all);
    expect(fixture.codes, hasLength(2));
    expect((await fixture.fixes('!a')).keys, unorderedEquals([_invert, _remove]));
  });

  test('an ignored line shared by statements cannot be split by any fix', () async {
    await fixture.start('''
int f(bool ready) {
  // ignore: unnecessary_cast
  if (!ready) return 1; else return 42 as int;
}
int g(bool ready) {
  // ignore: unnecessary_cast
  if (ready) { print(1); print(2); return 42 as int; }
  return 0;
}
int h() {
  // ignore: unnecessary_cast
  print(1); return 43 as int;
}
''');
    expect(
      fixture.codes,
      containsAll([
        'avoid_unnecessary_else',
        'avoid_negated_conditions',
        'prefer_guard_clauses',
        'newline_before_return',
      ]),
    );
    expect(await fixture.fixes('!ready'), isEmpty);
    expect(await fixture.fixes('if (ready)'), isEmpty);
    expect(await fixture.fixes('return 43'), isEmpty);
  });

  test('keeps suppressions shared with code after the branch or before a return', () async {
    await fixture.start('''
void f(bool a) {
  if (!a) return;
  // ignore: unnecessary_cast
  else print(1 as int); print(2 as int);
}
int g() {
  print(3 as int); return 4 as int; // ignore: unnecessary_cast
}
void h(bool b) {
  if (b) return; else {
    print(5);
    // ignore: unnecessary_cast
  } print(6 as int);
}
''');
    expect(fixture.codes, hasLength(4));
    expect(await fixture.fixes('!a'), isEmpty);
    expect(await fixture.fixes('return 4'), isEmpty);
    expect(await fixture.fixes('else {'), isEmpty);
  });

  test('fix all skips ambiguous lines and counts only safe edits', () async {
    const first = '''
int f() {
  print(1); return 1;
}
int g() {
  // ignore: unnecessary_cast
  print(2); return 2 as int;
}
''';
    await fixture.start(first);
    expect((await fixture.fixes('return 1')).keys, [_newline]);
    const both = '${first}int h() {\n  print(3); return 3;\n}\n';
    await fixture.update(both);
    final choices = await fixture.fixes('return 1');
    expect(
      choices['$_newline.multi'],
      both.replaceFirst('; return 1', ';\n\n  return 1').replaceFirst('; return 3', ';\n\n  return 3'),
    );
    expect(await fixture.fixes('return 2'), isEmpty);
  });

  test('guard conversion and newline insertion work in either order', () async {
    const source = '''
bool f(bool a) {
  if (a) {
    print(1);
    print(2);
    return true;
  }

  return false;
}
''';
    await fixture.start(source);
    final guardFirst = (await fixture.fixes('if (a)'))[_guard]!;
    final options = await fixture.fixes('return true');
    expect(options.keys, [_newline]);
    await fixture.update(guardFirst);
    final result = (await fixture.fixes('return true'))[_newline]!;
    await fixture.update(options[_newline]!);
    expect((await fixture.fixes('if (a)'))[_guard], result);
    await fixture.update(result);
    expect(fixture.codes, isEmpty);
  });

  test('architecture warnings are registered without explicit opt-in', () async {
    await fixture.start("""
class UserDto {}
abstract class ChatService { UserDto fetch(); }
const value = bool.hasEnvironment('FLAG');
""", name: 'chat_gateway.dart');
    expect(
      fixture.codes,
      unorderedEquals(['api_contract_naming', 'feature_contract_purity', 'no_raw_environment_lookup']),
    );
  });

  test('checks only contract members in a mixed feature file', () async {
    await fixture.start('''
class UserDto {}
typedef Payload = UserDto;
abstract class ChatGateway {
  Payload fetch();
  abstract final UserDto current;
}
class Helper { UserDto fetch() => UserDto(); }
''', name: 'api.dart');
    expect(fixture.codes, ['feature_contract_purity', 'feature_contract_purity']);
    expect(fixture.offsets, [fixture.source.indexOf('Payload fetch'), fixture.source.indexOf('UserDto current')]);
  });

  test('checks generic bounds only on contracts in mixed files', () async {
    await fixture.start('''
class UserDto {}
abstract class ChatGateway<T extends UserDto> { T fetch(); }
class Helper<T extends UserDto> {}
class _LocalGateway<T extends UserDto> {}
''', name: 'api.dart');
    expect(fixture.codes, ['feature_contract_purity']);
    expect(fixture.offsets, [fixture.source.indexOf('UserDto>')]);
  });

  test('recognizes contracts in a feature with its own lib directory', () async {
    await fixture.start(
      '''
class ItemModel {}
abstract class CartPort { ItemModel item(); }
abstract class CartFacade { void openCart(); }
abstract class CartNavigator { void goToCheckout(); }
class _LocalGateway { ItemModel item() => ItemModel(); }
''',
      name: 'api.dart',
      packageRoot: '/features/cart',
    );
    expect(fixture.codes, List.filled(3, 'feature_contract_purity'));
    expect(fixture.offsets, [
      for (final member in ['ItemModel item', 'void open', 'void goTo']) fixture.source.indexOf(member),
    ]);
  });

  test('BLoC warning is enabled by default', () async {
    await fixture.start('class RouterDriver {} void use(RouterDriver driver) {}', name: 'chat_bloc.dart');
    expect(fixture.codes, ['no_navigation_in_bloc']);
  });
}

class _Fixture with ResourceProviderMixin implements PluginCommunicationChannel {
  late final PluginServer server;
  late String path;
  late String source;
  late void Function(Request) dispatch;
  final _pending = <String, Completer<void>>{};
  List<String> codes = [];
  List<int> offsets = [];
  final labels = <String, String>{};
  Completer<void> _analyzed = Completer<void>();

  Future<void> start(
    String initial, {
    String name = 'test.dart',
    String packageRoot = '/features/chat/chat_api',
    bool invert = true,
    bool remove = true,
    bool part = false,
  }) async {
    final sdk = getFolder('/sdk');
    createMockSdk(resourceProvider: resourceProvider, root: sdk);
    final root = convertPath(packageRoot);
    newPubspecYamlFile(root, 'name: chat_api\n');
    newAnalysisOptionsYamlFile(root, '''
linter:
  rules:
    curly_braces_in_flow_control_structures: true
plugins:
  project_lints:
    path: tools/project_lints
    diagnostics:
      avoid_negated_conditions: $invert
      avoid_unnecessary_else: $remove
      prefer_guard_clauses: true
      newline_before_return: true
formatter:
  page_width: 120
''');
    source = initial;
    path = newFile('$root/lib/src/$name', source).path;
    if (part) newFile('$root/lib/src/main.dart', "part '$name';");
    server = PluginServer.new2(resourceProvider: resourceProvider, plugins: {'project_lints': ProjectLintsPlugin()});
    await server.initialize();
    server.start(this);
    await server.handlePluginVersionCheck(PluginVersionCheckParams(getFolder('/cache').path, sdk.path, '0.0.1'));
    await Future.wait([
      _send(AnalysisSetContextRootsParams([ContextRoot(root, [])]).toRequest('context')),
      _send(AnalysisSetAnalysisRootsParams([root], []).toRequest('roots')),
    ]);
    await _analyzed.future.timeout(const Duration(seconds: 5));
  }

  Future<void> update(String content) async {
    source = content;
    _analyzed = Completer<void>();
    await _send(AnalysisUpdateContentParams({path: AddContentOverlay(content)}).toRequest('update'));
    await _analyzed.future.timeout(const Duration(seconds: 5));
  }

  Future<Map<String, String>> fixes(String needle) async {
    final offset = source.indexOf(needle);
    expect(offset, isNonNegative);
    final response = await server.handleEditGetFixes(EditGetFixesParams(path, offset));
    final result = <String, String>{};
    for (final fix
        in response.fixes.where((group) => group.error.location.offset == offset).expand((group) => group.fixes)) {
      final id = fix.change.id;
      if (id == null || !id.startsWith('project_lints.fix.')) continue;
      final edit = fix.change.edits.single;
      expect(edit.file, path);
      expect(result.containsKey(id), isFalse);
      labels[id] = fix.change.message;
      result[id] = SourceEdit.applySequence(source, edit.edits);
    }

    return result;
  }

  Future<void> _send(Request request) {
    final waiter = _pending[request.id] = Completer<void>();
    dispatch(request);

    return waiter.future;
  }

  @override
  void sendResponse(Response response) {
    expect(response.error, isNull);
    _pending.remove(response.id)!.complete();
  }

  @override
  void sendNotification(Notification notification) {
    if (notification.event == 'plugin.error') fail(notification.params.toString());
    if (notification.event != 'analysis.errors') return;
    final params = AnalysisErrorsParams.fromNotification(notification);
    if (params.file != path) return;
    offsets = params.errors.map((error) => error.location.offset).toList()..sort();
    codes = params.errors.map((error) => error.code.split('/').last).toList();
    if (!_analyzed.isCompleted) _analyzed.complete();
  }

  @override
  void listen(void Function(Request) onRequest, {Function? onError, void Function()? onDone}) {
    dispatch = onRequest;
  }

  @override
  void close() {}
}
