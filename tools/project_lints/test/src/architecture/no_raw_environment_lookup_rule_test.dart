// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NoRawEnvironmentLookupRuleTest);
  });
}

@reflectiveTest
final class NoRawEnvironmentLookupRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NoRawEnvironmentLookupRule();
    super.setUp();
  }

  Future<void> test_reportsAllSupportedRawLookups() async {
    await assertDiagnostics(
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
}
