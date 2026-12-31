// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoNavigationInBlocTest);
  });
}

@reflectiveTest
final class NoNavigationInBlocTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'chat_cubit.dart';

  @override
  void setUp() {
    rule = NoNavigationInBloc();
    super.setUp();
  }

  Future<void> test_prefixedAndUnprefixedFlutterCalls() {
    newPackage('flutter').addFile(
      'lib/widgets.dart',
      'class Navigator { static void pop(int context) {} static void push(int context) {} }',
    );
    writeTestPackageConfig2();
    const source = """
import 'package:flutter/widgets.dart';
import 'package:flutter/widgets.dart' as ui;
void f() { Navigator.pop(1); ui.Navigator.push(2); }
""";

    return assertDiagnostics(source, [
      lint(source.indexOf('Navigator.pop'), 16),
      lint(source.indexOf('ui.Navigator'), 20),
    ]);
  }

  Future<void> test_tearOffViaReexport() {
    newPackage('flutter').addFile('lib/widgets.dart', 'class Navigator { static void pop(int context) {} }');
    writeTestPackageConfig2();
    newFile('$testPackageLibPath/public.dart', "export 'package:flutter/widgets.dart';");
    const source = """
import 'package:test/public.dart' as ui;
void f() { final pop = ui.Navigator.pop; pop(1); }
""";

    return assertDiagnostics(source, [lint(source.indexOf('pop;'), 3)]);
  }

  Future<void> test_navigationTypeAliases() {
    newFile('$testPackageLibPath/types.dart', '''
class ChatExternalNavigator {}
class RouterDriver {}
typedef Go = ChatExternalNavigator;
typedef Route = RouterDriver;
typedef Next = Go;
''');
    const source = """
import 'package:test/types.dart' as api;
void f(api.Next navigator, api.Route driver) {}
""";

    return assertDiagnostics(source, [lint(source.indexOf('api.Next'), 8), lint(source.indexOf('api.Route'), 9)]);
  }

  Future<void> test_nestedNavigationAliases() {
    newFile('$testPackageLibPath/types.dart', '''
class ChatExternalNavigator {}
class RouterDriver {}
typedef RouteList = List<ChatExternalNavigator>;
typedef Callback = void Function(({List<RouterDriver?> routes, int count}));
typedef Routes<T> = Map<T, RouteList>;
typedef Box<T> = List<T>;
''');
    const source = """
import 'package:test/types.dart';
void f(RouteList list, Callback callback, Routes<int> routes, Box<ChatExternalNavigator> more) {}
""";

    return assertDiagnostics(source, [
      for (final name in ['RouteList', 'Callback', 'Routes<int>', 'ChatExternalNavigator'])
        lint(source.indexOf(name), name.length),
    ]);
  }

  Future<void> test_collectionOfLocalNavigatorIsUnrelated() => assertNoDiagnostics('''
class Navigator {}
typedef Locals = List<Navigator>;
void f(Locals values) {}
''');

  Future<void> test_typeParameterNameIsNotANavigator() => assertNoDiagnostics('''
class ChatCubit<TNavigator> {
  final TNavigator value;
  ChatCubit(this.value);
}
''');

  Future<void> test_typeParameterBoundIsANavigator() {
    const source = 'class ChatNavigator {} class ChatCubit<TNavigator extends ChatNavigator> { TNavigator? value; }';

    return assertDiagnostics(source, [lint(source.lastIndexOf('ChatNavigator'), 13)]);
  }

  Future<void> test_staticMethodsOnly() {
    newPackage('flutter').addFile('lib/widgets.dart', '''
class Navigator { static int get version => 1; void reset() {} }
Navigator create() => Navigator();
''');
    writeTestPackageConfig2();

    return assertNoDiagnostics("""
import 'package:flutter/widgets.dart';
void f() { print(Navigator.version); create().reset(); }
""");
  }

  Future<void> test_namedNavigatorAlias() {
    newFile('$testPackageLibPath/types.dart', 'typedef ChatNavigator = void Function();');
    const source = "import 'package:test/types.dart'; void f(ChatNavigator open) {}";

    return assertDiagnostics(source, [lint(source.indexOf('ChatNavigator'), 13)]);
  }

  Future<void> test_localTearOff() => assertNoDiagnostics(
    'class Navigator { static void pop() {} } void f() { final pop = Navigator.pop; pop(); }',
  );

  Future<void> test_projectNavigationDependencies() {
    newFile('$testPackageLibPath/chat_navigator.dart', 'class ChatNavigator {}');
    const directive = "import 'package:test/chat_navigator.dart';";
    const source = '$directive void f(ChatNavigator navigator) {}';

    return assertDiagnostics(source, [lint(0, directive.length), lint(source.indexOf('ChatNavigator'), 13)]);
  }

  Future<void> test_localStaticMethodIsUnrelated() =>
      assertNoDiagnostics('class Navigator { static void pop() {} } void f(Navigator other) { Navigator.pop(); }');
}
