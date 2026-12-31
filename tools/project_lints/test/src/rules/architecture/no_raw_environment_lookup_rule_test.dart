// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoRawEnvironmentLookupTest);
  });
}

@reflectiveTest
final class NoRawEnvironmentLookupTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NoRawEnvironmentLookup();
    super.setUp();
  }

  @override
  String get testPackageRootPath => '$workspaceRootPath/apps/admin_app';

  Future<void> test_dotShorthand() {
    const source = """
const bool flag = .hasEnvironment('FLAG');
const String key = .fromEnvironment('KEY');
const int port = .fromEnvironment('PORT');
const bool active = .fromEnvironment('ACTIVE');
""";

    return assertDiagnostics(source, [
      for (final m in RegExp(r'\.(?:has|from)Environment\([^)]+\)').allMatches(source)) lint(m.start, m.end - m.start),
    ]);
  }

  Future<void> test_customShorthand() => assertNoDiagnostics(
    'class Setting { const Setting.fromEnvironment(int x); } const Setting x = .fromEnvironment(42);',
  );

  Future<void> test_partOfApprovedSourceIsCheckedIndependently() async {
    final folder = '$testPackageLibPath/src/environment';
    final main = newFile('$folder/app_environment_source.dart', "part 'child.dart';");
    const content = "part of 'app_environment_source.dart'; const bool flag = .hasEnvironment('X');";
    final part = newFile('$folder/child.dart', content);
    await resolveFile(main.path);
    assertDiagnosticsIn((await resolveFile(part.path)).diagnostics.toList(), [lint(content.indexOf('.has'), 20)]);
  }

  Future<void> test_approvedPartInRegularLibrary() async {
    final folder = '$testPackageLibPath/src/environment';
    final main = newFile('$folder/main.dart', "part 'app_environment_source.dart';");
    final part = newFile(
      '$folder/app_environment_source.dart',
      "part of 'main.dart'; const bool flag = .hasEnvironment('X');",
    );
    await resolveFile(main.path);
    assertDiagnosticsIn((await resolveFile(part.path)).diagnostics.toList(), []);
  }

  Future<void> test_prefixedImplicitConstants() {
    const source = """
import 'dart:core' as core;
const flag = core.bool.hasEnvironment('FLAG');
const setting = core.String.fromEnvironment('KEY');
""";

    return assertDiagnostics(source, [lint(source.indexOf('core.bool'), 32), lint(source.indexOf('core.String'), 34)]);
  }

  Future<void> test_unrelatedConstructor() => assertNoDiagnostics(
    'class String { const String.fromEnvironment(int x); } const x = String.fromEnvironment(0);',
  );

  Future<void> test_approvedSourceAndTests() async {
    for (final path in [
      '$testPackageLibPath/src/environment/app_environment_source.dart',
      '$testPackageTestPath/env.dart',
      '$testPackageTestPath/lib/example.dart',
    ]) {
      newFile(path, "const flag = bool.hasEnvironment('FLAG'); const int port = .fromEnvironment('PORT');");
      assertDiagnosticsIn((await resolveFile(path)).diagnostics.toList(), []);
    }
  }

  Future<void> test_reportsAllSupportedRawLookups() => assertDiagnostics(
    r'''
void f() {
  const String.fromEnvironment('A');
  const bool.fromEnvironment('B');
  const int.fromEnvironment('C');
}
''',
    [lint(13, 33), lint(50, 31), lint(85, 30)],
  );
}
