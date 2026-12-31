// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(FeatureContractPurityTest);
  });
}

@reflectiveTest
final class FeatureContractPurityTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'chat_gateway.dart';

  @override
  void setUp() {
    rule = FeatureContractPurity();
    super.setUp();
  }

  Future<void> test_nestedTypesAndParameters() {
    const source = '''
class UserDto {}
class ProfileModel {}
abstract class ChatGateway {
  Future<UserDto> fetch();
  List<ProfileModel?> list();
  void send(UserDto input);
  void listen(void Function((int, UserDto)) callback);
  void accept(void callback(ProfileModel model));
}
''';

    return assertDiagnostics(source, [
      for (final match in RegExp('UserDto|ProfileModel').allMatches(source).skip(2))
        lint(match.start, match.end - match.start),
    ]);
  }

  Future<void> test_nestedAliases() {
    newFile('$testPackageLibPath/types.dart', '''
class UserDto {}
typedef Payload = UserDto;
typedef Batch = List<Payload?>;
typedef Callback = void Function((String, Batch));
typedef Result = ({int id, Batch users});
typedef Identity<T> = T;
''');
    const source = """
import 'package:test/types.dart';
abstract class UserGateway {
  Future<Payload> user();
  Batch users();
  Result fetch();
  void listen(Callback callback);
  Identity<UserDto> current();
}
""";

    return assertDiagnostics(source, [
      for (final name in ['Payload', 'Batch', 'Result', 'Callback', 'UserDto']) lint(source.indexOf(name), name.length),
    ]);
  }

  Future<void> test_aliasedFlutterContextAndLocalContext() {
    newPackage('flutter').addFile('lib/widgets.dart', 'class BuildContext {}');
    writeTestPackageConfig2();
    newFile('$testPackageLibPath/types.dart', """
import 'package:flutter/widgets.dart' as ui;
class BuildContext {}
typedef Context = ui.BuildContext;
typedef Local = BuildContext;
""");
    const source = """
import 'package:test/types.dart';
abstract class ChatGateway { void send(Context ctx, Local other); }
""";

    return assertDiagnostics(source, [lint(source.indexOf('Context ctx'), 7)]);
  }

  Future<void> test_inferredGetterAndCallbackBound() {
    newFile('$testPackageLibPath/base.dart', 'class UserDto {} abstract class Base { UserDto get current; }');
    const source = """
import 'package:test/base.dart';
typedef Handler = void Function<T extends UserDto>(T);
abstract class ChatGateway<TModel> implements Base {
  TModel get local;
  get current => UserDto();
  Handler listen();
}
""";

    return assertDiagnostics(source, [lint(source.indexOf('current'), 7), lint(source.indexOf('Handler listen'), 7)]);
  }

  Future<void> test_inheritedParameterTypes() {
    newFile('$testPackageLibPath/base.dart', '''
class UserDto {}
abstract class Base<T> {
  void send(T user, {required List<T?> others, required int count});
  set current(T value);
}
''');
    const source = """
import 'package:test/base.dart';
class ChatGateway implements Base<UserDto> {
  @override
  void send(user, {required others, required count}) {}
  @override
  set current(value) {}
}
""";

    return assertDiagnostics(source, [
      for (final name in ['user', 'others', 'value']) lint(source.indexOf(name), name.length),
    ]);
  }

  Future<void> test_classTypeParameterBounds() {
    const source = '''
class UserDto {}
typedef Payload = UserDto;
abstract class ChatGateway<T extends UserDto, U extends List<Payload?>> {
  T get current;
  void send(U users);
}
''';

    return assertDiagnostics(source, [lint(source.indexOf('UserDto,'), 7), lint(source.indexOf('Payload?'), 7)]);
  }

  Future<void> test_privateClassBoundIsNotPublic() => assertNoDiagnostics('''
class UserDto {}
class _Helper<T extends UserDto> {}
abstract class ChatGateway { Object get current; }
Object create() => _Helper<UserDto>();
''');

  Future<void> test_publicFields() {
    const source = '''
class UserDto {}
abstract class UserGateway {
  abstract final UserDto current;
  final inferred = UserDto();
  final List<UserDto> items = [];
  static final other = UserDto();
  final _local = UserDto();
  Object value() => _local;
}
''';

    return assertDiagnostics(source, [
      lint(source.indexOf('UserDto current'), 7),
      lint(source.indexOf('inferred'), 8),
      lint(source.indexOf('UserDto>'), 7),
    ]);
  }

  Future<void> test_otherFileOutsideFeaturesIsExempt() async {
    final file = newFile(
      '$testPackageLibPath/api.dart',
      'class UserDto {} abstract class ChatGateway { UserDto fetch(); }',
    );
    assertDiagnosticsIn((await resolveFile(file.path)).diagnostics, []);
  }

  Future<void> test_namesAreNotTypes() => assertNoDiagnostics('''
class BuildContext {}
abstract class ChatGateway {
  void accept(String userModel, BuildContext context);
  static void pushPage() {}
}
''');

  Future<void> test_reexportedContext() {
    newPackage('flutter').addFile('lib/widgets.dart', 'class BuildContext {}');
    writeTestPackageConfig2();
    newFile('$testPackageLibPath/public.dart', "export 'package:flutter/widgets.dart';");
    const source = "import 'package:test/public.dart'; abstract class ChatGateway { void send(BuildContext ctx); }";

    return assertDiagnostics(source, [lint(source.indexOf('BuildContext'), 12)]);
  }

  Future<void> test_directImportAndNavigation() {
    newPackage('flutter').addFile('lib/widgets.dart', 'class Widget {}');
    writeTestPackageConfig2();
    const directive = "import 'package:flutter/widgets.dart';";
    const method = 'Widget openRoom();';
    const source = '$directive abstract class ChatGateway { $method }';

    return assertDiagnostics(source, [lint(0, directive.length), lint(source.indexOf(method), method.length)]);
  }
}
